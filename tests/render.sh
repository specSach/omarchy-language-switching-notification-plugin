#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export NT_OUTPUT="$work/output" OMARCHY_LANGUAGE_FILE="$work/language"
mkdir -p "$NT_OUTPUT" "$work/config"
for module in Ui Commons services; do
  ln -s "$OMARCHY_PATH/shell/$module" "$work/config/$module"
done
ln -s "$repo" "$work/config/Plugin"
cp "$repo/tests/Render.qml" "$work/config/shell.qml"
printf '%s\n' "${1:-ru}" >"$OMARCHY_LANGUAGE_FILE"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE= QT_SCALE_FACTOR=2
if ! timeout 30 qs -p "$work/config" --no-color >"$work/log" 2>&1 ||
   ! grep -q NT_RENDER_OK "$work/log" ||
   grep -Eq 'TypeError|ReferenceError|Binding loop|Unable to assign|ERROR|Bad width|Could not save frame' "$work/log"; then
  cat "$work/log"
  exit 1
fi
for n in {00..35}; do test -s "$NT_OUTPUT/$n.png"; done
if [[ -n ${2:-} ]]; then
  mkdir -p "$2"
  cp "$NT_OUTPUT"/*.png "$2/"
fi
echo "Rendered 5 settings tabs, 5 OSD styles and lock indicators: ${1:-ru}"
