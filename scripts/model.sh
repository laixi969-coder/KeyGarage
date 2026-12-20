#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
for source in "$@"; do
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -t 4 --python-exit-code 1 -P art_src/"$source".py
done
