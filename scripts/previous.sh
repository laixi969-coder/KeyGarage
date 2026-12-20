#!/bin/bash
# Exercise the previous release's serializer against the new reader, in isolation.
set -euo pipefail
cd "$(dirname "$0")/.."
G=.tools/Godot.app/Contents/MacOS/Godot
D=$(mktemp -d "$PWD/.tools/prior.XXXXXXXX")
git show mac-0.5.2:game/core/store.gd > "$D/store.gd"
echo 'config_version=5' > "$D/project.godot"
cat > "$D/create.gd" <<'GD'
extends SceneTree
func _initialize():
	var db=preload("res://store.gd").new()
	db.root="res://demo/"
	var p=db.fresh()
	p.coins=17
	p.paint=4
	p.checkpoint={"target":"J","hint":2,"zone":"blocks","skill":"symbol.J"}
	assert(db.commit_snapshot(p) and db.export_profile(p))
	quit()
GD
"$G" --headless --path "$D" --script res://create.gd
"$G" --headless --path game --fixed-fps 60 --script res://tests/growth.gd -- "$D"/demo/*/export.json
