# Website deployment

Always check chmod for every website deployment, including full releases, diffs and hotfixes. Require 0644 for static files and 0755 for web directories. Check ZIP metadata and actual extracted permissions before handing off any archive. Fix failures and rebuild before delivery.

After upload, check the deployed permissions through the hosting file manager or shell when available. If only HTTP is available, check public readability and explicitly record that server modes are unverified. Never infer exact permissions from HTTP responses. Limit permission changes to the intended website assets.

Only use a confirmed and verified live deployment as a diff baseline. Otherwise provide the complete site. Keep application binaries on GitHub Releases.
