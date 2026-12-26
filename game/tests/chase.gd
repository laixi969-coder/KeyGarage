extends SceneTree
# Play through the HUD. Sample visible vehicle movement at a passing conflict.
const ENTRY="伙伴追逐赛  ▶"
const WON="追上啦！"
const LOST="下次再追"
var g
var failed=false
var graphics=DisplayServer.get_name()!="headless"

func _initialize():run.call_deferred()

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed=true

func button(title):
	for c in g.ui.get_children():
		if c is Button and c.text==title:return c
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
	e.keycode=code
	e.pressed=down
	root.push_input(e,true)

func tap(code):
	key(code,true)
	key(code,false)

func hud():
	var readout={"steer":0,"gap":-1,"passes":-1,"result":""}
	for c in g.ui.get_children():
		if not c is Label or not c.is_visible_in_tree():continue
		var text=c.text
		match text:
			"←  左边":readout.steer=KEY_LEFT
			"右边  →":readout.steer=KEY_RIGHT
			"并排":readout.gap=0
			WON,LOST:readout.result=text
			_:
				if text.begins_with("超车 ") and text.ends_with(" / 3"):
					readout.passes=text.get_slice(" ",1).to_int()
				if text.ends_with(" 米") and text.trim_suffix(" 米").is_valid_int():
					readout.gap=text.to_int()
	return readout

func photo(label):
	g.set_physics_process(false)
	for i in 4:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.get_size()==Vector2i(1280,800) and image.save_jpg("user://"+label+".jpg",.95)==OK,"capture "+label)
	g.set_physics_process(true)

func race(name,throttle,shot="",follow_cues=true):
	var steering=0
	var progress=[]
	var turns=[]
	var following=0
	var closest=INF
	var attacking=throttle and follow_cues
	if throttle:key(throttle,true)
	for frame in 40*Engine.physics_ticks_per_second+1:
		var view=hud()
		if view.passes>=0 and (not progress or progress.back()!=view.passes):
			progress.append(view.passes)
		if view.result:break
		if throttle and not follow_cues and view.gap>=0:
			closest=minf(closest,view.gap)
			if view.gap<=6:following+=1
		if attacking:
			if view.steer!=steering:
				if steering:key(steering,false)
				steering=view.steer
				if steering:
					key(steering,true)
					turns.append(steering)
			if graphics and shot and view.gap>=8 and view.gap<=12:
				print("CHASE ",name," capture_gap_m=",view.gap)
				await photo(shot)
				shot=""
		await physics_frame
	if steering:key(steering,false)
	if throttle:key(throttle,false)
	var result=hud().result
	print("CHASE ",name," progress=",progress," result=",result)
	if throttle and not follow_cues:
		print("FOLLOW closest_hud_m=",closest," ticks_within_6m=",following)
		check(result==LOST and progress==[0] and closest>=5 and following>=Engine.physics_ticks_per_second,name+" boost alone stays behind the bumper for at least one second and loses")
	else:
		check(result==(WON if throttle else LOST),name+(" wins by steering and boosting" if throttle else " falls behind without input"))
	check(button("再来一次") and button("换一组") and button("回到驾驶"),name+" result actions")
	if attacking:
		check(progress==[0,1,2,3] and KEY_LEFT in turns and KEY_RIGHT in turns,name+" HUD counts three passes with both directions")
		if graphics and shot:check(false,name+" never reached photograph distance")

func learning_state():
	var p=g.p
	return [p.trials,p.skills,p.checkpoint,p.get("typed",0),p.get("dispatch",{}),p.get("notebook",{}),p.usage[g.clock.date].learn].duplicate(true)

