Upload website assets manually to https://vidarandersen.com/dmz/swoosh/. GitHub hosts the source and GitHub Releases hosts the signed installer and standalone app. Skip earlier drafts through 0.1.3 that referenced a local installer.

Run python3 Tools/web-release.py VERSION with a new three-part version. Verify the GitHub release asset before deployment. Extract the website archive at the site root. Check any removal list separately. After the owner reports deployment, verify the live URL, asset hashes, GitHub download, structured data and interactive controls. Record the UTC verification time in the version manifest, set its status to verified, and copy it to live.json. Generate deployment deltas against that verified baseline only.

Use the Berlin calendar date and a zero-padded daily revision for each upload ZIP, for example Swoosh-web-2026-12-16-r01-diff-0.1.5-to-0.1.6.zip. Increment the revision for each new package that day.

## Mandatory chmod checks

For every upload, follow the website deployment rule in AGENTS.md. The packager verifies ZIP modes and extracts into a temporary 0755 directory with umask 022. Check the hosting directory and files again after upload when hosting access is available. Record server permission verification separately from HTTP checks.
