#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
G=".tools/Godot.app/Contents/MacOS/Godot"
file="$(mktemp -d "$PWD/.tools/frames.XXXXXXXX")/capture.avi"
"$G" --path game --resolution 1280x800 --fixed-fps 30 --write-movie "$file" --script res://tests/reel.gd
ffmpeg -nostdin -v error -i "$file" -an -c:v libx264 -threads 4 -preset fast -crf 17 -pix_fmt yuv420p -movflags +faststart -y .tools/KeyGarage-061.mp4
ffprobe -v error -show_entries stream=width,height,r_frame_rate,nb_frames,duration .tools/KeyGarage-061.mp4
