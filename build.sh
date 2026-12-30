#!/bin/bash
# Builds build/Swipewheel.app. With --install, also copies it to /Applications.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release --product Swipewheel
app=build/Swipewheel.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Swipewheel" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
echo "Built $app"

if [[ "${1:-}" == "--install" ]]; then
  rm -rf /Applications/Swipewheel.app
  ditto "$app" /Applications/Swipewheel.app
  echo "Installed /Applications/Swipewheel.app"
fi
