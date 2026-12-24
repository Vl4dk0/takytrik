#!/bin/zsh
# Builds the signed app and replaces /Applications/Trackpad.app. The permission is tied to that path and signature.
set -euo pipefail
cd "${0:A:h}/.."

[[ -f Local.xcconfig ]] || { print -u2 "Local.xcconfig is missing. See Local.xcconfig.example."; exit 1 }

xcodegen generate --quiet
xcodebuild -project Trackpad.xcodeproj -scheme Trackpad -configuration Release -derivedDataPath DerivedData -quiet build

app=/Applications/Trackpad.app
if pkill -x Trackpad; then
    while pgrep -xq Trackpad; do sleep 0.1; done
fi
rm -rf "$app"
ditto DerivedData/Build/Products/Release/Trackpad.app "$app"
open "$app"
