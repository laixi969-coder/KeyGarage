#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
LOG="${1:-$ROOT/.tools/suite.log}"
: > "$LOG"
for suite in run guard rules play motion handling growth parent_flow family navigation extended audit rally coast passing road_letters motorcycle palace rest notes continuity speech; do
  # A frame limit may exit Godot successfully even if an awaited action never arrived.
  timing=(--fixed-fps 60)
  frames=12000
  case "$suite" in
    run) expected="PASS future protected";;
    guard) expected="Exclusive write lease and release true";;
    rules) expected="PASS week plus independent in another zone";;
    play) expected="PASS reloaded assisted runs";;
    motion) expected="PASS return to free";;
    handling) expected="PASS guided parking stops at bay";;
    growth) expected="PASS lock invalidates pending import";;
    parent_flow) expected="PASS automatic relock";;
    family) expected="PASS ritual preserves pending task";;
    navigation) expected="PASS close parent";;
    extended) expected="PASS parent extra time";;
    audit) expected="PASS audit complete";;
    rally) expected="PASS rally complete";;
    coast) expected="PASS coast complete";;
    passing) expected="PASS passing complete";;
    road_letters) expected="PASS road letters complete"; frames=40000;;
    motorcycle) expected="PASS motorcycle complete";;
    palace) expected="PASS palace complete";;
    notes) expected="PASS notes complete";;
    rest) expected="PASS rest complete";;
    continuity) expected="PASS continuity complete";;
    speech) expected="PASS speech complete"; timing=(--max-fps 90);;
  esac
  echo "RUN $suite" | tee -a "$LOG"
  "$GODOT" --headless --path "$ROOT/game" "${timing[@]}" --quit-after "$frames" --script "res://tests/$suite.gd" 2>&1 | tee -a "$LOG"
  grep -Fxq "$expected" "$LOG" || { echo "Incomplete suite $suite"; exit 1; }
  if grep -Eq 'ERROR:|^FAIL|instances leaked' "$LOG"; then exit 1; fi
done
