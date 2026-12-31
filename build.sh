#!/bin/bash
# Builds build/Swipewheel.app. With --install, also copies it to /Applications.
# UNIVERSAL=1 builds for both Apple and Intel Macs, which needs the full Xcode.
set -euo pipefail
cd "$(dirname "$0")"

flags=(-c release)
[[ -n "${UNIVERSAL:-}" ]] && flags+=(--arch arm64 --arch x86_64)
swift build "${flags[@]}" --product Swipewheel
app=build/Swipewheel.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build "${flags[@]}" --show-bin-path)/Swipewheel" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
echo "Built $app"

if [[ "${1:-}" == "--install" ]]; then
  rm -rf /Applications/Swipewheel.app
  ditto "$app" /Applications/Swipewheel.app
  echo "Installed /Applications/Swipewheel.app"
fi
