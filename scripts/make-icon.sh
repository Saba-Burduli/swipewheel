#!/bin/bash
# Renders Resources/icon.svg into AppIcon.icns and icon.png. Needs Google Chrome.
# icon-small.svg is a simplified drawing for 16 and 32 pixels, where the details would blur.
set -euo pipefail
cd "$(dirname "$0")/../Resources"

chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/AppIcon.iconset"

for name in icon icon-small; do
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$work/chrome" --default-background-color=00000000 \
    --window-size=1024,1024 --screenshot="$work/$name.png" "file://$PWD/$name.svg" 2>/dev/null
done

for points in 16 32 128 256 512; do
  for scale in 1 2; do
    pixels=$((points * scale))
    source=icon; [[ $pixels -le 32 ]] && source=icon-small
    suffix=""; [[ $scale -eq 2 ]] && suffix="@2x"
    sips -z $pixels $pixels "$work/$source.png" --out "$work/AppIcon.iconset/icon_${points}x${points}$suffix.png" >/dev/null
  done
done
iconutil -c icns "$work/AppIcon.iconset" -o AppIcon.icns
sips -z 256 256 "$work/icon.png" --out icon.png >/dev/null
echo "Wrote Resources/AppIcon.icns and Resources/icon.png"
