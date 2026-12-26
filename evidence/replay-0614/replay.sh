#!/bin/bash
# Pass the path to the exported .app and optionally --graphics.
set -euo pipefail
app="$1"
case "$app" in /*) ;; *) app="$PWD/$app";; esac
cd "$(dirname "$0")/../.."
bin="$app/Contents/MacOS/KeyGarage"
test -x "$bin"
test "$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")" = 0.6.14
temp="$(mktemp -d)"
echo "Logs and synthetic profiles in $temp"
run_case() {
  local test="$1" label="$2" suite
  suite="$(basename "$test" .gd)"
  local home="$temp/$suite"
  mkdir -p "$home"
  HOME="$home" KEYGARAGE_TEMP="$home" "$bin" "${display[@]}" --fixed-fps 60 --quit-after 110000 --script "$PWD/$test" >"$home/output.txt" 2>&1 || { tail -30 "$home/output.txt";return 1; }
  if grep -Eq 'ERROR:|^FAIL|instances leaked' "$home/output.txt" || ! grep -Fq "$label" "$home/output.txt";then
    tail -30 "$home/output.txt"
    return 1
  fi
  tail -1 "$home/output.txt"
}
display=(--headless)
if [[ "${2:-}" = --graphics ]];then
  display=(--resolution 1280x800 --audio-driver Dummy)
  run_case evidence/replay-0614/underpass.gd 'PASS bike underpass'
else
  run_case evidence/replay-0613/driving.gd 'DRIVING MEASUREMENTS COMPLETE'
  run_case evidence/replay-0613/ui.gd 'UI MEASUREMENTS COMPLETE'
  run_case evidence/replay-0614/sweep.gd 'straight stunt bike=true speed=4'
  run_case evidence/replay-0614/camera_test.gd 'bike=true side=1 angle=0.1'
  test "$(grep -c 'jumps=0 stalled=0' "$temp/sweep/output.txt")" = 4
  test "$(grep -c 'blocked=0' "$temp/camera_test/output.txt")" = 12
fi
run_case game/tests/challenge.gd 'PASS challenge complete'
run_case game/tests/chase.gd 'PASS chase complete'
run_case game/tests/palace_play.gd 'PASS palace play complete'
