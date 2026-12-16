#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out="$PWD/outputs"
mkdir -p "$out"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R Sources Tests Tools Scripts Installer LICENSE Info.plist build.sh package.sh "$stage/"
cd "$stage"
export SIGN_IDENTITY='Developer ID Application: Vidar Andersen (CMRVMTA2G5)'
export INSTALLER_IDENTITY='Developer ID Installer: Vidar Andersen (CMRVMTA2G5)'
./build.sh
bash Tools/check-update-identity.sh outputs/Swöösh.app
./package.sh
pkgutil --expand-full outputs/Swöösh.pkg expanded
app="expanded/SwooshCore.pkg/Payload/Swöösh.app"
codesign --verify --strict --verbose=2 "$app"
bash Tools/check-update-identity.sh "$app"
codesign -dv --verbose=4 "$app" 2>&1 | tee signing.txt
grep -Fq "Authority=$SIGN_IDENTITY" signing.txt
grep -q '^Timestamp=' signing.txt
pkgutil --check-signature outputs/Swöösh.pkg | tee installer.txt
grep -Fq "$INSTALLER_IDENTITY" installer.txt
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
cp outputs/Swöösh.pkg "$out/Swoosh-$version.pkg"
cp outputs/Swöösh.zip "$out/Swoosh-$version.zip"
echo "Signed and verified. Files are in $out. No notarization or publication attempted."
