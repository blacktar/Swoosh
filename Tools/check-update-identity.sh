#!/bin/bash
# Keep the Developer ID identity used by the first notarized release (0.2.10).
# Compare requirements, not certificate hashes, so certificate renewal is safe.
set -euo pipefail
app=${1:?Supply the path to the signed application}
baseline='identifier "local.blacktar.Swoosh" and anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] /* exists */ and certificate leaf[field.1.2.840.113635.100.6.1.13] /* exists */ and certificate leaf[subject.OU] = CMRVMTA2G5'
if [[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" != local.blacktar.Swoosh ]]; then
    echo 'Unexpected Swöösh bundle identifier.' >&2
    exit 1
fi
codesign --verify --strict -R="$baseline" "$app"
actual=$(codesign -d -r- "$app" 2>&1 | sed -n 's/^designated => //p')
if [[ "$actual" != "$baseline" ]]; then
    echo 'Signing requirement changed since 0.2.10. Review Accessibility continuity before release.' >&2
    exit 1
fi
echo 'Swöösh update identity matches 0.2.10.'
