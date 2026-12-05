#!/bin/sh
# Turns the engine off, removes both launch agents and the installed app.
# The screen goes back to the normal macOS sleep settings.
DEST="$HOME/Applications/Never Sleep.app"
BIN="$DEST/Contents/MacOS/NeverSleep"
if [ -x "$BIN" ]; then
  "$BIN" --off
  "$BIN" --login off
else
  for label in com.neversleep.engine com.neversleep.menu; do
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null
    rm -f "$HOME/Library/LaunchAgents/$label.plist"
  done
fi
pkill -x NeverSleep 2>/dev/null
rm -rf "$DEST"
echo "Never Sleep removed"
