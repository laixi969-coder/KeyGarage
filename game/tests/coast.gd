extends SceneTree
var failed=false
var g

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func button(title):
	for c in g.ui.get_children():
		if c is Button and c.text==title:return c
	return null

func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=down
	g._input(e)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.open_garage()
	var w=g.world
	g.p.settings.off=["track"]
	g.garage.select("track",true)
	g.draw_ui()
	check(w.zone=="garage" and button("环岛长途")==null,"track restriction also closes the island")
	g.p.settings.off=[]
	g.p.settings.lock=1
	g.garage.regions()
	if DisplayServer.get_name()!="headless":await g.capture("places")
	button("环岛长途    ▶").pressed.emit()
	var trip=w.coast
	var drive=g.garage.drive
	check(g.mode=="free" and trip.length>3000 and not button("＋"),"long drive from the map respects the family gear lock")
	var colours=[]
	for car in w.traffic.cars:
		if car.paint.albedo_color not in colours:colours.append(car.paint.albedo_color)
	check(colours.size()==3 and not w.traffic.find_children("*","CollisionObject3D",true,false),"three distinct companions without collision bodies")
	print("COAST length_m=",trip.length)
	g.garage.letters.remaining=8.
	for i in 210:await physics_frame
	check(w.speed>=12 and trip.distance>33,"youngest driver cruises without holding a key")
	key(KEY_LEFT,true)
	for i in 65:await physics_frame
	key(KEY_LEFT,false)
	check(trip.lane< -4 and trip.lane>=-trip.LIMIT,"left input steers inside the guardrail")
	var d=trip.distance
	button("回正").pressed.emit()
	check(trip.distance==d and trip.lane==0,"recenter does not restart the trip")
	key(KEY_SPACE,true)
	for i in 158:await physics_frame
	check(w.speed>=21 and trip.score>=1,"space boosts and a star can be collected")
	var lesson=g.garage.letters
	for i in 60:await physics_frame
	check(g.mode=="free" and lesson.target=="A" and w.speed==0 and g.p.trials.is_empty(),"first letter appears automatically during the drive")
	d=trip.distance
	var stopped_cars=w.traffic.cars.map(func(car):return car.transform)
	for i in 30:await physics_frame
	check(lesson.marker.visible and stopped_cars==w.traffic.cars.map(func(car):return car.transform),"letter stays on screen and all traffic waits for the answer")
	key(KEY_A,true)
	key(KEY_A,false)
	for i in 6:await physics_frame
	check(g.mode=="free" and w.coast==trip and trip.distance>d and g.keys.down(KEY_SPACE) and g.p.trials.size()==1,"answer keeps the same road and never releases the throttle")
	key(KEY_SPACE,false)
	button("只开车").pressed.emit()
	d=trip.distance
	stopped_cars=w.traffic.cars.map(func(car):return car.transform)
	g.pause_game()
	for i in 4:await physics_frame
	check(d==trip.distance and stopped_cars==w.traffic.cars.map(func(car):return car.transform),"pause freezes mileage and traffic")
	g.resume()
	var preview=DisplayServer.get_name()!="headless" and "--full-coast" not in OS.get_cmdline_user_args()
	if preview:
		g.set_physics_process(false)
		for i in 8:
			trip.distance=trip.length*(i+[.008,.29,.20,.13,.25,.34,.37,.13][i])/8.
			trip.recenter(w)
			trip.advance(w,drive,.016,0)
			g.garage.road_info()
			await g.capture("coast"+str(i))
		g.set_physics_process(true)
		trip.distance=trip.length-36.
		trip.recenter(w)
	key(KEY_SPACE,true)
	var visited={}
	var smooth=true
	var prev=w.driver.position
	var start=trip.distance
	var closest=INF
	var lanes_clear=true
	var largest_move=0.
	var previous_cars=w.traffic.cars.map(func(car):return car.position)
	var biggest=0.
	var frames=0
	var began=Time.get_ticks_msec()
	for i in 9800:
		await physics_frame
		frames+=1
		var road=trip.frame(trip.distance).affine_inverse()
		for n in w.traffic.cars.size():
			var here=w.traffic.cars[n].position
			closest=minf(closest,here.distance_to(w.driver.position))
			# Side passes may be closer than six metres. Check the actual
			# lateral clearance over the full length of both vehicles.
			var offset=road*here
			if absf(offset.z)<6.:
				lanes_clear=lanes_clear and absf(offset.x-trip.lane)>3. and w.traffic.cars[n].visible
			largest_move=maxf(largest_move,here.distance_to(previous_cars[n]))
			previous_cars[n]=here
		biggest=maxf(biggest,prev.distance_to(w.driver.position))
		prev=w.driver.position
		smooth=smooth and w.speed>12 and g.mode=="free" and w.coast==trip
		visited[trip.sector()]=true
		if trip.distance>trip.length+38:break
	print("COAST from_m=",start," to_m=",trip.distance," frames=",frames," largest_step_m=",biggest," stars=",trip.score)
	print("COAST traffic_gap_m=",closest," largest_traffic_step_m=",largest_move)
	check(lanes_clear and largest_move<.65,"companions keep a safe gap and pass the lap seam smoothly")
	check(biggest<.5,"lap seam passes without a position jump")
	if not preview:
		if DisplayServer.get_name()!="headless":print("COAST continuous_ms=",Time.get_ticks_msec()-began)
		check(visited.size()==8,"crosses all eight districts")
	check(smooth and drive.lap==1 and g.p.awards.has("coast"),"a full lap continues at speed and earns the badge once")
	key(KEY_SPACE,false)
	g.p.settings.lock=0
	g.garage.change(3)
	key(KEY_DOWN,true)
	for i in 155:await physics_frame
	check(w.speed<0,"manual gear brakes before reversing")
	var coins=g.p.coins
	for i in 615:await physics_frame
	key(KEY_DOWN,false)
	check(trip.distance<trip.length,"reverse crosses the finish line")
	key(KEY_UP,true)
	for i in 310:await physics_frame
	check(trip.distance>trip.length,"crosses the line forward again")
	key(KEY_UP,false)
	check(drive.lap==1 and g.p.coins==coins,"reversing over the line cannot repeat the reward")
	button("回车库").pressed.emit()
	check(w.zone=="garage" and not w.coast,"exit frees the route")
	g.p.settings.no_class=true
	button("环岛长途").pressed.emit()
	check(w.coast!=null and not button("只开车"),"garage shortcut respects free-play-only mode")
	g.clock.left=.06
	for i in 10:await physics_frame
	check(g.mode=="wash" and not w.coast,"family rest time still ends a long drive")
	g.open_garage()
	await process_frame
	if not failed:print("PASS coast complete")
	quit(int(failed))
