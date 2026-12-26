extends SceneTree
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func button(title):
	for child in g.ui.get_children():
		if child is Button and child.text==title:return child
	return null

func click(title):
	var b=button(title)
	if not b:
		check(false,"missing button "+title)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=b.get_rect().get_center()
		e.global_position=e.position
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
	await process_frame

func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=down
	g._input(e)

func photo(label):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	for i in 4:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+label+".jpg",.95)
	g.set_physics_process(true)

func finish(trip,steer,label=""):
	var held=0
	if steer:key(KEY_SPACE,true)
	# Follow the on-screen direction, releasing before the car coasts to
	# the middle of the gate. No teleports or scripted assistance.
	for i in 2000:
		if button("再来一次"):break
		if steer:
			var side=0
			for child in g.ui.get_children():
				if child is Label:
					if child.text=="←  左边":side=-1
					if child.text=="右边  →":side=1
			if not side:check(false,"direction disappeared");break
			var wanted=0
			if trip.lane*side<2.35:wanted=KEY_RIGHT if side>0 else KEY_LEFT
			if wanted!=held:
				if held:key(held,false)
				held=wanted
				if held:key(held,true)
			if label and trip.challenge.line-trip.distance<14.:
				await photo(label)
				label=""
		await physics_frame
	if held:key(held,false)
	if steer:key(KEY_SPACE,false)
	return button("再来一次")!=null

func ride(route,bike):
	var w=g.world
	var name=("bike" if bike else "car")+str(route)
	var entry="摩托绕旗  ▶" if bike else "跑车冲门  ▶"
	g.garage.select("track",route)
	await process_frame
	var trip=w.coast
	if route==1:await photo("entry"+name)
	if route==2:await click("只开车")
	var before=g.garage.letters.phase
	var stamps=trip.stamps(g.p,route)
	var score=trip.score
	await click(entry)
	var c=trip.challenge
	if not c:check(false,name+" cannot enter");return
	var original=c.sides.duplicate()
	var gaps=c.gaps.duplicate()
	key(KEY_ENTER,true)
	key(KEY_ENTER,false)
	check(g.mode=="free" and not button("＋") and not w.traffic.visible and not trip.pickups.visible,name+" clear course, no radio interruption, gear lock respected")
	if route==1:
		g.pause_game()
		var start=trip.distance
		for i in 12:await physics_frame
		check(trip.distance==start,name+" pause holds the course")
		g.resume()
		var rolled=await finish(trip,false)
		check(rolled and c.results.count(0)==5,name+" auto cruise alone scores 0/5")
		if not rolled:return
		await click("再来一次")
		check(c.sides==original and c.gaps==gaps and c.results.is_empty(),name+" replay keeps directions and distances")
	var won=await finish(trip,true,"new"+name)
	if not won:check(false,name+" missing finish");return
	check(c.results.size()==5 and not c.results.has(0),name+" steering passes all five targets")
	check((c.best==5 and c.results.count(2)==4) if bike else c.results.count(2)>0,name+" linked turns or precise sprints")
	check(trip.score==score and trip.stamps(g.p,route)==stamps and g.p.checkpoint.is_empty(),name+" trial neither harvests stars nor creates lessons")
	if route==1:await photo("finish"+name)
	await click("换一组")
	check(c.sides!=original and c.results.is_empty(),name+" mix changes the line")
	await click("回正")
	check(trip.lane==0. and trip.challenge==c,name+" recenter keeps the round")
	await click("回到驾驶")
	check(not trip.challenge and w.traffic.visible and trip.pickups.visible and g.garage.letters.phase==before,name+" exit restores traffic, stars and previous learning mode")
	if route==1:
		for i in 370:
			if g.garage.letters.stopped():break
			await physics_frame
		check(g.garage.letters.stopped() and not button(entry),name+" lessons resume and a pending letter cannot be skipped")
		var code=g.garage.letters.target.unicode_at(0)
		key(code,true)
		key(code,false)
	await click("回车库")
	check(not w.coast and g.mode=="garage",name+" clean return")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.settings.lock=2
	g.p.paint=2
	g.p.wardrobe={"fin":2,"rim":3,"rally":true}
	g.open_garage()
	for bike in [false,true]:
		if bike:await click("骑摩托")
		for route in range(1,g.garage.Coast.TITLES.size()):
			await ride(route,bike)
			if failed:quit(1);return
	g.p.settings.lock=4
	g.garage.select("track",3)
	await click("摩托绕旗  ▶")
	key(KEY_UP,true)
	for i in 220:await physics_frame
	key(KEY_UP,false)
	var c=g.world.coast.challenge
	key(KEY_DOWN,true)
	for i in 200:await physics_frame
	key(KEY_DOWN,false)
	check(g.world.speed<0 and c.results.size()==1,"reversing after the first flag does not score it twice")
	g.clock.left=.2
	for i in 20:await physics_frame
	check(g.mode=="wash" and not g.world.coast,"family time limit exits the trial")
	if not failed:print("PASS challenge complete")
	quit(int(failed))
