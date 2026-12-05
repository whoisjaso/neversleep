#!/bin/sh
# Rebuilds Assets/AppIcon.icns and Assets/Logo.png from Scripts/make_icon.swift.
# Only needed when the logo changes; the outputs are committed.
set -e
cd "$(dirname "$0")/.."
WORK="${TMPDIR:-/tmp}/never-sleep-icon.$$"
SET="$WORK/AppIcon.iconset"
mkdir -p "$SET"
swift Scripts/make_icon.swift "$WORK/icon-1024.png"
for size in 16 32 128 256 512; do
  double=$((size * 2))
  sips -z "$size" "$size" "$WORK/icon-1024.png" --out "$SET/icon_${size}x${size}.png" >/dev/null
  sips -z "$double" "$double" "$WORK/icon-1024.png" --out "$SET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o Assets/AppIcon.icns
sips -z 256 256 "$WORK/icon-1024.png" --out Assets/Logo.png >/dev/null
rm -rf "$WORK"
echo "wrote Assets/AppIcon.icns and Assets/Logo.png"
