#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="$1"
bin="$app/Contents/MacOS/KeyGarage"
test -x "$bin"
out="$(dirname "$app")"
codesign --verify --deep --strict "$app"
file "$bin"
policy='(version 1)(allow default)(deny network-outbound (remote ip "*:*"))(deny network-inbound (local ip "*:*"))'
/usr/bin/sandbox-exec -p "$policy" "$bin" --resolution 1440x900 --max-fps 60 -- --qa > "$out/offline.txt" 2>&1
cat "$out/offline.txt"
test "$(grep -c '^SHOT ' "$out/offline.txt")" -eq 8
for pattern in "M1 true coins 5" "Native lock true" "FULLSCREEN true" "WINDOWED true"; do grep -q "$pattern" "$out/offline.txt"; done
if grep -qE 'ERROR:|instances leaked' "$out/offline.txt"; then exit 1; fi
python3 scripts/recovery_test.py "$bin" | tee "$out/checkpoint.txt"
grep -q 'Resume preserved true' "$out/checkpoint.txt"
