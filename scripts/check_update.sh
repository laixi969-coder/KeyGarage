#!/bin/bash
# Run only synthetic flows, even when the app is installed on a shared Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$1"
exe="$app/Contents/MacOS/KeyGarage"
test -x "$exe"
out="$(mktemp -d "$PWD/.tools/update.XXXXXXXX")"
echo "$out"
for suite in repair_mac save_drive; do
  temp="$(mktemp -d)"
  log="$out/$suite.txt"
  HOME="$temp" KEYGARAGE_TEMP="$temp" "$exe" --resolution 1152x720 --max-fps 60 --quit-after 3300 --script "$PWD/game/tests/$suite.gd" > "$log" 2>&1 || { tail -25 "$log"; exit 1; }
  if grep -E 'ERROR:|^FAIL|instances leaked' "$log"; then exit 1; fi
  if [[ "$suite" == repair_mac ]]; then
    grep -Fxq 'MAC CHECK COMPLETE' "$log"
    for page in recovery silent retry; do
      cp "$temp/Library/Application Support/Godot/app_userdata/KeyGarage/$page.png" "$out/"
    done
  else
    grep -Fxq 'DRIVE COMPLETE' "$log"
    test "$(grep -c '^DRIVE records=' "$log")" -eq 3
    python3 - "$log" <<'PY'
import ast, re, sys
from pathlib import Path
lines = Path(sys.argv[1]).read_text().splitlines()
groups = [line for line in lines if line.startswith('DRIVE records=')]
assert [int(re.search(r'records=(\d+)', line)[1]) for line in groups] == [0, 3000, 0]
for line in groups:
    assert 'mode=free' in line and float(re.search(r'speed=([\d.]+)', line)[1]) > 0
    assert len(ast.literal_eval(line.split('autosave_intervals_ms=')[1])) == 4
PY
  fi
  grep -E '^(PASS |UNAVAILABLE |DRIVE |MAC CHECK)' "$log"
done
