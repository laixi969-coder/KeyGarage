extends SceneTree
func _initialize():run.call_deferred()
func run():
	var tmp=OS.get_environment("KEYGARAGE_TEMP")
	if tmp.is_empty() or not OS.get_user_data_dir().begins_with(tmp+"/") or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	g.p.level=2
	g.open_garage()
	g.play()
	g.attempt("Q")
	g.attempt(g.target)
	var template=g.p.trials.back().duplicate(true)
	var stamp=int(Time.get_unix_time_from_system())
	var sample=[]
	for i in 3000:
		var item=template.duplicate(true)
		item.id=g.db.id()
		item.at=stamp-i*500
		item.day=Time.get_date_string_from_unix_time(item.at)
		sample.append(item)
	# Hold teaching pauses constant across the empty / long / empty runs.
	# The road_letters suite separately checks the mandatory stop and release.
	g.p.settings.no_class=true
	for size in [0,3000,0]:
		g.p.trials=sample.slice(0,size)
		g.garage.select("track")
		g.save()
		await create_timer(.82).timeout
		g.auto_save=0.
		await process_frame
		var start=Time.get_ticks_usec()
		var prev=start
		var accum=g.auto_save
		var regular=[]
		var saves=[]
		while saves.size()<4 and Time.get_ticks_usec()-start<12500000:
			await process_frame
			var now=Time.get_ticks_usec()
			var elapsed=(now-prev)/1000.
			if g.auto_save<accum:saves.append(elapsed)
			else:regular.append(elapsed)
			accum=g.auto_save
			prev=now
		if regular.is_empty() or saves.size()!=4 or g.mode!="free" or g.world.speed<=0 or g.garage.letters.stopped():
			printerr("FAIL incomplete continuous drive sample")
			quit(1)
			return
		regular.sort()
		print("DRIVE records=",size," mode=",g.mode," speed=",g.world.speed," normal_count=",regular.size()," normal_median_ms=",regular[regular.size()/2]," p95_ms=",regular[int(regular.size()*.95)]," autosave_intervals_ms=",saves)
	print("DRIVE COMPLETE")
	g.quit()
