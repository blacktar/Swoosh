"""Generate a full website ZIP or a delta against the last verified deployment."""
from pathlib import Path
import hashlib, json, zipfile, sys, re
root=Path(__file__).resolve().parents[1]
state=root/'web-releases'
version=sys.argv[1]
assert re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+',version)
base=json.loads((state/'live.json').read_text()) if (state/'live.json').exists() else {}
data={f.name:f.read_bytes() for f in sorted((root/'docs').iterdir()) if f.is_file() and not f.name.startswith('.')}
installer=re.search(r'href="\./(Swoosh-[0-9.]+\.pkg)"',data['index.html'].decode()).group(1)
data[installer]=(root/'outputs'/installer).read_bytes()
sha=lambda b:hashlib.sha256(b).hexdigest()
files={k:sha(v) for k,v in data.items()}
changed=[k for k in files if base.get('files',{}).get(k)!=files[k]]
kind='delta' if base else 'full'
archive=root/'outputs'/f'Swoosh-web-{version}-{kind}.zip'
archive.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(archive,'w') as z:
    for k in changed:
        z.writestr(zipfile.ZipInfo(k),data[k],compress_type=zipfile.ZIP_DEFLATED)
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None and all(sha(z.read(k))==files[k] for k in changed)
record=dict(version=version,base=base.get('version'),status='pending',url='https://vidarandersen.com/dmz/swoosh/',files=files,changed=changed,remove=sorted(set(base.get('files',{}))-set(files)),archive=archive.name,sha256=sha(archive.read_bytes()))
(state/(version+'.json')).write_text(json.dumps(record,indent=2)+'\n')
print(archive)
