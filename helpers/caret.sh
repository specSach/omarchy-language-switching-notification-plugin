#!/usr/bin/env bash
# Built explicitly by the user. Never compile or download binaries on show.
set -euo pipefail
commit=$(hyprctl -j version | jq -er '.commit | select(test("^[a-f0-9]{40}$"))')
dir="${XDG_DATA_HOME:-$HOME/.local/share}/omarchy/osd.language_nt"
file="$dir/caret-$commit.so"
case ${1:-} in
  build)
    grep -Eq "^#define GIT_COMMIT_HASH +\"$commit\"" /usr/include/hyprland/src/version.h ||
      { echo "Hyprland headers do not match the running session" >&2; exit 1; }
    mkdir -p "$dir"
    tmp=$(mktemp "$dir/.caret.XXXXXXXX")
    trap 'rm -f -- "$tmp"' EXIT
    flags=$(pkg-config --cflags hyprland)
    # shellcheck disable=SC2086
    g++ -std=c++26 -O1 -fPIC -shared -fno-gnu-unique -o "$tmp" "$(dirname "$0")/caret.cpp" $flags
    mv -f "$tmp" "$file"
    echo "$file"
    ;;
  load)
    if hyprctl -j language-nt-caret | jq -e 'type == "object"' >/dev/null 2>&1; then exit 0; fi
    [[ -f $file && -O $file && ! -L $file ]] || exit 1
    hyprctl plugin load "$file" >/dev/null
    hyprctl -j language-nt-caret | jq -e 'type == "object"' >/dev/null
    ;;
  *) echo "Usage: bash helpers/caret.sh build|load" >&2; exit 2 ;;
esac
