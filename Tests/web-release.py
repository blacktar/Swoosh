import tempfile, shutil, subprocess, json, sys
from pathlib import Path
root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as t:
    r = Path(t)
    shutil.copytree(root/'docs', r/'docs')
    state = r/'web-releases'
    state.mkdir()
    (r/'Tools').mkdir()
    script = r/'Tools/web-release.py'
    shutil.copy(root/'Tools/web-release.py', script)
    def run(v):
        subprocess.run([sys.executable,script,v],check=True)
        return json.loads((state/(v+'.json')).read_text())
    full = run('1.0.0')
    assert set(full['changed']) == set(full['files'])
    full['status'] = 'verified'
    (state/'live.json').write_text(json.dumps(full))
    with (r/'docs/index.html').open('a') as f:
        f.write('\n')
    assert run('1.0.1')['changed'] == ['index.html']
    original = script.read_text()
    for change in ['site.chmod(0o700)',"(site/'index.html').chmod(0o600)"]:
        script.write_text(original.replace('    for path in [site,', '    '+change+'\n    for path in [site,'))
        test = subprocess.run([sys.executable,script,'1.0.2'],capture_output=True)
        assert test.returncode and b'Unexpected mode' in test.stderr
        assert len(list((r/'outputs').glob('*.zip'))) == 2
    print('Full and delta checks passed. Wrong file and directory permissions blocked.')
