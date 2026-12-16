#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
profile="${NOTARY_PROFILE:-Swoosh}"
team=CMRVMTA2G5
root="$PWD"
mkdir -p work outputs
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R Sources Tests Tools Scripts Installer LICENSE Info.plist build.sh package.sh sign-release.command "$stage/"
cd "$stage"
bash sign-release.command
pkg="outputs/Swoosh-$version.pkg"
zip="outputs/Swoosh-$version.zip"
if ! xcrun notarytool history --keychain-profile "$profile" > /dev/null 2>profile-error; then
    cat profile-error
    grep -qi 'No Keychain password item found' profile-error || exit 1
    read -r -p "Developer Apple ID for team $team (email): " account
    test -n "$account"
    echo "Use an app-specific password from https://account.apple.com. Enter it only at Apple's secure prompt."
    xcrun notarytool store-credentials "$profile" --apple-id "$account" --team-id "$team"
fi
log="$root/work/notary-$version-$(date +%Y%m%d-%H%M%S).json"
echo "Submitting the installer to Apple for notarization. This does not publish it."
xcrun notarytool submit "$pkg" --keychain-profile "$profile" --wait --output-format json | tee "$log"
id=$(plutil -extract id raw "$log")
if [[ "$(plutil -extract status raw "$log")" != Accepted ]]; then
    xcrun notarytool log "$id" --keychain-profile "$profile" "$log.details.json"
    echo "Not accepted. See $log.details.json"
    exit 1
fi
xcrun stapler staple "$pkg"
xcrun stapler validate "$pkg"
pkgutil --check-signature "$pkg"
spctl --assess --type install --verbose=2 "$pkg"
cp "$pkg" "$root/$pkg"
shasum -a 256 "$root/$pkg"
echo "Verified installer saved to $root/$pkg"
ditto -xk "$zip" standalone
app="standalone/Swöösh.app"
xcrun stapler staple "$app"
xcrun stapler validate "$app"
codesign --verify --strict --verbose=2 "$app"
bash Tools/check-update-identity.sh "$app"
spctl --assess --type execute --verbose=2 "$app"
ditto -ck --norsrc --keepParent "$app" "$root/$zip"
echo "Verified app archive saved to $root/$zip. Nothing was published."
