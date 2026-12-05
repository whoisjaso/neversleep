#!/bin/sh
# Builds Never Sleep, installs it to ~/Applications, turns the engine on,
# sets the menu to open at login and opens it. No sudo.
set -e
cd "$(dirname "$0")"
./build.sh
DEST="$HOME/Applications/Never Sleep.app"
mkdir -p "$HOME/Applications"
pkill -x NeverSleep 2>/dev/null || true
rm -rf "$DEST"
cp -R "build/Never Sleep.app" "$DEST"
BIN="$DEST/Contents/MacOS/NeverSleep"
"$BIN" --on
"$BIN" --login on
open "$DEST"
"$BIN" --status
