extends SceneTree
# Probe the driving experience, with a synthetic QA profile only.
# Run with an isolated HOME + KEYGARAGE_TEMP and --headless --fixed-fps 60.
var g
var incomplete=false

func _initialize():
	var home=OS.get_environment("KEYGARAGE_TEMP")
	if home.is_empty() or not OS.get_user_data_dir().begins_with(home+"/") or OS.get_environment("HOME")!=home or DisplayServer.get_name()!="headless" or Engine.physics_ticks_per_second!=60:
		printerr("Use a temporary HOME, KEYGARAGE_TEMP and headless 60 Hz")
		quit(2)
		return
	run.call_deferred()

func key(code,pressed,shift=false):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=pressed
	e.shift_pressed=shift
	g._input(e)

func drive(zone,level,route=0,lessons=false):
	g.open_garage()
	g.p.settings.no_class=not lessons
	g.p.level=level
	g.garage.select(zone,route)

func clean_profile():
	g.open_garage()
	g.p=g.db.fresh()
	g.activate()

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	var w=g.world
	var d=w.driver
	var sim=g.garage.drive
	drive("city",1)
	var parked_at=Vector3.ZERO
	for n in 9:
		key(KEY_A,true)
		key(KEY_A,false)
		for j in 130:await physics_frame
		if n==2:parked_at=d.position
	print("city L1 after 3 taps=",parked_at," after 6 more A taps=",d.position," moved_m=",d.position.distance_to(parked_at))
	key(KEY_SPACE,true)
	for j in 90:await physics_frame
	key(KEY_SPACE,false)
	print("city L1 after 1.5 seconds of Space=",d.position)
	for zone in ["city","stunt","track","blocks"]:
		drive(zone,3)
		var resets=[]
		for i in 1500:
			var before=d.position
			await physics_frame
			if before.distance_to(d.position)>5.:resets.append(i)
		print(zone," L3 no input 25s >5m steps=",resets.size()," frames=",resets)
	for zone in ["city","stunt"]:
		await process_frame
		drive(zone,3)
		var peak=0.
		var peak_frame=0
		for i in 600:
			if zone=="city":
				if i in [0,165,342]:key(KEY_RIGHT,true)
				if i in [74,218,395]:key(KEY_RIGHT,false)
			else:
				if i in [0,200]:key(KEY_RIGHT,true)
				if i in [74,253]:key(KEY_RIGHT,false)
				if i==84:key(KEY_LEFT,true)
				if i==147:key(KEY_LEFT,false)
			var prev=d.position
			await physics_frame
			if d.position.y-prev.y>peak:
				peak=d.position.y-prev.y
				peak_frame=i
		print(zone," L3 turning max upward step_m=",peak," frame=",peak_frame)
	drive("track",5,1,true)
	key(KEY_SHIFT,true,true)
	for i in 600:
		await physics_frame
		if g.garage.letters.stopped():break
	var letter=g.garage.letters.target
	print("L5 Shift held, first target=",letter," stopped=",g.garage.letters.stopped())
	if letter:
		var code=letter.unicode_at(0)
		key(code,true,true)
		key(code,false,true)
		await physics_frame
		print("with Shift + ",letter,", still stopped=",g.garage.letters.stopped()," trials=",g.p.trials.size()," same_retry_prompt=",g.prompt=="按对 "+letter+" 再出发")
		key(KEY_SHIFT,false)
		key(code,true)
		key(code,false)
		await physics_frame
		print("released Shift then ",letter,", still stopped=",g.garage.letters.stopped()," trials=",g.p.trials.size())
	else:
		incomplete=true
		key(KEY_SHIFT,false)
	clean_profile()
	for route in [1,2,3]:
		drive("track",2,route,true)
		var tr=w.coast
		for node in g.ui.get_children():
			if node is Button and node.text=="只开车":
				node.pressed.emit()
				break
		var quiet=g.garage.letters.phase==g.garage.Letters.Phase.QUIET
		if not quiet or tr==null:
			print("route=",route," drive-only unavailable")
			incomplete=true
			break
		var frames=0
		while frames<25000 and sim.lap==0 and g.mode=="free" and not g.garage.letters.stopped():
			await physics_frame
			frames+=1
		if sim.lap==0:incomplete=true
		print("route=",route," L2 drive_only=",quiet," no_input_laps=",sim.lap," length_m=",snappedf(tr.length,.01)," ticks=",frames," stars=",tr.score,"/",tr.PICKS," stamps=",tr.stamps(g.p,route),"/8 trials=",g.p.trials.size())
	g.open_garage()
	print("DRIVING MEASUREMENTS ", "INCOMPLETE" if incomplete else "COMPLETE")
	quit(int(incomplete))
