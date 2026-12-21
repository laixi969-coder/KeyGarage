"""Validate the release, handbook links, source asset inventory and test transcripts."""
from pathlib import Path
from archive_mac import check_zip
import csv, json, plistlib, re, hashlib, subprocess, sys
root=Path(__file__).resolve().parents[1]
folder=Path(sys.argv[1]).resolve()
app=folder/'小小车库.app'
desktop=Path.home()/'Desktop/小小车库.app'
version=plistlib.loads((desktop/'Contents/Info.plist').read_bytes())['CFBundleShortVersionString']
assert f'config/version="{version}"' in (root/'game/project.godot').read_text()
subprocess.run(['codesign','--verify','--deep','--strict',str(desktop)],check=True)
if app.exists():subprocess.run(['diff','-qr',str(app),str(desktop)],check=True)
check_zip(folder/'KeyGarage-mac.zip', desktop)
print("Signed desktop bundle matches",version)
digest=hashlib.sha256((folder/'KeyGarage-mac.zip').read_bytes()).hexdigest()
evidence=root/'evidence'/version
assert digest==(evidence/'SHA256SUMS').read_text().split()[0]
assert (evidence/'tests.txt').read_bytes()==(folder/'tests.txt').read_bytes()
for filename in ('tests.txt','mac.txt'):
    transcript=(evidence/filename).read_text()
    assert transcript and not re.search('ERROR:|instances leaked|^FAIL',transcript,re.M)
    for label in ('PASS rally complete','PASS coast complete','PASS road letters complete','PASS motorcycle complete','PASS palace complete','PASS rest complete','PASS notes complete','PASS continuity complete','PASS speech complete'):
        assert label in transcript,label
for label in ("PASS scenery complete","PASS five distinct turntable views _car","PASS five distinct turntable views _moto"):
    assert label in (evidence/"mac.txt").read_text(),label
shots=[view+"_"+vehicle for vehicle in ("car","bike") for view in ("style","parked","rear","ride","mech","preview")]
scenery="frontdoor duo_car duo_moto super motor finish_car finish_moto bot spark front_car front_moto face_car face_moto profile_car profile_moto side_car side_moto back_car back_moto sky0 ride world_blocks world_track world_city world_stunt".split()
activities="flowers rabbit party routes snow0 snow1 night0 night1 festival pair_car pair_bike choose building completed again letter rose dress ice make meal dream invited".split()
for name in shots+scenery+activities:
    assert (evidence/(name+".png")).is_file(),name
for name in shots:
    assert "PASS "+name+" has visible body paint" in (evidence/"mac.txt").read_text(),name
for family in ("0.6.8","0.6.9","0.6.10"):
    assert f"PASS {family} seed" in (evidence/"mac.txt").read_text(),family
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
