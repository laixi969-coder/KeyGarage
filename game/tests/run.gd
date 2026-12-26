extends SceneTree

var failed := false
func check(value, what):
	print("PASS " if value else "FAIL ",what)
	if not value: failed=true

func _initialize():
	var db = preload("res://core/store.gd").new()
	db.root = "user://qa/"+db.id()+"/"
	recovery(db)
	itinerary(db)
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

# Seed a real v1 archive so malformed input is tested after the integrity check.
func import_copy(db,p):
	var body=JSON.stringify(p)
	var path=db.root+"copy.json"
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":db.VERSION,"body":body,"digest":body.sha256_text()}))
	file.close()
	return db.preview(path)

func itinerary(db):
	var p=db.fresh()
	var task={"card":"memory.AS","zone":"track","island":true,"review":false,"helped":true,"corrected":false}
	p.dispatch=task.duplicate()
	check(import_copy(db,p).dispatch==task,"earliest long-road dispatch is still readable")
	p.road_start={"route":4,"station":3,"backward":true,"card":task.card}
	var expanded=import_copy(db,p)
	check(expanded and expanded.dispatch.get("station")==3 and expanded.dispatch.backward and expanded.dispatch.route==4,"packed canyon reply restores gate and direction")
	var before=db.snapshot_body(expanded)
	check(db.commit_snapshot(expanded) and db.snapshot_body(expanded)==before and db.load_profile(p.id).dispatch==expanded.dispatch,"re-encoding preserves the pending request")
	var mixed=expanded.duplicate(true)
	mixed.dispatch.station=99
	mixed.road_start=p.road_start.duplicate()
	check(not import_copy(db,mixed),"a second departure cannot cover an invalid station")
	for bad in [{"station":.5},{"backward":1},{"route":5},{"card":"unknown"}]:
		var invalid=p.duplicate(true)
		invalid.road_start.merge(bad,true)
		check(not import_copy(db,invalid),"reject malformed departure "+str(bad.keys()[0]))
	var other=p.duplicate(true)
	other.dispatch.card="memory.D"
	check(not import_copy(db,other).dispatch.has("station"),"an older build replaced the task, so its stale gate is discarded")
	other=p.duplicate(true)
	other.erase("dispatch")
	var finished=import_copy(db,other)
	check(finished and not finished.has("road_start") and not finished.has("dispatch"),"older build completed the task without reviving it")
	task.zone="city"
	other.dispatch=task
	check(not import_copy(db,other),"city cannot be a long-road task")

func recovery(db):
	var p=db.fresh()
	var folder=db.root+p.id+"/"
	p.coins=1
	p.checkpoint={"target":"S","hint":2,"skill":"symbol.S","attempt":{"key":"X","latency":158,"at":int(Time.get_unix_time_from_system()),"shown":int(Time.get_unix_time_from_system())}}
	p.actions=[KEY_A,KEY_D]
	p.usage.today={"time":601./60.,"learn":4,"seen":[180]}
	check(db.commit_snapshot(p),"save a pending first attempt")
	p.coins=2
	p.checkpoint={}
	check(db.commit_snapshot(p) and db.commit_snapshot(p),"resave the unchanged live profile")
	var current=db.load_profile(p.id)
	current.usage.today.learn=4
	check(db.commit_snapshot(current),"save equivalent live numbers after reopening")
	var f=FileAccess.open(folder+"save.json",FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	var restored=db.load_profile(p.id)
	check(restored.get("coins")==1 and restored.checkpoint.attempt.key=="X","damaged primary still restores the previous distinct coins and first attempt")
