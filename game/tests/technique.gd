extends SceneTree
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	root.push_input(e,true)

func frames(n):
	for i in n:await physics_frame

func caption(text):
	for c in g.ui.get_children():
		if c is Label and c.text==text and c.is_visible_in_tree():return true
	return false

func road(bike,level,route=1):
	g.open_garage()
	g.garage.select_vehicle(bike)
	g.p.settings.lock=level
	g.garage.select("track",route)
	return g.world.coast

func photo(label):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	for i in 3:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.get_size()==Vector2i(1280,800) and image.save_jpg("user://"+label+".jpg",.95)==OK,"capture "+label)
	g.set_physics_process(true)

func sample(bike):
	var trip=road(bike,2)
	var sim=g.garage.drive
	key(KEY_SPACE,true)
	await frames(90)
	key(KEY_RIGHT,true)
	await frames(12)
	var early=trip.lane
	await frames(18)
	var lane=trip.lane
	check(early>.4 and lane>2.4 and not sim.burst,"real lane change without a premature boost")
	if bike:
		check(sim.link==1 and g.world.car.bike.rotation.z<-.15 and caption("←  向左压弯"),"right bank invites a left cut")
		await photo("bike_bank")
	else:
		check(sim.charge==1. and not sim.link and caption("松开方向键！"),"car slide is ready to release")
		await photo("car_slide")
	key(KEY_RIGHT,false)
	await frames(18)
	print("TURN ",("bike" if bike else "car")," at_200ms_m=%.3f at_500ms_m=%.3f coast_300ms_m=%.3f speed_mps=%.2f"%[early,lane,trip.lane-lane,g.world.speed])
	check(absf(trip.lane-lane)<.9 and absf(trip.lateral)<.3,"steering settles within a metre")
	if bike:
		check(not sim.burst and sim.link==1,"one bank alone gives no boost")
		key(KEY_LEFT,true)
		await frames(29)
		key(KEY_LEFT,false)
	check(sim.burst>0 and not sim.link and sim.charge==0. and caption("连弯冲刺！" if bike else "出弯冲刺！"),"technique releases once")
	await frames(20)
	check(g.world.speed>27. and trip.jets[0].visible,"active boost beats ordinary nitro and lights the exhaust")
	await photo("bike_cut" if bike else "car_release")
	await frames(84)
	check(not sim.burst and sim.charge==0.,"boost expires while still holding the throttle")
	key(KEY_SPACE,false)

func limits(bike):
	var sim=g.garage.drive
	var trip=road(bike,1,2)
	await frames(120)
	key(KEY_RIGHT,true)
	await frames(38)
	key(KEY_RIGHT,false)
	await frames(4)
	check(not sim.burst and not sim.link and not sim.charge,"assisted cruise without Space cannot charge")
	key(KEY_SPACE,true)
	key(KEY_LEFT,true)
	var safe=true
	for i in 205:
		await physics_frame
		safe=safe and absf(trip.lane)<=trip.LIMIT and not sim.burst
	key(KEY_LEFT,false)
	await frames(3)
	check(safe and not sim.burst and not sim.link,"holding against the rail cannot farm a boost")
	key(KEY_SPACE,false)
	g.garage.reset()
	check(not sim.charge and not sim.burst and not sim.link and not trip.lane,"recenter clears the technique")

func manual(bike):
	var trip=road(bike,4,4)
	var sim=g.garage.drive
	key(KEY_W,true)
	await frames(90)
	key(KEY_D,true)
	await frames(30)
	key(KEY_D,false)
	if bike:
		key(KEY_A,true)
		await frames(32)
		key(KEY_A,false)
	await frames(10)
	check(sim.burst>0. and g.world.speed>21.,"manual acceleration and steering earn a canyon boost")
	key(KEY_W,false)
	key(KEY_DOWN,true)
	await frames(5)
	check(not sim.burst and not sim.link and not sim.charge and g.world.speed>0.,"braking drops stored power before reversing")
	await frames(108)
	key(KEY_RIGHT,true)
	await frames(45)
	key(KEY_RIGHT,false)
	check(g.world.speed<0 and not sim.charge and not sim.link and not sim.burst and absf(trip.lane)<=trip.LIMIT,"reversing never charges a technique")
	key(KEY_DOWN,false)

func challenge(bike,race):
	road(bike,3,3)
	var sim=g.garage.drive
	key(KEY_SPACE,true)
	await frames(90)
	key(KEY_RIGHT,true)
	await frames(30)
	g.garage.start_challenge(race)
	key(KEY_RIGHT,false)
	key(KEY_LEFT,true)
	var safe=true
	for i in 48:
		await physics_frame
		if sim.burst or sim.charge or sim.link:safe=false
	key(KEY_LEFT,false)
	await frames(5)
	key(KEY_SPACE,false)
	check(g.world.coast.challenge and safe and not sim.burst,"no carried or new technique in "+("a chase" if race else "gates and flags"))

func interrupts():
	var sim=g.garage.drive
	g.p.settings.no_class=false
	var trip=road(false,2)
	key(KEY_SPACE,true)
	await frames(90)
	key(KEY_RIGHT,true)
	await frames(30)
	key(KEY_RIGHT,false)
	await frames(8)
	check(sim.burst>0,"active boost before the letter stop")
	g.garage.letters.remaining=.02
	await frames(5)
	check(g.garage.letters.stopped() and not sim.burst and not sim.charge and not g.world.speed,"letter stop suspends driving and clears the boost")
	if not g.garage.letters.stopped():return
	var before=trip.distance
	key(KEY_RIGHT,true)
	await frames(20)
	key(KEY_RIGHT,false)
	check(trip.distance==before and not g.p.trials,"steering through a stop cannot advance the drive or answer")
	var answer=g.garage.letters.target.unicode_at(0)
	key(answer,true)
	key(answer,false)
	await frames(8)
	check(g.p.trials.size()==1 and trip.distance>before and not sim.burst and g.keys.down(KEY_SPACE),"answer resumes the same throttle without the technique")
	key(KEY_SPACE,false)
	g.p.settings.no_class=true
	g.world.low=true
	g.p.settings.low=true
	trip=road(false,5,2)
	key(KEY_UP,true)
	await frames(90)
	key(KEY_RIGHT,true)
	await frames(30)
	key(KEY_RIGHT,false)
	await frames(7)
	check(sim.burst>0 and trip.jets.is_empty() and g.world.cam.fov==51.,"low motion keeps L5 boost without flames or camera zoom")
	g.clock.left=.05
	await frames(12)
	key(KEY_UP,false)
	check(g.mode=="wash" and not g.world.coast and g.clock.left<=0,"time limit retires the road during the boost")
	await frames(400)
	check(g.mode=="review" and g.p.trials.size()==1,"family rest opens with no additional answers")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.settings.no_class=true
	for bike in [false,true]:
		await sample(bike)
		await limits(bike)
		await manual(bike)
		for race in [false,true]:await challenge(bike,race)
	check(not g.p.trials and not g.p.usage[g.clock.date].learn,"techniques do not create answers or study time")
	await interrupts()
	if not failed:print("PASS technique complete")
	quit(int(failed))
