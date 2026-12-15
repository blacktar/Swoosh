#!/bin/bash
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/root"
ditto -xk outputs/Swoosh.zip "$stage/root"
codesign --verify --strict "$stage/root/Swoosh.app"
version=$(plutil -extract CFBundleVersion raw "$stage/root/Swoosh.app/Contents/Info.plist")
pkgbuild --analyze --root "$stage/root" "$stage/components.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$stage/components.plist"
pkgbuild --root "$stage/root" --component-plist "$stage/components.plist" --identifier local.blacktar.Swoosh.pkg --version "$version" --install-location /Applications "$stage/SwooshCore.pkg"
set -- --distribution Installer/Distribution.xml --resources Installer --package-path "$stage"
if [[ -n "${INSTALLER_IDENTITY:-}" ]]; then
    set -- "$@" --sign "$INSTALLER_IDENTITY" --timestamp
fi
productbuild "$@" "$stage/Swoosh.pkg"
pkgutil --expand-full "$stage/Swoosh.pkg" "$stage/check"
codesign --verify --strict "$stage/check/SwooshCore.pkg/Payload/Swoosh.app"
cp "$stage/Swoosh.pkg" outputs/Swoosh.pkg
