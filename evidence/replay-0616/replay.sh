#!/bin/bash
# Run from the repository with a build folder and previous app. Use isolated profiles throughout.
set -euo pipefail
cd "$(dirname "$0")/../.."
t="$(mktemp -d)"
echo "Evidence $t"
mkdir -p "$t/home"
export HOME="$t/home"
export KEYGARAGE_TEMP="$HOME"
out="$(cd "$1" && pwd)"
old="$(cd "$2" && pwd)"
dir="$PWD/evidence/replay-0616"
(cd "$out" && shasum -a256 --check SHA256SUMS)
codesign --verify --deep --strict --verbose=2 "$out/小小车库.app"
ditto -x -k "$out/KeyGarage-mac.zip" "$t/unpack"
app="$t/unpack/小小车库.app"
codesign --verify --deep --strict --verbose=2 "$app"
plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist"
cmp "$app/Contents/Resources/KeyGarage.pck" "$out/小小车库.app/Contents/Resources/KeyGarage.pck"
bash scripts/previous.sh >"$t/previous.log" 2>&1
grep -Fx 'PASS read real 0.5.2 synthetic archive' "$t/previous.log"
bash scripts/clean_start.sh "$app" >"$t/clean_start.log" 2>&1
bash scripts/upgrade.sh "$old" "$app" >"$t/upgrade.log" 2>&1
if [[ -n "${3:-}" ]];then bash scripts/upgrade.sh "$3" "$app" >"$t/desktop-upgrade.log" 2>&1;fi
echo 'PASS normal start and upgrade'
visual(){
 local name="$1" source="$2" expected="$3" root="$t/qa-$1"
 mkdir -p "$root"
 KEYGARAGE_TEMP="$root" HOME="$root" "$app/Contents/MacOS/KeyGarage" --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --quit-after 18000 --script "$source" > "$t/$name.log" 2>&1
 if grep -E 'ERROR:|^FAIL|instances leaked' "$t/$name.log";then return 1;fi
 grep -F "$expected" "$t/$name.log"
}
# Keep one Mac game window active at a time. Every process must reach its final assertion.
visual theatre "$PWD/game/tests/theatre.gd" 'PASS theatre complete'
visual itinerary "$PWD/game/tests/itinerary.gd" 'PASS itinerary complete'
visual technique "$PWD/game/tests/technique.gd" 'PASS technique complete'
visual sweep "$dir/sweep.gd" 'candidates=0'
[[ $(grep -c 'candidates=0' "$t/sweep.log") == 2 ]]
visual balloons "$dir/balloons.gd" 'PASS switching back clears sunset'
visual scenic "$dir/scenic.gd" 'PASS scenic complete'
echo 'PASS exported Metal verification'
for stage in seed legacy verify;do
 run="$app"; if [[ "$stage" == legacy ]];then run="$old";fi
 "$run/Contents/MacOS/KeyGarage" --headless --script "$dir/roundtrip.gd" -- "$stage" >"$t/radio-$stage.log" 2>&1
 grep -F "PASS custom start and pending letter $stage" "$t/radio-$stage.log"
done
for build in "$old" "$app";do
 version=$(plutil -extract CFBundleShortVersionString raw -o - "$build/Contents/Info.plist")
 "$build/Contents/MacOS/KeyGarage" --headless --fixed-fps 60 --quit-after 2000 --script "$dir/steering.gd" >"$t/steer-$version.log" 2>&1
 grep -Fx "PASS technique complete" "$t/steer-$version.log"
 grep '^TURN ' "$t/steer-$version.log"
done
if grep -E 'ERROR:|^FAIL|instances leaked' "$t"/*.log;then exit 1;fi
echo 'PASS cross-version verification'
