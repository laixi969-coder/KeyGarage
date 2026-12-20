#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="$HOME/Desktop/小小车库.app"
harness="$(mktemp -d)/probe.gd"
cp game/tests/frame_probe.gd "$harness"
for i in 1 2 3; do
  open -nW "$app" --stdout "$PWD/.tools/first-$i.out" --stderr "$PWD/.tools/first-$i.err" --args --resolution 1440x900 --max-fps 60 --script "$harness"
  cat ".tools/first-$i.out" ".tools/first-$i.err"
  grep -q 'garage samples 2-60' ".tools/first-$i.out"
done
