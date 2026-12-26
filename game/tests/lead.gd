extends SceneTree

const ENTRY="伙伴追逐赛  ▶"
const LEAD="换我领跑"
const CHASE="换我追"
const WON="领跑成功！"
const LOST="再试一趟"
var g
var failed=false
var graphics=DisplayServer.get_name()!="headless"

func _initialize():run.call_deferred()

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed=true

func button(title):
	for child in g.ui.get_children():
		if child is Button and child.text==title and child.is_visible_in_tree():return child
	return null

func click(title):
	var b=button(title)
	if not b:
		check(false,"missing button "+title)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=b.get_rect().get_center()
		e.global_position=e.position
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

# Steer exclusively from the visible cue. Read the same counters the player sees.
func hud():
	var view={"steer":0,"hits":-1,"stars":-1,"gap":-1,"result":"","chasing":false,"margin":0}
	for child in g.ui.get_children():
		if not child is Label or not child.is_visible_in_tree():continue
		var label=child.text
		match label:
			"←  左边":view.steer=KEY_LEFT
			"右边  →":view.steer=KEY_RIGHT
			"超车 0 / 3":view.chasing=true
			WON,LOST:view.result=label
			_:
				if label.begins_with("加速带 ") and label.ends_with(" / 6"):
					view.hits=label.get_slice(" ",1).to_int()
				if label.begins_with("满星 ") and label.ends_with(" / 4"):
					view.stars=label.trim_prefix("满星").strip_edges().get_slice(" ",0).to_int()
				if label.ends_with(" 米") and label.trim_suffix(" 米").is_valid_int():
					view.gap=label.to_int()
				if label.begins_with("领先 ") or label.begins_with("落后 "):
					view.margin=label.get_slice(" ",1).to_int()*(1 if label.begins_with("领先 ") else -1)
	return view

func photo(label):
	g.set_physics_process(false)
	for i in 4:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.get_size()==Vector2i(1280,800) and image.save_jpg("user://"+label+".jpg",.95)==OK,"capture "+label)
	g.set_physics_process(true)

func learning_state():
	var p=g.p
	return [p.trials,p.skills,p.checkpoint,p.get("course",{}),p.get("typed",0),p.get("dispatch",{}),p.get("notebook",{}),p.plans,p.usage[g.clock.date].learn].duplicate(true)

func race(name,throttle,stars,goal=6,shot=""):
	var steering=0
	var hits=[]
	var turns=[]
	var margin=0
	var closest=INF
	var correction=0
	key(throttle,true)
	for frame in 40*Engine.physics_ticks_per_second+1:
		var view=hud()
		if view.hits>=0 and (not hits or hits.back()!=view.hits):hits.append(view.hits)
		if view.result:break
		margin=view.margin
		closest=minf(closest,margin)
		var towards=view.steer
		if goal==4 and view.hits==4 and towards:
			towards=KEY_LEFT if towards==KEY_RIGHT else KEY_RIGHT
		if graphics and view.hits==6:
			# Straighten up after the sixth pad for the finish photograph.
			if not correction:correction=KEY_LEFT if steering==KEY_RIGHT else KEY_RIGHT
			if view.gap>48:towards=correction
		if goal and steering!=towards:
			if steering:key(steering,false)
			steering=towards
			if steering:
				key(steering,true)
				turns.append(steering)
		if graphics and shot and view.hits==(1 if shot=="chaselead" else 0) and view.gap>=10 and view.gap<=14:
			print("LEAD ",name," capture_gap_m=",view.gap," hud_margin_m=",margin)
			await photo(shot)
			shot=""
		await physics_frame
	if steering:key(steering,false)
	key(throttle,false)
	var final=hud()
	print("LEAD ",name," pads=",hits," stars=",final.stars," result=",final.result," min_hud_m=",closest," last_hud_m=",margin)
	if goal:
		check(final.result==WON and hits==range(goal+1) and KEY_LEFT in turns and KEY_RIGHT in turns,name+" hits "+str(goal)+" pads and wins")
		check(final.stars==stars,name+" perfect routes for this vehicle "+str(stars))
		if graphics and shot:check(false,name+" missed pad photograph")
	else:
		check(final.result==LOST and hits==[0] and final.stars<=0,name+" throttle alone misses the pads and loses")
	check(button("再来一次") and button(CHASE) and button("回到驾驶"),name+" result actions")

