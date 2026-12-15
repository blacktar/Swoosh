#!/bin/bash
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/root"
ditto -xk outputs/Swöösh.zip "$stage/root"
codesign --verify --strict "$stage/root/Swöösh.app"
version=$(plutil -extract CFBundleVersion raw "$stage/root/Swöösh.app/Contents/Info.plist")
pkgbuild --analyze --root "$stage/root" "$stage/components.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$stage/components.plist"
pkgbuild --scripts Scripts --root "$stage/root" --component-plist "$stage/components.plist" --identifier local.blacktar.Swoosh.pkg --version "$version" --install-location /Applications "$stage/SwooshCore.pkg"
mkdir "$stage/resources"
cp Installer/*.txt "$stage/resources/"
cp work/Swoosh.iconset/icon_128x128.png "$stage/resources/Swöösh.png"
set -- --distribution Installer/Distribution.xml --resources "$stage/resources" --package-path "$stage"
if [[ -n "${INSTALLER_IDENTITY:-}" ]]; then
    set -- "$@" --sign "$INSTALLER_IDENTITY" --timestamp
fi
productbuild "$@" "$stage/Swoosh.pkg"
pkgutil --expand-full "$stage/Swoosh.pkg" "$stage/check"
cmp work/Swoosh.iconset/icon_128x128.png "$stage/check/Resources/Swöösh.png"
cmp Scripts/postinstall "$stage/check/SwooshCore.pkg/Scripts/postinstall"
test -x "$stage/check/SwooshCore.pkg/Scripts/postinstall"
codesign --verify --strict "$stage/check/SwooshCore.pkg/Payload/Swöösh.app"
cp "$stage/Swoosh.pkg" outputs/Swöösh.pkg
