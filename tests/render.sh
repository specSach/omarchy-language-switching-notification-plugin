#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export NT_OUTPUT="$work/output" OMARCHY_LANGUAGE_FILE="$work/language" NT_EXPECTED="${1:-ru}"
mkdir -p "$NT_OUTPUT" "$work/config"
for module in Ui Commons services; do
  ln -s "$OMARCHY_PATH/shell/$module" "$work/config/$module"
done
ln -s "$repo" "$work/config/Plugin"
cp "$repo/tests/Render.qml" "$work/config/shell.qml"
cp "$repo/tests/Interactions.qml" "$work/config/"
printf '%s\n' "${1:-ru}" >"$OMARCHY_LANGUAGE_FILE"
case ${1:-ru} in
  en) echo 'ru' >"$OMARCHY_LANGUAGE_FILE"; echo '{"uiLanguage":"en","settingsLanguage":"en"}' >"$NT_OUTPUT/osd.language_nt.json" ;;
  ru) echo 'en' >"$OMARCHY_LANGUAGE_FILE"; echo '{"uiLanguage":"ru"}' >"$NT_OUTPUT/osd.language_nt.json" ;;
esac
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE= QT_SCALE_FACTOR="${NT_SCALE:-2}"
if ! timeout 30 qs -p "$work/config" --no-color >"$work/log" 2>&1 ||
   ! grep -q NT_RENDER_OK "$work/log" ||
   grep -Eq 'TypeError|ReferenceError|Binding loop|Unable to assign|Cannot set activeFocusOnTab|ERROR|Bad (width|locale|title|interaction)|Could not save frame' "$work/log"; then
  cat "$work/log"
  exit 1
fi
for n in {00..99} 100 101 102; do test -s "$NT_OUTPUT/$n.png"; done
if [[ $NT_EXPECTED == en ]]; then expected=ru; else expected=en; fi
grep -q "\"settingsLanguage\": \"$expected\"" "$NT_OUTPUT/osd.language_nt.json"
if [[ -n ${2:-} ]]; then
  mkdir -p "$2"
  cp "$NT_OUTPUT"/*.png "$2/"
fi
echo "Rendered settings, styles and 65 mixed Typography frames; passed input and persistence checks: ${1:-ru}"
