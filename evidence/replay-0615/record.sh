#!/bin/bash
# Pass the tested export directory. The movie contains no system or microphone audio.
set -euo pipefail
cd "$(dirname "$0")/../.."
out="$(cd "$1" && pwd)"
t="$(mktemp -d)"
echo "Isolated recording output: $t"
export HOME="$t" KEYGARAGE_TEMP="$t"
"$out/小小车库.app/Contents/MacOS/KeyGarage" --resolution 1280x800 --fixed-fps 30 --quit-after 2200 --write-movie "$t/play.avi" --script "$PWD/evidence/replay-0615/tour.gd" > "$t/tour.txt" 2>&1
grep -Fx 'PASS tour complete' "$t/tour.txt"
if grep -E 'ERROR:|^FAIL|instances leaked' "$t/tour.txt"; then exit 1; fi
file="$out/KeyGarage-0615.mp4"
ffmpeg -nostdin -v error -i "$t/play.avi" -an -c:v libx264 -threads 4 -preset fast -crf 17 -pix_fmt yuv420p -movflags +faststart -n "$file"
ffprobe -v error -show_entries stream=width,height,r_frame_rate,nb_frames,duration "$file"
