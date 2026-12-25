#!/bin/zsh
# Builds the zip of a release in dist/. The app is signed ad hoc, so it names no developer and no folder of this Mac.
set -euo pipefail
cd "${0:A:h}/.."

version=$(sed -n 's/^ *MARKETING_VERSION: *"\(.*\)"/\1/p' project.yml)
data=dist/DerivedData
rm -rf "$data"

xcodegen generate --quiet
# The settings on the command line win over Local.xcconfig. The strip keeps the build paths of the debug data out.
xcodebuild -project takytrik.xcodeproj -scheme takytrik -configuration Release -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "$data" -quiet \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
    DEPLOYMENT_POSTPROCESSING=YES STRIP_INSTALLED_PRODUCT=YES \
    build

app=$data/Build/Products/Release/takytrik.app
arch=$(lipo -archs "$app/Contents/MacOS/takytrik" | tr ' ' '-')
zip=takytrik-$version-macos-$arch.zip
rm -f "dist/$zip" "dist/$zip.sha256"
ditto -c -k --norsrc --noextattr --keepParent "$app" "dist/$zip"
(cd dist && shasum -a 256 "$zip" > "$zip.sha256")
print "dist/$zip"
