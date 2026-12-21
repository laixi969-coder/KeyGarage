extends SceneTree

var failed := false
func check(value, what):
	print("PASS " if value else "FAIL ",what)
	if not value: failed=true

func _initialize():
	var db = preload("res://core/store.gd").new()
	db.root = "user://qa/"+db.id()+"/"
	var p = db.fresh()
	var original_paint=p.paint
	check(db.commit_snapshot(p),"create profile")
	p.paint=3
	check(db.commit_snapshot(p) and db.load_profile(p.id).paint==3,"restore paint")
	var f = FileAccess.open(db.root+p.id+"/save.json",FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	check(db.load_profile(p.id).paint==original_paint,"recover backup")
	f=FileAccess.open(db.root+p.id+"/save.json",FileAccess.WRITE)
	f.store_string('{"version":999}')
	f.close()
	check(db.load_profile(p.id).is_empty() and not db.commit_snapshot(p),"future protected")
	quit(int(failed))
