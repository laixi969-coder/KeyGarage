#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
godot="$PWD/../../.tools/Godot.app/Contents/MacOS/Godot"
pck="${PCK:-$HOME/Desktop/小小车库.app/Contents/Resources/KeyGarage.pck}"
if [[ $# -gt 1 || ( $# == 1 && "$1" != --frames ) ]]; then
  echo 'Usage: bash replay.sh [--frames]' >&2
  exit 2
fi
[[ -x "$godot" && -r "$pck" ]] || { echo 'Missing project Godot or desktop PCK' >&2; exit 1; }
digest=7ee070535d824060bf94771d1554c2ef1a1dcb7a2e028074082099d743c0b74b
[[ "$(shasum -a 256 < "$pck" | cut -d' ' -f1)" == "$digest" ]] || { echo 'Expected the audited 0.6.13 PCK' >&2; exit 1; }

probe() {
  local name=$1 end=$2
  shift 2
  printf '[%s]\n' "$name"
  python3 - "$end" "$godot" --main-pack "$pck" --script "$PWD/$name.gd" --quit-after 120000 "$@" <<'PY'
import os, re, subprocess, sys, tempfile
with tempfile.TemporaryDirectory(prefix="keygarage-", dir="/tmp") as home:
    env = dict(os.environ, HOME=home, CFFIXED_USER_HOME=home, KEYGARAGE_TEMP=home, TMPDIR=home)
    try:
        run = subprocess.run(sys.argv[2:], env=env, stdout=subprocess.PIPE,
                             stderr=subprocess.STDOUT, text=True, timeout=180)
    except subprocess.TimeoutExpired:
        sys.exit("Timed out after 180 seconds")
    log = run.stdout
    print(log.replace(home, "<temp>"), end="")
    if run.returncode or sys.argv[1] not in log.splitlines() or re.search(r"ERROR[: ]|^FAIL|instances leaked|resources still in use", log, re.M):
        sys.exit("Probe failed or did not finish")
    if sys.argv[1] == "END capture" and len(re.findall(r"^SCREEN .* save=0$", log, re.M)) != 24:
        sys.exit("Incomplete frame capture")
PY
}

probe driving 'DRIVING MEASUREMENTS COMPLETE' --headless --fixed-fps 60
probe learning 'LEARNING probes_complete' --headless --max-fps 120
probe ui 'UI MEASUREMENTS COMPLETE' --headless --fixed-fps 60
if [[ ${1:-} == --frames ]]; then
  probe frames 'END capture' --fixed-fps 60 --resolution 1280x800 --audio-driver Dummy
fi
