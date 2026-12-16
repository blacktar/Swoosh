"""Bundle the demo for upload to vidarandersen.com/dmz/swoosh/."""
from pathlib import Path
import base64

root = Path(__file__).resolve().parents[1]
p = root / 'docs'
s = (p/'index.html').read_text()
s = s.replace('<link rel="stylesheet" href="style.css">','<style>'+ (p/'style.css').read_text()+'</style>')
s = s.replace('<script src="demo.js"></script>','<script>'+ (p/'demo.js').read_text()+'</script>')
s = s.replace('href="./"','href="https://vidarandersen.com/dmz/swoosh"')
for f in ['coast.svg','dusk.svg','icon.png']:
    mime = 'png' if f.endswith('png') else 'svg+xml'
    s = s.replace(f,'data:image/'+mime+';base64,'+base64.b64encode((p/f).read_bytes()).decode())
(root/'outputs').mkdir(exist_ok=True)
(root/'outputs/index.html').write_text(s)
