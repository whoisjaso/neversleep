#!/bin/sh
# Turns the engine off, removes both launch agents and the installed app.
# The screen goes back to the normal macOS sleep settings.
DEST="$HOME/Applications/neversleep.app"
BIN="$DEST/Contents/MacOS/neversleep"
if [ -x "$BIN" ]; then
  "$BIN" --off
  "$BIN" --login off
else
  for label in com.neversleep.engine com.neversleep.menu; do
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null
    rm -f "$HOME/Library/LaunchAgents/$label.plist"
  done
fi
pkill -x neversleep 2>/dev/null
rm -rf "$DEST"
echo "neversleep removed"
