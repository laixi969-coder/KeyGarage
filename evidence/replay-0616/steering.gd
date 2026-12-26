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

func road(bike,level,route=1):
	g.open_garage()
	g.garage.select_vehicle(bike)
	g.p.settings.lock=level
	g.garage.select("track",route)
	return g.world.coast

func sample(bike):
	var trip=road(bike,2)
	key(KEY_SPACE,true)
	await frames(90)
	key(KEY_RIGHT,true)
	await frames(12)
	var early=trip.lane
	await frames(18)
	var lane=trip.lane
	key(KEY_RIGHT,false)
	await frames(18)
	print("TURN ",("bike" if bike else "car")," at_200ms_m=%.3f at_500ms_m=%.3f coast_300ms_m=%.3f speed_mps=%.2f"%[early,lane,trip.lane-lane,g.world.speed])
	key(KEY_SPACE,false)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.settings.no_class=true
	for bike in [false,true]:
		await sample(bike)
	if not failed:print("PASS technique complete")
	quit(int(failed))
