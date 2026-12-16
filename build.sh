#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=outputs/Swöösh.app
mkdir -p work/Swoosh.iconset "$app/Contents/MacOS" "$app/Contents/Resources"
export CLANG_MODULE_CACHE_PATH="$PWD/work/cache"
swiftc -module-cache-path work/cache Sources/Layout.swift Tests/main.swift -o work/test
work/test
swiftc -module-cache-path work/cache Sources/Icon.swift Tools/main.swift -o work/icon
work/icon
cp Info.plist "$app/Contents/"
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
swiftc -module-cache-path work/cache -O -target arm64-apple-macosx27.0 Sources/*.swift -o "$app/Contents/MacOS/Swoosh"
stage=$(mktemp -d)
ditto --noextattr --norsrc "$app" "$stage/Swöösh.app"
app="$stage/Swöösh.app"
xattr -cr "$app"
if [[ "${SIGN_IDENTITY:-}" == "Developer ID Application:"* ]]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
else
    codesign --force --options runtime --sign "${SIGN_IDENTITY:--}" "$app"
fi
codesign -vv --strict "$app"
ditto -ck --norsrc --keepParent "$app" outputs/Swöösh.zip
ditto -xk outputs/Swöösh.zip "$stage/check"
codesign -vv --strict "$stage/check/Swöösh.app"
cp -R "$app/Contents/." outputs/Swöösh.app/Contents/
rm -rf "$stage"
