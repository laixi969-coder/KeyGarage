#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
GAME="$ROOT/game"
OUT="$ROOT/dist/mac/$(date +%Y%m%d-%H%M%S)"
test -x "$GODOT"
mkdir -p "$ROOT/.tools" "$GAME/data"
cp "$ROOT/data/week1.json" "$GAME/data/"
python3 "$ROOT/scripts/inventory.py"
clang -O2 -arch arm64 -arch x86_64 "$ROOT/scripts/pin.c" -o "$ROOT/.tools/KeyLock"
test -f "$GAME/project.godot"
test -f "$GAME/export_presets.cfg"
test -f "$GAME/tests/run.gd"
mkdir -p "$OUT"
"$GODOT" --version
"$GODOT" --headless --path "$GAME" --import
bash "$ROOT/scripts/test.sh" "$OUT/tests.txt"
"$GODOT" --headless --path "$GAME" --export-release macOS "$OUT/KeyGarage.app"
test -d "$OUT/KeyGarage.app/Contents/MacOS"
cp "$ROOT/.tools/KeyLock" "$OUT/KeyGarage.app/Contents/MacOS/"
codesign --force -s - "$OUT/KeyGarage.app/Contents/MacOS/KeyLock"
plutil -replace CFBundleDisplayName -string "小小车库" "$OUT/KeyGarage.app/Contents/Info.plist"
cp "$GAME/assets/Godot-COPYRIGHT.txt" "$OUT/KeyGarage.app/Contents/Resources/"
codesign --force -s - "$OUT/KeyGarage.app"
codesign --verify --deep --strict --verbose=2 "$OUT/KeyGarage.app"
cd "$OUT"
mv KeyGarage.app 小小车库.app
ditto -c -k --keepParent 小小车库.app KeyGarage-mac.zip
shasum -a 256 KeyGarage-mac.zip > SHA256SUMS
printf '%s\n' "$OUT/小小车库.app"
