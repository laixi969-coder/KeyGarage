extends SceneTree
# Observe actual meshes in the driver's road frame, independently of traffic AI.
var g
var failed=false
var graphics=DisplayServer.get_name()!="headless"

func _initialize():run.call_deferred()

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed=true

func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=down
	g._input(e)

func ride(bike,route,turn=0):
	var w=g.world
	g.p.bike={"selected":bike,"paint":5,"rim":2}
	g.open_garage()
	g.garage.select("track",route)
	var trip=w.coast
	var cars=w.traffic.cars
	var label=("bike" if bike else "car")+str(route)
	if turn:label+="_side"
	var previous=cars.map(func(car):return car.position)
	var start=trip.frame(trip.distance).affine_inverse()
	var ahead=cars.map(func(car):return (start*car.position).z<0.)
	var started_ahead=ahead.duplicate()
	var passed=0
	var caught=0
	var closest=INF
	var max_step=0.
	var parallel=true
	var rear_passed=false
	var first_pass=false
	var first_catch=false
	if turn:key(turn,true)
	for frame in 900:
		if frame==65 and turn:key(turn,false)
		if frame==270:key(KEY_SPACE,true)
		await physics_frame
		var road=trip.frame(trip.distance).affine_inverse()
		for i in cars.size():
			var car=cars[i]
			var offset=road*car.position
			var gap=-offset.z
			max_step=maxf(max_step,car.position.distance_to(previous[i]))
			previous[i]=car.position
			closest=minf(closest,car.position.distance_to(w.driver.position))
			if absf(gap)<4.5:
				parallel=parallel and car.visible and absf(offset.x-trip.lane)>2.6
			if ahead[i] and gap< -5.:
				passed+=1
				ahead[i]=false
			elif not ahead[i] and gap>5.:
				caught+=1
				if not started_ahead[i]:rear_passed=true
				ahead[i]=true
			if graphics and absf(gap)<.2:
				var shot=""
				if ahead[i] and not first_pass:
					shot=label+"_pass"
					first_pass=true
				elif not ahead[i] and not first_catch:
					shot=label+"_catch"
					first_catch=true
				if shot:
					g.set_physics_process(false)
					await g.capture(shot)
					g.set_physics_process(true)
	key(KEY_SPACE,false)
	print("RIDE ",label," passed=",passed," caught=",caught," nearest_m=",closest," max_step_m=",max_step)
	check(w.car.biking==bike and passed>0 and rear_passed,label+" both directions with five metres clear")
	check(parallel and max_step<.65,label+" cars visible, side by side and moving continuously")
	g.open_garage()
	await process_frame

# The small circuit and the first city straight both have a passing lane.
# Require a visible crossing close to the driver, not on the far side of a bend.
func short_ride(zone,boost):
	g.garage.select(zone)
	var w=g.world
	if boost:key(KEY_SPACE,true)
	var seen={}
	var crossed=false
	for frame in 215:
		await physics_frame
		for car in w.traffic.cars:
			var local=w.driver.to_local(car.position)
			if absf(local.x)>5.5 or absf(local.z)>8.:continue
			var gap=-local.z if boost else local.z
			if gap>2.:seen[car]=true
			if not car.visible:seen.erase(car)
			if gap< -2. and seen.has(car):crossed=true
	if boost:key(KEY_SPACE,false)
	check(crossed,zone+(" boost passes traffic" if boost else " rear car catches cruise")+(" on bike" if w.car.biking else " in car"))
	g.open_garage()
	await process_frame

func weave():
	g.p.level=5
	g.garage.select("track",1)
	var w=g.world
	var clear=true
	var low=0.
	var high=0.
	key(KEY_UP,true)
	for frame in 3600:
		match frame%240:
			0:key(KEY_LEFT,true)
			85:key(KEY_LEFT,false)
			120:key(KEY_RIGHT,true)
			205:key(KEY_RIGHT,false)
		await physics_frame
		low=minf(low,w.coast.lane)
		high=maxf(high,w.coast.lane)
		for car in w.traffic.cars:
			clear=clear and car.visible and car.position.distance_to(w.driver.position)>2.5
	key(KEY_UP,false)
	print("WEAVE min_x=",low," max_x=",high," distance_m=",w.coast.distance," clear=",clear)
	check(low< -4. and high>4. and w.coast.distance>1000. and clear,"repeated lane changes keep traffic visible and leave room on both sides")
	g.open_garage()
	await process_frame

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.settings.no_class=true
	g.p.level=2
	for bike in [false,true]:
		await ride(bike,1)
		if not graphics:
			await ride(bike,2,KEY_LEFT)
			await ride(bike,3,KEY_RIGHT)
			for zone in ["track","city"]:
				await short_ride(zone,false)
				await short_ride(zone,true)
	if not graphics:await weave()
	if not failed:print("PASS passing complete")
	quit(int(failed))
