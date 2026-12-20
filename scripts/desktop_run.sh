#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="$HOME/Desktop/小小车库.app"
folder="$HOME/Library/Application Support/Godot/app_userdata/KeyGarage"
seconds="${1:-1800}"
[[ "$seconds" =~ ^[0-9]+$ && "$seconds" -ge 30 && "$seconds" -le 3600 ]]
version="$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist" | tr -d '.')"
result="$folder/soak-v$version-$seconds.csv"
codesign --verify --deep --strict "$app"
report="evidence/desktop-$seconds"
{
date
sw_vers
sysctl hw.memsize machdep.cpu.brand_string
plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist"
memory_pressure -Q
} > "$report.system"
# The external QA harness needs no access to Desktop files.
harness="$(mktemp -d)/soak.gd"
cp game/tests/soak.gd "$harness"
open -nW "$app" --stdout "$PWD/$report.txt" --stderr "$PWD/$report.stderr" --args --resolution 1440x900 --max-fps 60 --script "$harness" -- "$seconds"
{ date; memory_pressure -Q; } >> "$report.system"
if grep -Eq 'ERROR:|instances leaked' "$report.txt" "$report.stderr"; then exit 1; fi
awk -F, -v total="$seconds" 'END{exit !(NR>=4 && $1>=total)}' "$result"
cp "$result" "$report.csv"
python3 scripts/analyze_run.py "$report.csv"
