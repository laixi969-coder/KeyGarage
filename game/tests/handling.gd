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
	for i in 240:
		await physics_frame
		if d.position.z>43:break
		if i==77:await photograph("bridge")
		crest=maxf(crest,d.position.y)
	print("bridge ",crest," ",d.position," ",w.speed)
	check(crest>=3.6 and d.position.z>42 and d.position.y<.18,"bridge deck up and down")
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
	check(g.p.awards.has("park") and abs(w.speed)<.01 and d.position.z< -39,"guided parking stops at bay")
	quit(int(fail))
