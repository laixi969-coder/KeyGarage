#!/bin/bash
set -euo pipefail
# Usage: bash evidence/replay-0615/replay.sh <export directory> <previous .app>
cd "$(dirname "$0")/../.."
t=$(mktemp -d)
mkdir -p "$t/home"
export HOME="$t/home"
echo "Isolated test output: $t"
out="$(cd "$1" && pwd)"
old="$(cd "$2" && pwd)"
bash scripts/previous.sh >"$t/previous.log" 2>&1
grep -Fx 'PASS read real 0.5.2 synthetic archive' "$t/previous.log"
app="$out/小小车库.app"
(cd "$out"; shasum -a256 --check SHA256SUMS)
codesign --verify --deep --strict --verbose=2 "$app"
plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist"
shasum -a256 "$old/Contents/Resources/KeyGarage.pck" "$app/Contents/Resources/KeyGarage.pck"
mkdir -p "$t/unpack"
ditto -x -k "$out/KeyGarage-mac.zip" "$t/unpack"
app="$t/unpack/小小车库.app"
codesign --verify --deep --strict --verbose=2 "$app"
cmp "$app/Contents/Resources/KeyGarage.pck" "$out/小小车库.app/Contents/Resources/KeyGarage.pck"
bash scripts/clean_start.sh "$app" >"$t/clean_start.log" 2>&1
bash scripts/upgrade.sh "$old" "$app" >"$t/upgrade.log" 2>&1
echo 'PASS normal start and upgrade'
visual(){
 local name="$1" source="$2" last="$3" root="$t/qa-$1"
 mkdir -p "$root"
 KEYGARAGE_TEMP="$root" HOME="$root" "$app/Contents/MacOS/KeyGarage" --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --quit-after 26000 --script "$source" > "$t/visual-$name.log" 2>&1
 if grep -E 'ERROR:|^FAIL|instances leaked' "$t/visual-$name.log";then return 1;fi
 grep -Fx "$last" "$t/visual-$name.log"
}
visual lead "$PWD/game/tests/lead.gd" "PASS lead complete" &
pid=$!
visual palace "$PWD/game/tests/palace_play.gd" "PASS palace play complete"
visual lookbook "$PWD/game/tests/lookbook.gd" "PASS lookbook complete"
visual chase "$PWD/game/tests/chase.gd" "PASS chase complete"
wait "$pid"
echo 'PASS exported Metal verification'
