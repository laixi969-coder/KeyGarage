"""Crash a new, isolated QA instance after verifying a fresh saved trial."""
import json, subprocess, sys, time
from pathlib import Path
exe=Path(sys.argv[1]).resolve()
qa=Path.home()/'Library/Application Support/Godot/app_userdata/KeyGarage/qa/restart'
def trial():
    for path in qa.glob('*/save.json'):
        try:
            data=json.loads(json.loads(path.read_text())['body'])
            if data['coins']==5 and data['paint']==3 and data['checkpoint'] and len(data['trials'])==1:
                return data['trials'][0]['id']
        except (KeyError,OSError,ValueError):
            continue
old=trial()
cmd=[str(exe),'--','--recovery-test']
with subprocess.Popen(cmd,stdout=subprocess.DEVNULL) as child:
    try:
        for _ in range(160):
            key=trial()
            if key and key!=old:
                print('New snapshot on disk: paint 3, 5 coins, 1 trial, pending checkpoint.',flush=True)
                break
            if child.poll() is not None:raise RuntimeError('Early exit')
            time.sleep(.2)
        else:raise RuntimeError('No new checkpoint')
    finally:
        if child.poll() is None:child.kill()
    assert child.wait()==-9
subprocess.run([*cmd,'--resume'],check=True,timeout=40)
