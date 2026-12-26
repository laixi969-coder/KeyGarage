extends SceneTree

const Coast=preload("res://coast.gd")
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func button(label):
	for child in g.ui.get_children():
		if child is Button and child.text==label:return child
	return null

func click(label):
	var b=button(label)
	if not b:
		check(false,"missing "+label)
		quit(1)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=b.get_rect().get_center()
		e.global_position=e.position
		e.pressed=down
		root.push_input(e,true)
	await process_frame

func tap(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)
	await process_frame

func shot(label):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	for i in 4:await RenderingServer.frame_post_draw
	var picture=root.get_texture().get_image()
	check(picture.get_size()==Vector2i(1280,800) and picture.save_jpg("user://"+label+".jpg",.95)==OK,"capture "+label)
	g.set_physics_process(true)

func geometry():
	for r in range(1,Coast.TITLES.size()):
		var original=Coast.new(r)
		var ok=true
		var steepest=0.
		for i in 512:steepest=maxf(steepest,absf(original.frame(original.length*i/512.).basis.z.y))
		for i in 8:
			for reverse in [false,true]:
				var trip=Coast.new(r,i,reverse)
				var seen={}
				for j in 8:
					trip.distance=trip.length*(j+.5)/8.
					var station=posmod(i+(-j if reverse else j),8)
					seen[trip.stop_name()]=true
					var mid=original.length*(station+.5)/8.
					var here=trip.frame(trip.distance)
					ok=ok and trip.stop_name()==Coast.STOPS[r][station] and here.origin.distance_to(original.position_at(mid))<.01
					ok=ok and here.basis.z.dot(original.frame(mid).basis.z)*(-1 if reverse else 1)>.999
				ok=ok and seen.size()==8 and trip.position_at(0).distance_to(trip.position_at(trip.length))<.01
		print("PATH ",Coast.TITLES[r]," m=",original.length," max_vertical_component=",steepest)
		check(ok and steepest<.30,Coast.TITLES[r]+" all starts and directions visit eight landmarks and close the loop")
		if r==4:
			var upper=original.position_at(original.length*1.5/8.)
			var lower=original.position_at(original.length*5.5/8.)
			print("CROSSING y_m=",upper.y," / ",lower.y," gap_m=",upper.y-lower.y)
			check(Vector2(upper.x,upper.z).distance_to(Vector2(lower.x,lower.z))<3. and upper.y-lower.y>30.,"canyon pass is below the bridge without a route switch")

func run():
	geometry()
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	await tap(KEY_LEFT)
	g.p.settings.lock=2
	await tap(KEY_M)
	await shot("roads")
	await click("选站出发")
	await shot("start-map")
	await tap(KEY_ESCAPE)
	check(g.mode=="regions" and button("随机出发"),"Esc leaves the selector before leaving the map")
	await click("选站出发")
	# Click the fourth landmark directly on the chart.
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=Vector2(443,369)
		e.global_position=e.position
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
	await process_frame
	check(g.world.coast and g.world.coast.stop_name()=="热气球谷","clicking the visible fourth map dot departs there")
	if failed:quit(1);return
	await click("回车库")
	await tap(KEY_M)
	await click("选站出发")
	await click("切换到反向")
	await click("热气球谷")
	var trip=g.world.coast
	check(trip and trip.stop_name()=="热气球谷" and trip.backward and trip.route_id==4,"enter the fourth road in reverse at the chosen stop")
	if not trip:quit(1);return
	await click("只开车")
	for i in 285:await physics_frame
	check(g.p.awards.has("post.4.3") and Coast.stamps(g.p,4)==1,"a star credits the selected landmark, not the first sector")
	await shot("balloons")
	await click("回车库")
	await tap(KEY_M)
	await click("选站出发")
	await click("切换到反向")
	await tap(KEY_3)
	await tap(KEY_ENTER)
	check(g.mode=="typing","park for a letter at a custom departure")
	if g.mode!="typing":quit(1);return
	await click("回车库")
	g.p=g.db.load_profile(g.p.id)
	var d=g.p.get("dispatch",{})
	check(d.get("station")==2 and d.get("route")==4 and d.get("backward")==true,"read back the unfinished letter and departure")
	if failed:quit(1);return
	for field in ["station","backward","route"]:
		var broken=g.p.duplicate(true)
		broken.dispatch[field]=18
		check(not g.db.validated(broken),"reject an invalid "+field)
	g.activate()
	g.play()
	check(g.mode=="typing" and g.world.coast.stop_name()=="风蚀石门" and g.world.coast.backward and not g.world.speed,"resume parked at the selected gate")
	await click("回车库")
	g.p.erase("dispatch")
	await tap(KEY_M)
	await click("选站出发")
	await click("雪山邮路")
	await click("切换到反向")
	await click("冰河吊桥")
	check(g.world.coast and g.world.coast.stop_name()=="冰河吊桥" and g.world.coast.backward,"the snow route can also start at its bridge")
	await click("回车库")
	for r in range(1,5):
		for i in 8:
			if r!=3 or i!=6:g.p.awards[Coast.mark_id(r,i)]=1
	await tap(KEY_M)
	await click("随机出发")
	check(g.world.coast.stop_name()=="花灯码头","surprise selects the only unstamped stop")
	await click("回车库")
	g.p.settings.off=["track"]
	await tap(KEY_M)
	check(not button("落日峡谷    ▶") and not button("选站出发") and not button("随机出发"),"track restriction also covers alternate departures")
	if not failed:print("PASS itinerary complete")
	quit(int(failed))
