#!/bin/zsh
# Builds the signed app and replaces /Applications/takytrik.app. The permission is tied to that path and signature.
set -euo pipefail
cd "${0:A:h}/.."

[[ -f Local.xcconfig ]] || { print -u2 "Local.xcconfig is missing. See Local.xcconfig.example."; exit 1 }

xcodegen generate --quiet
xcodebuild -project takytrik.xcodeproj -scheme takytrik -configuration Release -derivedDataPath DerivedData -quiet build

app=/Applications/takytrik.app
if pkill -x takytrik; then
    while pgrep -xq takytrik; do sleep 0.1; done
fi
rm -rf "$app"
ditto DerivedData/Build/Products/Release/takytrik.app "$app"
open "$app"
