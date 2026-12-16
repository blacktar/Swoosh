"""Generate a full website ZIP or a delta against the last verified deployment."""
from pathlib import Path
from datetime import datetime
from zoneinfo import ZoneInfo
import os, subprocess, tempfile
import stat, hashlib, json, zipfile, sys, re
root=Path(__file__).resolve().parents[1]
state=root/'web-releases'
version=sys.argv[1]
assert re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+',version)
base=json.loads((state/'live.json').read_text()) if (state/'live.json').exists() else {}
if base.get("status") != "verified":
    base={}
# Only page assets belong on the website. Distribution lives on GitHub.
allowed={'.html','.css','.js','.svg','.png','.webp','.ico','.woff2'}
data={f.name:f.read_bytes() for f in sorted((root/'docs').iterdir())
      if f.is_file() and f.suffix.lower() in allowed and not f.name.startswith('.')}
html=data['index.html'].decode()
app=next(item for item in json.loads(html.split('<script type="application/ld+json">')[1].split('</script>')[0])['@graph'] if item['@type']=='SoftwareApplication')
url='https://github.com/blacktar/Swoosh/releases/latest/'
if app['downloadUrl'] != url or f'class="download" href="{url}"' not in html:
    raise ValueError('Button and metadata must reference the same GitHub release')
sha=lambda b:hashlib.sha256(b).hexdigest()
files={k:sha(v) for k,v in data.items()}
file_mode = stat.S_IFREG | 0o644
changed=[k for k in files if base.get('file_mode') != '0644' or base.get('files',{}).get(k)!=files[k]]
kind='delta' if base else 'full'
day=datetime.now(ZoneInfo("Europe/Berlin")).date().isoformat()
prefix=f"Swoosh-web-{day}-r"
revisions=[int(m[1]) for path in (root/'outputs').glob(prefix+'*.zip')
           if (m:=re.match(re.escape(prefix)+r'(\d+)-',path.name))]
for path in state.glob('*.json'):
    prior=json.loads(path.read_text())
    if prior.get('date')==day:
        revisions.append(prior['revision'])
revision=max(revisions,default=0)+1
suffix=f"diff-{base['version']}-to-{version}" if base else f"full-{version}"
archive=root/'outputs'/f'{prefix}{revision:02d}-{suffix}.zip'
archive.parent.mkdir(exist_ok=True)
if not changed:
    raise SystemExit("No changed website files to package.")
# Only expose the final ZIP after checking the stored and extracted modes.
with tempfile.TemporaryDirectory(dir=archive.parent) as tmp:
    candidate = Path(tmp)/archive.name
    with zipfile.ZipFile(candidate,'x') as z:
        for k in changed:
            entry=zipfile.ZipInfo.from_file(root/'docs'/k,arcname=k)
            entry.create_system=3
            entry.external_attr=file_mode << 16
            z.writestr(entry,data[k],compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(candidate) as z:
        for entry in z.infolist():
            if entry.create_system != 3 or entry.external_attr >> 16 != file_mode:
                raise ValueError(f'Incorrect web permissions for {entry.filename}')
        assert z.testzip() is None and all(sha(z.read(k))==files[k] for k in changed)
    site = Path(tmp)/'swoosh'
    site.mkdir()
    site.chmod(0o755)
    subprocess.run(['/usr/bin/unzip','-qq',str(candidate),'-d',str(site)],
                   umask=0o022, check=True)
    for path in [site, *site.rglob('*')]:
        mode = path.lstat().st_mode
        expected = 0o755 if stat.S_ISDIR(mode) else 0o644
        if not (stat.S_ISDIR(mode) or stat.S_ISREG(mode)) or stat.S_IMODE(mode) != expected:
            raise ValueError(f'Unexpected mode {mode:o} on {path.name}, expected {expected:04o}')
    for name in changed:
        if sha((site/name).read_bytes()) != files[name]:
            raise ValueError(f'Extracted content mismatch for {name}')
    os.link(candidate, archive)
record=dict(version=version,extracted_modes_verified=True,file_mode='0644',date=day,revision=revision,base=base.get('version'),status='pending',url='https://vidarandersen.com/dmz/swoosh/',files=files,changed=changed,remove=sorted(set(base.get('files',{}))-set(files)),archive=archive.name,sha256=sha(archive.read_bytes()))
(state/(version+'.json')).write_text(json.dumps(record,indent=2)+'\n')
print(archive)
