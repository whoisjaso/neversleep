#!/bin/sh
# Builds Neversleep, installs it to ~/Applications, turns the engine on,
# sets the menu to open at login and opens it. No sudo.
set -e
cd "$(dirname "$0")"
./build.sh
DEST="$HOME/Applications/Neversleep.app"
mkdir -p "$HOME/Applications"
pkill -x Neversleep 2>/dev/null || true
rm -rf "$DEST"
cp -R "build/Neversleep.app" "$DEST"
BIN="$DEST/Contents/MacOS/Neversleep"
"$BIN" --on
"$BIN" --login on
open "$DEST"
"$BIN" --status
