"""Validate the release, handbook links, source asset inventory and test transcripts."""
from pathlib import Path
import csv, json, plistlib, re, hashlib, subprocess, sys
root=Path(__file__).resolve().parents[1]
folder=Path(sys.argv[1]).resolve()
app=folder/'小小车库.app'
desktop=Path.home()/'Desktop/小小车库.app'
version=plistlib.loads((app/'Contents/Info.plist').read_bytes())['CFBundleShortVersionString']
assert f'config/version="{version}"' in (root/'game/project.godot').read_text()
subprocess.run(['codesign','--verify','--deep','--strict',str(desktop)],check=True)
subprocess.run(['diff','-qr',str(app),str(desktop)],check=True)
print("Signed desktop bundle matches",version)
digest=hashlib.sha256((folder/'KeyGarage-mac.zip').read_bytes()).hexdigest()
evidence=root/'evidence'/version
assert digest==(evidence/'SHA256SUMS').read_text().split()[0]
assert (evidence/'tests.txt').read_bytes()==(folder/'tests.txt').read_bytes()
for filename in ('tests.txt','mac.txt'):
    transcript=(evidence/filename).read_text()
    assert transcript and not re.search('ERROR:|instances leaked|^FAIL',transcript,re.M)
    for label in ('PASS rally complete','PASS coast complete','PASS road letters complete','PASS motorcycle complete','PASS palace complete','PASS rest complete','PASS notes complete','PASS speech complete'):
        assert label in transcript,label
assert "PASS scenery complete" in (evidence/"mac.txt").read_text()
for name in ["duo_car","duo_moto","super","motor","bot","spark","built","rose","ice","make","meal","dream","letter","ride"]+["sky"+str(i) for i in range(8)]:
    assert (evidence/(name+".png")).is_file(),name
print("ZIP digest matches",digest)
assets=json.loads((root/'game/data/content.json').read_text())['assets']
assert len(assets)==len({a['id'] for a in assets})
for a in assets:assert hashlib.sha256((root/'game'/a['source']).read_bytes()).hexdigest()==a['sha256'],a['source']
print("Referenced assets",len(assets))
for doc in ['README.md','TEST_REPORT.md','docs/家庭使用手册.md','docs/儿童第一次玩.md']:
    path=root/doc
    for dest in re.findall(r'\]\(([^)]+)\)',path.read_text()):
        if not dest.startswith('http'):assert (path.parent/dest).is_file() or (path.parent/dest).is_dir(),dest
print("Local release and family links verified")
qa=list(csv.reader((root/'QA.csv').open()))
assert all(len(r)==6 for r in qa)
ids=[r[0] for r in qa[1:]]
assert len(ids)==len(set(ids)) and all('T%02d'%n in ids for n in range(1,24))
print("QA rows",len(ids))
for name in ['tests','offline','checkpoint','previous','parent-flow','orbit-061','clean-start','captures','handling','first-frame']:
    log=(root/'evidence'/(name+'.txt')).read_text()
    assert log and not re.search('ERROR:|instances leaked|^FAIL',log,re.M),name
assert (root/'evidence/tests.txt').read_text().count("RUN ")==11
assert (root/'evidence/captures.txt').read_text().count('SHOT ')==34
print("Runtime logs checked")
