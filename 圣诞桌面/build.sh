#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
app="../奶龙圣诞桌面.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
cp Art/SnowPost.icns "$app/Contents/Resources/"
ditto Art/MilkDragon "$app/Contents/Resources/MilkDragon"
cp Art/Music/*.wav "$app/Contents/Resources/"
swiftc -O Sources/*.swift -o "$app/Contents/MacOS/SnowPost"
codesign --force --sign - "$app"