func change_roles(name):
	await click(CHASE)
	var chase=hud()
	check(chase.chasing and chase.hits<0 and not chase.result and button(LEAD),name+" switches back to a fresh chase")
	await click(LEAD)
	var lead=hud()
	check(not lead.chasing and lead.hits==0 and not lead.result and lead.steer and button(CHASE),name+" switches to a fresh lead")

func ride(route,bike,stars):
	var name=("bike" if bike else "car")+str(route)
	var level=4 if route==3 else 2
	var throttle=KEY_UP if level==4 else KEY_SPACE
	g.p.settings.lock=level
	await click("开车地图")
	await click(g.garage.Coast.TITLES[route]+"    ▶")
	var road=g.world.coast
	if not road or not button(ENTRY):
		check(false,name+" missing chase entry")
		return
	check(road.route_id==route and g.world.car.biking==bike and g.garage.drive.level==level,name+" route, vehicle and gear")
	if route==2:await click("只开车")
	var prior=g.garage.letters.phase
	var records=learning_state()
	await click(ENTRY)
	await click(LEAD)
	tap(KEY_ENTER)
	check(g.mode=="free" and hud().hits==0 and button(CHASE),name+" starts without radio interruption")
	if failed:return
	if route==1 and not bike:
		await change_roles(name+" mid-race")
		var start=hud()
		tap(KEY_ESCAPE)
		var metres=road.distance
		var remaining=g.clock.left
		for i in 12:await physics_frame
		check(g.paused and road.distance==metres and g.clock.left==remaining,name+" pause freezes road and family clock")
		await click("继续玩")
		check(not g.paused and hud().hits==0 and hud().steer==start.steer,name+" resume preserves the pad cue")
		if not graphics:
			await race(name,throttle,0,0)
			if failed:return
			await click("再来一次")
			var retry=hud()
			check(retry.hits==0 and not retry.result and retry.steer==start.steer,name+" retry resets the run with the same first cue")
	if not graphics and level==4:
		await race(name+" four",throttle,stars-1,4)
		if failed:return
		await click("再来一次")
	var shot="bikelead" if bike else "chaselead"
	await race(name,throttle,stars,6,shot)
	if failed:return
	if graphics and not bike:await photo("leadwin")
	if not graphics and route==1 and not bike:
		await click("再来一次")
		await race(name+" repeat",throttle,stars)
		if failed:return
	await change_roles(name+" after finish")
	await click("回到驾驶")
	check(button(ENTRY) and not button(CHASE) and g.garage.letters.phase==prior and g.world.traffic.visible and road.pickups.visible,name+" exit restores ordinary driving and lesson preference")
	check(learning_state()==records,name+" no changes to lessons, prompts or study time")
	await click("回车库")
	check(g.mode=="garage" and not g.world.coast,name+" clean return to garage")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	tap(KEY_LEFT)
	for bike in [false,true]:
		if bike:await click("骑摩托")
		var routes=[3 if bike else 1] if graphics else [1,2,3,4]
		for i in routes.size():
			await ride(routes[i],bike,i+1)
			if failed:quit(1);return
	await click("收藏")
	var names=[]
	for child in g.ui.get_children():
		if child is Label and child.text.ends_with("领跑"):names.append(child.text)
	if graphics:
		check(names==["环岛长途汽车领跑","星夜花城摩托领跑"],"both vehicles have their own trophy")
		await photo("lead-album")
	else:
		check(names.size()==8 and names.has("落日峡谷汽车领跑") and names.has("落日峡谷摩托领跑") and names.count("环岛长途汽车领跑")==1 and names.has("星夜花城摩托领跑"),"eight unique medals visible in garage collection")
	if failed:quit(1);return
	print("PASS lead complete")
	quit()
