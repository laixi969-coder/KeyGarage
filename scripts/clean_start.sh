#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp="$(mktemp -d)"
for n in 1 2; do
  KEYGARAGE_TEMP="$temp" HOME="$temp" "$1/Contents/MacOS/KeyGarage" --resolution 1152x720 --script "$PWD/game/tests/clean_start.gd"
done
