#!/bin/bash
# Packs build/Swipewheel.dmg, the download for a GitHub release. Needs the full Xcode.
# Set SIGN_IDENTITY to a certificate of your own: a steady signature lets people keep the
# Accessibility permission when they update. Without one the app is signed ad hoc.
set -euo pipefail
cd "$(dirname "$0")/.."

UNIVERSAL=1 ./build.sh
app=build/Swipewheel.app
lipo "$app/Contents/MacOS/Swipewheel" -verify_arch arm64 x86_64
codesign --verify --strict "$app"

disk=$(mktemp -d)
trap 'rm -rf "$disk"' EXIT
ditto "$app" "$disk/Swipewheel.app"
ln -s /Applications "$disk/Applications"
hdiutil create -quiet -volname Swipewheel -srcfolder "$disk" -ov -format UDZO build/Swipewheel.dmg
echo "Made build/Swipewheel.dmg, version $(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
shasum -a 256 build/Swipewheel.dmg
