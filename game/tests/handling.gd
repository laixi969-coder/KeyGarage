extends SceneTree
var g
var fail=false
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:fail=true
func _initialize():run.call_deferred()
func photograph(label):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	await g.capture(label)
	g.set_physics_process(true)

func tap_a():
	var key=InputEventKey.new()
	key.physical_keycode=KEY_A
	key.pressed=true
	g._input(key)
	key.pressed=false
	g._input(key)

func guided_driving(bike):
	var w=g.world
	var d=w.driver
	var vehicle="bike" if bike else "car"
	g.p.bike={"selected":bike,"paint":5,"rim":2}
	g.p.level=1
	g.garage.select("city")
	for step in 3:
		tap_a()
		for i in 130:await physics_frame
		if d.position.z< -40 and abs(w.speed)<.01:break
	check(w.car.biking==bike and d.position.z< -40 and abs(w.speed)<.01,vehicle+" L1 parked after tapping A")
	# The same short physical tap that drove into the bay must get us out.
	tap_a()
	for i in 70:await physics_frame
	check(d.position.z< -46.5 and w.speed>5,vehicle+" L1 one tap departs parking bay")

	g.p.level=3
	for zone in ["city","track","stunt","blocks"]:
		g.garage.select(zone)
		var recovered=false
		for i in 660:
			var last=d.position
			await physics_frame
			if last.z< -68 and d.position.z-last.z>5:
				recovered=true
				break
		var travelled=0.
		var max_step=0.
		for i in 360:
			var last=d.position
			await physics_frame
			var distance=d.position.distance_to(last)
			travelled+=distance
			max_step=maxf(max_step,distance)
		check(recovered and max_step<1 and travelled>30,vehicle+" L3 "+zone+" drives back inbounds without repeated resets")

	# Cross from opposite sides with the two vehicles. Only the starting
	# street is placed here; motion through the crossing uses normal physics.
	g.p.level=4
	var side=-1. if bike else 1.
	for zone in ["city","stunt"]:
		g.garage.select(zone)
		var city=zone=="city"
		d.position=Vector3(side*22,0,28) if city else Vector3(side*37,0,-20)
		d.rotation.y=side*(PI/2-.1)
		w.camera_step()
		g.keys.held[KEY_UP]=true
		var max_step=0.
		var clear=true
		for i in 165:
			var last=d.position
			await physics_frame
			max_step=maxf(max_step,d.position.distance_to(last))
			if city and absf(w.cam.position.x)<6.3 and w.cam.position.y>3.25:clear=false
			if not city and absf(d.position.x)<28.55 and d.position.z> -23:clear=false
		g.keys.clear()
		var exited=d.position.x*side< -7 if city else d.position.z< -27
		check(clear and exited and max_step<.5,vehicle+" "+zone+" clears side approach without snapping upward")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	g.p.settings.no_class=true
	var w=g.world
	var d=w.driver
	var sim=g.garage.drive
	g.garage.select("stunt")
	sim.level=2
	for speed in [false,true]:
		g.garage.reset()
		if speed:g.keys.held[KEY_SPACE]=true
		var peaks=0.
		var step=0.
		var last=d.position
		var inverted=false
		var finished=false
		for i in 610:
			await physics_frame
			peaks=maxf(peaks,d.position.y)
			if last.distance_to(d.position)>.54:print("large step ",last," ",d.position)
			step=maxf(step,last.distance_to(d.position))
			last=d.position
			if not inverted and w.car.basis.y.y<-.97:
				inverted=true
				if not speed:await photograph("loop")
			if inverted and sim.loop_angle<0:
				finished=true
				break
		print("loop peak and max displacement ",peaks," ",step)
		check(finished and peaks>16 and step<.52 and not sim.in_air,"ramp to full vertical loop at "+("boost" if speed else "cruise"))
		check(g.p.awards.has("loop"),"loop collected")
	g.keys.clear()
	g.garage.select("city")
	sim.level=4
	d.rotation.y=PI
	g.keys.held[KEY_W]=true
	var crest=0.
	var deck_step=0.
	for i in 240:
		var before=d.position
		await physics_frame
		deck_step=maxf(deck_step,d.position.distance_to(before))
		if d.position.z>43:break
		if i==77:await photograph("bridge")
		crest=maxf(crest,d.position.y)
	print("bridge ",crest," ",d.position," ",w.speed)
	check(crest>=3.6 and d.position.z>42 and d.position.y<.18 and deck_step<.5,"bridge deck up and down")
	g.keys.clear()
	g.keys.held[KEY_S]=true
	for i in 63:await physics_frame
	print("stop ",d.position," ",w.speed)
	check(abs(w.speed)<.1,"brake first")
	for i in 36:await physics_frame
	check(w.speed< -3,"reverse after stop")
	g.keys.clear()
	g.garage.select("track")
	sim.level=5
	g.keys.held[KEY_W]=true
	for i in 50:await physics_frame
	g.keys.held[KEY_SPACE]=true
	g.keys.held[KEY_A]=true
	for i in 24:await physics_frame
	check(sim.drift>.34 and w.road.drift.size()>0,"slip angle and tyre marks")
	await photograph("slide")
	g.keys.clear()
	for i in 22:await physics_frame
	check(abs(sim.drift)<.001,"grip restored on release")
	g.garage.select("city")
	sim.level=2
	for i in 386:await physics_frame
	var parked=g.p.awards.has("park") and abs(w.speed)<.01 and d.position.z< -39
	for bike in [false,true]:await guided_driving(bike)
	# Keep the suite's completion signal last, after all awaited checks.
	check(parked,"guided parking stops at bay")
	quit(int(fail))
