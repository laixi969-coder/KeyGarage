#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
# Exported builds exclude tests. Load only the harness from the checkout,
# leaving every res:// game dependency in the exported PCK.
runner=("$GODOT" --headless --path "$ROOT/game")
tests=res://tests
if [[ -n "${KEYGARAGE_APP:-}" ]]; then
  runner=("$KEYGARAGE_APP/Contents/MacOS/KeyGarage" --headless)
  tests="$ROOT/game/tests"
fi
profile="$(mktemp -d)"
export HOME="$profile" KEYGARAGE_TEMP="$profile"
LOG="${1:-$ROOT/.tools/suite.log}"
: > "$LOG"
for suite in run guard rules play motion handling technique growth parent_flow family navigation extended audit boundaries rally coast itinerary passing challenge chase lead road_letters motorcycle palace palace_play theatre lookbook school_return parent_drafts rest notes continuity speech; do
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
    boundaries) expected="PASS boundaries complete";;
    rally) expected="PASS rally complete";;
    coast) expected="PASS coast complete";;
    chase) expected="PASS chase complete"; frames=24000;;
    palace_play) expected="PASS palace play complete";;
    lead) expected="PASS lead complete"; frames=31000;;
    technique) expected="PASS technique complete";;
    itinerary) expected="PASS itinerary complete"; frames=5000;;
    theatre) expected="PASS theatre complete"; frames=5000;;
    lookbook) expected="PASS lookbook complete";;
    school_return) expected="PASS school return complete";;
    parent_drafts) expected="PASS parent drafts complete";;
    challenge) expected="PASS challenge complete"; frames=20000;;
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
  "${runner[@]}" "${timing[@]}" --quit-after "$frames" --script "$tests/$suite.gd" 2>&1 | tee -a "$LOG"
  grep -Fxq "$expected" "$LOG" || { echo "Incomplete suite $suite"; exit 1; }
  if grep -Eq 'ERROR:|^FAIL|instances leaked' "$LOG"; then exit 1; fi
done
