#!/bin/bash
# Reversible local install. Never replace an existing bundle in place.
set -euo pipefail
cd "$(dirname "$0")/.."
src="$1"
dst="$HOME/Desktop/小小车库.app"
test -e "$src/Contents/MacOS/KeyGarage"
codesign --verify --deep --strict "$src"
tmp="$(mktemp -d "$HOME/Desktop/.kg-install.XXXXXXXX")"
ditto "$src" "$tmp/小小车库.app"
codesign --verify --deep --strict "$tmp/小小车库.app"
if [[ -e "$dst" || -L "$dst" ]]; then
   if diff -qr "$tmp/小小车库.app" "$dst" >/dev/null; then
       echo "Current bundle already installed. Verified copy at $tmp"
       exit 0
   fi
   backup="$HOME/Desktop/小小车库-备份-$(date +%Y%m%d-%H%M%S)-$$.app"
   test ! -e "$backup"
   mv "$dst" "$backup"
   echo "$backup"
fi
mv "$tmp/小小车库.app" "$dst"
rmdir "$tmp"
codesign --verify --deep --strict --verbose=2 "$dst"
diff -qr "$src" "$dst"
echo "$dst"
