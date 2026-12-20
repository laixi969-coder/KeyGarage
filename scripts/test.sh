#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
LOG="${1:-$ROOT/.tools/suite.log}"
: > "$LOG"
for suite in run guard rules play motion handling growth parent_flow family navigation extended audit; do
  # A frame limit may exit Godot successfully even if an awaited action never arrived.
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
  esac
  echo "RUN $suite" | tee -a "$LOG"
  "$GODOT" --headless --path "$ROOT/game" --fixed-fps 60 --quit-after 6000 --script "res://tests/$suite.gd" 2>&1 | tee -a "$LOG"
  grep -Fxq "$expected" "$LOG" || { echo "Incomplete suite $suite"; exit 1; }
  if grep -Eq 'ERROR:|^FAIL|instances leaked' "$LOG"; then exit 1; fi
done