func ride(route,bike):
	var name=("bike" if bike else "car")+str(route)
	var level=4 if route==3 else 2
	g.p.settings.lock=level
	await click("开车地图")
	await click(g.garage.Coast.TITLES[route]+"    ▶")
	var road=g.world.coast
	if not road or not button(ENTRY):
		check(false,name+" missing chase entry")
		return
	check(road.route_id==route and g.world.car.biking==bike and g.garage.drive.level==level,name+" road, vehicle and gear")
	if route==2:await click("只开车")
	var prior=g.garage.letters.phase
	var records=learning_state()
	await click(ENTRY)
	tap(KEY_ENTER)
	check(g.mode=="free" and not button(ENTRY) and hud().passes==0,name+" chase starts without radio interruption")
	if failed:return
	if route==1:
		var original=hud().steer
		tap(KEY_ESCAPE)
		var metres=road.distance
		var remaining=g.clock.left
		for i in 12:await physics_frame
		check(g.paused and road.distance==metres and g.clock.left==remaining,name+" pause freezes road and family clock")
		await click("继续玩")
		check(not g.paused and hud().passes==0,name+" resume keeps the same round")
		await race(name,0)
		if failed:return
		if not graphics and not bike:
			await click("再来一次")
			await race(name,KEY_SPACE,"",false)
			if failed:return
		await click("换一组" if bike else "再来一次")
		var retry=hud()
		check(retry.passes==0 and not retry.result and retry.steer and (retry.steer!=original)==bike,name+(" remix changes the first cue" if bike else " replay keeps the first cue"))
	var shot=""
	if route==1 and not bike:shot="chasecar"
	if route==3 and bike:shot="chasebike"
	await race(name,KEY_UP if level==4 else KEY_SPACE,shot)
	if failed:return
	if graphics and route==2 and not bike:await photo("chasewon")
	check(learning_state()==records,name+" no new answers, tasks or lesson time")
	await click("回到驾驶")
	check(button(ENTRY) and not button("再来一次") and g.garage.letters.phase==prior and g.world.traffic.visible and road.pickups.visible,name+" exit restores road and learning preference")
	await click("回车库")
	check(g.mode=="garage" and not g.world.coast,name+" clean return to garage")

func cut_back(bike,delay):
	g.p.settings.lock=4
	await click("开车地图")
	await click("选站出发")
	await click("切换到反向")
	await click("风蚀石门")
	await click(ENTRY)
	var w=g.world
	var trip=w.coast
	var side=hud().steer
	var other=KEY_RIGHT if side==KEY_LEFT else KEY_LEFT
	key(KEY_UP,true)
	key(side,true)
	var ticks=0
	var player_step=0.
	var partner_step=0.
	var returned=false
	for i in 600:
		var view=hud()
		if not ticks and view.gap>=0 and view.gap<=4:
			key(side,false)
			key(other,true)
			ticks=1
		if ticks==delay:
			key(KEY_UP,false)
			key(KEY_DOWN,true)
		if ticks>delay and view.passes==0 and view.gap>6:
			returned=true
			break
		var lane=trip.lane
		var positions={}
		for car in w.traffic.cars:
			if car.visible:positions[car]=car.position
		await physics_frame
		if not ticks:continue
		ticks+=1
		player_step=maxf(player_step,absf(trip.lane-lane))
		for car in positions:
			if car.visible:partner_step=maxf(partner_step,car.position.distance_to(positions[car]))
	key(other,false)
	key(KEY_DOWN,false)
	print("CUT bike=",bike," brake_tick=",delay," player_m=",player_step," partner_m=",partner_step)
	check(returned and player_step<.2 and partner_step<.5,"cutting back and braking cannot teleport either vehicle")
	await click("回车库")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	tap(KEY_LEFT)
	for bike in [false,true]:
		if bike:await click("骑摩托")
		for route in range(1,g.garage.Coast.TITLES.size()):
			await ride(route,bike)
			if failed:quit(1);return
		if not graphics:
			# Brake while still alongside, then after both bumpers have cleared.
			for delay in [54,126]:
				await cut_back(bike,delay)
				if failed:quit(1);return
	print("PASS chase complete")
	quit()
