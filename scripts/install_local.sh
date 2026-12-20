#!/bin/bash
# Keep one launch target on the Desktop. A failed replacement restores the old one.
set -euo pipefail
cd "$(dirname "$0")/.."
src="$1"
desktop="$HOME/Desktop"
dst="$desktop/小小车库.app"
archive_root="$PWD/dist/旧版归档.noindex"
archive=""
is_keygarage() {
  [[ -d "$1" && ! -L "$1" && -x "$1/Contents/MacOS/KeyGarage" ]] &&
    [[ "$(plutil -extract CFBundleIdentifier raw -o - "$1/Contents/Info.plist")" == local.keygarage.family ]]
}
archive_bundle() {
  if [[ -z "$archive" ]]; then
    mkdir -p "$archive_root"
    archive="$(mktemp -d "$archive_root/$(date +%Y%m%d-%H%M%S).XXXXXXXX")"
  fi
  mv "$1" "$archive/${1##*/}"
  echo "Archived $archive/${1##*/}"
}
is_keygarage "$src" || { echo "Invalid source application" >&2; exit 1; }
codesign --verify --deep --strict "$src"
if pgrep -x KeyGarage >/dev/null || pgrep -x KeyLock >/dev/null; then
  echo "小小车库正在运行，请先退出再安装。" >&2
  exit 1
fi
if [[ -e "$dst" || -L "$dst" ]]; then
  is_keygarage "$dst" || { echo "Unrecognized desktop item. Keeping it unchanged." >&2; exit 1; }
fi
if [[ ! -e "$dst" ]] || ! diff -qr "$src" "$dst" >/dev/null; then
  tmp="$(mktemp -d "$desktop/.kg-install.XXXXXXXX")"
  ditto "$src" "$tmp/小小车库.app"
  codesign --verify --deep --strict "$tmp/小小车库.app"
  diff -qr "$src" "$tmp/小小车库.app"
  if [[ -e "$dst" ]]; then archive_bundle "$dst"; fi
  if ! mv "$tmp/小小车库.app" "$dst"; then
    if [[ -n "$archive" && ! -e "$dst" ]]; then mv "$archive/小小车库.app" "$dst"; fi
    exit 1
  fi
  rmdir "$tmp"
fi
codesign --verify --deep --strict "$dst"
diff -qr "$src" "$dst"
# Only bundles named by the older installer, with our own bundle identifier.
for old in "$desktop"/小小车库-备份-????????-??????-*.app; do
  if is_keygarage "$old"; then archive_bundle "$old"; fi
done
echo "$dst"
