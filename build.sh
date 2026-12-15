#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=outputs/Swoosh.app
mkdir -p work/Swoosh.iconset "$app/Contents/MacOS" "$app/Contents/Resources"
export CLANG_MODULE_CACHE_PATH="$PWD/work/cache"
swiftc -module-cache-path work/cache Sources/Layout.swift Tests/main.swift -o work/test
work/test
swiftc -module-cache-path work/cache Sources/Icon.swift Tools/main.swift -o work/icon
work/icon
cp Info.plist "$app/Contents/"
swiftc -module-cache-path work/cache -O -target arm64-apple-macosx27.0 Sources/*.swift -o "$app/Contents/MacOS/Swoosh"
stage=$(mktemp -d)
ditto --noextattr --norsrc "$app" "$stage/Swoosh.app"
app="$stage/Swoosh.app"
xattr -cr "$app"
codesign --force --options runtime --sign "${SIGN_IDENTITY:--}" "$app"
codesign -vv --strict "$app"
ditto -ck --norsrc --keepParent "$app" outputs/Swoosh.zip
ditto -xk outputs/Swoosh.zip "$stage/check"
codesign -vv --strict "$stage/check/Swoosh.app"
cp -R "$app/Contents/." outputs/Swoosh.app/Contents/
rm -rf "$stage"
