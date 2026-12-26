#!/bin/bash
# Run from the inner repository. All test data is synthetic.
set -euo pipefail
cd "$(dirname "$0")/../.."
out="$1"
previous="$2"
temp="$(mktemp -d)"
echo "Review $temp"
mkdir "$temp/home"
export HOME="$temp/home" KEYGARAGE_TEMP="$temp/home"
ditto -x -k "$out/KeyGarage-mac.zip" "$temp/unpack"
app="$temp/unpack/小小车库.app"
codesign --verify --deep --strict "$app"
test "$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")" = 0.6.17
bash scripts/upgrade.sh "$previous" "$app" > "$temp/upgrade16.log" 2>&1
grep -F "PASS 0.6.17 verify" "$temp/upgrade16.log"
for suite in boundaries lookbook theatre; do
  profile="$temp/$suite"
  mkdir "$profile"
  HOME="$profile" KEYGARAGE_TEMP="$profile" "$app/Contents/MacOS/KeyGarage" --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --quit-after 12000 --script "$PWD/game/tests/$suite.gd" > "$temp/$suite.log" 2>&1
  grep -Fx "PASS $suite complete" "$temp/$suite.log"
done
if grep -E 'ERROR:|^FAIL|instances leaked' "$temp"/*.log; then exit 1; fi
echo 'PASS serial Metal and upgrade'
