#!/bin/bash
# Run both real exports against the same isolated two-child family.
set -euo pipefail
cd "$(dirname "$0")/.."
KEYGARAGE_FROM_VERSION="$(plutil -extract CFBundleShortVersionString raw -o - "$1/Contents/Info.plist")"
export KEYGARAGE_FROM_VERSION
temp="$(mktemp -d)"
run_app() {
  KEYGARAGE_TEMP="$temp" HOME="$temp" "$1/Contents/MacOS/KeyGarage" --resolution 1152x720 --script "$PWD/game/tests/$2.gd" -- "$3"
}
run_app "$1" clean_start first
run_app "$1" upgrade seed
run_app "$2" upgrade upgrade
run_app "$2" upgrade verify
temp="$(mktemp -d)"
KEYGARAGE_TEMP="$temp" HOME="$temp" "$2/Contents/MacOS/KeyGarage" --headless --fixed-fps 60 --quit-after 4000 --script "$PWD/game/tests/note_catalog.gd"
if [[ "$KEYGARAGE_FROM_VERSION" == 0.6.11 ]]; then
  temp="$(mktemp -d)"
  outfit() {
    KEYGARAGE_TEMP="$temp" HOME="$temp" "$1/Contents/MacOS/KeyGarage" --headless --script "$PWD/game/tests/outfit_compat.gd" -- "$2"
  }
  outfit "$2" seed
  outfit "$1" legacy
  outfit "$2" verify
fi
