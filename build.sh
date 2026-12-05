#!/bin/sh
# Builds build/neversleep.app with the command line tools alone (no Xcode).
set -e
cd "$(dirname "$0")"
APP="build/neversleep.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -swift-version 5 -parse-as-library \
  -target "$(uname -m)-apple-macos14.0" \
  Sources/*.swift -o "$APP/Contents/MacOS/neversleep"
cp Info.plist "$APP/Contents/Info.plist"
cp Assets/AppIcon.icns Assets/Logo.png Assets/Fonts/Manrope.ttf "$APP/Contents/Resources/"
codesign --force --sign - "$APP" 2>/dev/null || { echo "codesign failed" >&2; exit 1; }
echo "built $APP"
