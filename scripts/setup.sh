#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .tools
cd .tools
for file in Godot_v4.5.1-stable_{macos.universal.zip,export_templates.tpz}; do
  if ! test -f "$file"; then
    curl --fail --location --retry 3 "https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/$file" -o "$file.download"
    mv "$file.download" "$file"
  fi
done
shasum -a 512 -c ../scripts/godot.sha512
ditto -xk Godot_v4.5.1-stable_macos.universal.zip .
codesign --verify --deep --strict Godot.app
TARGET="$HOME/Library/Application Support/Godot/export_templates/4.5.1.stable"
mkdir -p "$TARGET"
unzip -jo Godot_v4.5.1-stable_export_templates.tpz templates/macos.zip -d "$TARGET"
