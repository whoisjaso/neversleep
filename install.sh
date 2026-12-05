#!/bin/sh
# Builds neversleep, installs it to ~/Applications, turns the engine on,
# sets the menu to open at login and opens it. No sudo.
set -e
cd "$(dirname "$0")"
./build.sh
DEST="$HOME/Applications/neversleep.app"
mkdir -p "$HOME/Applications"
pkill -x neversleep 2>/dev/null || true
rm -rf "$DEST"
cp -R "build/neversleep.app" "$DEST"
BIN="$DEST/Contents/MacOS/neversleep"
"$BIN" --on
"$BIN" --login on
open "$DEST"
"$BIN" --status
