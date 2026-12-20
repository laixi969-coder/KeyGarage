extends SceneTree
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func click(at):
	for state in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=at
		e.global_position=at
		e.pressed=state
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
	await process_frame

func press(text):
	for b in g.ui.get_children():
		if b is Button and b.text==text:
			await click(b.get_rect().get_center())
			return
	check(false,"missing "+text)

func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=down
	g._input(e)

func frames(n):
	for i in n:await physics_frame

func shot(label):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	await g.capture(label)
	g.set_physics_process(true)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.paint=2
	g.p.wardrobe={"fin":2,"rim":3,"rally":true}
	g.p.level=2
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	g.open_garage()
	var w=g.world
	var c=w.car
	check(c.body.visible and not c.biking and not g.p.has("bike"),"legacy profile starts with original car")
	await press("骑摩托")
	check(c.biking and c.bike.visible and not c.bike.rider.visible and not c.kit.visible and not c.body.visible,"garage selects two wheels without car parts")
	if not c.biking:quit(1);return
	await shot("moto")
	await press("改装")
	await click(Vector2(75,571))
	await press("换轮毂")
	await press("装飞翼")
	await press("换风挡")
	await shot("style")
	check(c.bike.paint.albedo_color.is_equal_approx(Color(c.COLORS[5])) and c.bike.screen.scale.y>1.3,"preview separate paint and high screen")
	await press("取消")
	check(c.bike.paint.albedo_color.is_equal_approx(Color(c.COLORS[1])) and c.bike.screen.scale.y==1.,"cancel clears preview")
	await press("改装")
	await click(Vector2(75,493))
	await press("装飞翼")
	await press("换轮毂")
	await press("换风挡")
	await press("装上")
	g.p=g.db.load_profile(g.p.id)
	g.activate()
	g.open_garage()
	var spec=g.p.bike
	check(c.biking and spec.paint==4 and spec.rim==1 and spec.screen==2 and spec.wings and g.p.coins==0,"motorcycle loadout saved and restored without charging coins")
	for invalid in [{"paint":6},{"wings":3},{"rim":-1},{"screen":2.1},{"selected":"yes"},[]]:
		var broken=g.p.duplicate(true)
		broken.bike=invalid
		check(not g.db.validated(broken),"reject invalid bike option "+str(invalid))
	await press("改装")
	await press("默认")
	await press("装上")
	await press("改装")
	await press("撤销改装")
	check(c.biking and g.p.bike==spec,"undo restores only bike upgrades")
	w.orbit=1.36
	await frames(2)
	await shot("side")
	await press("开汽车")
	check(not c.biking and not c.bike.visible and c.kit.visible and c.paint.albedo_color.is_equal_approx(Color(c.COLORS[2])) and g.p.wardrobe.rim==3,"car paint rims and body preserved")
	await press("骑摩托")
	await press("环岛长途")
	check(g.mode=="free" and w.coast and c.bike.rider.visible,"selected bike carries the rider onto the island")
	key(KEY_SPACE,true)
	await frames(265)
	var sign=g.garage.letters
	var pos=w.coast.distance
	check(w.speed>20 and sign.target=="A" and sign.marker.visible,"bike and letter companion travel together")
	await shot("ride")
	key(KEY_A,true)
	key(KEY_A,false)
	key(KEY_LEFT,true)
	await frames(24)
	check(w.coast.distance>pos and g.p.trials.size()==1 and w.coast.lane<0 and c.bike.rotation.z>.15,"answer while accelerating and banking left")
	var trail=w.coast.jets[0]
	var outlet=c.bike.to_global(Vector3(-.47,.887,1.392))
	if not w.low:check(trail.visible and (trail.global_transform*Vector3(0,0,-.45)).distance_to(outlet)<.15,"boost stays attached to the leaning exhaust")
	await shot("lean")
	key(KEY_LEFT,false)
	key(KEY_SPACE,false)
	await frames(60)
	check(absf(c.bike.rotation.z)<.02,"bike straightens after releasing steering")
	await press("回车库")
	for zone in ["city","track","blocks","stunt"]:
		g.garage.select(zone)
		key(KEY_SPACE,true)
		await frames(55)
		check(c.biking and c.bike.rider.visible and w.driver.position.length()>1 and w.speed>6,"bike rides in "+zone)
		if zone=="stunt":
			for i in 600:
				if g.p.awards.has("loop"):break
				await physics_frame
			check(g.p.awards.has("loop"),"bike completes the vertical loop")
		key(KEY_SPACE,false)
		g.open_garage()
	g.play()
	check(g.mode=="ask" and c.biking and c.bike.rider.visible,"wall lesson keeps the selected rider")
	var answer=g.target.unicode_at(0)
	key(answer,true)
	key(answer,false)
	await frames(155)
	check(w.impact and c.biking,"motorcycle can launch through the wall")
	g.open_garage()
	g.garage.select("base")
	g.garage.robot("auto")
	await frames(260)
	check(not c.biking and c.fraction==1. and not c.bike.visible and c.mech.visible,"transformation uses the original car")
	g.open_garage()
	check(c.biking and c.bike.visible and not c.mech.visible and not c.body.visible,"returns from robot to saved bike")
	g.p=g.db.fresh()
	g.activate()
	g.open_garage()
	check(not c.biking and not c.bike.visible and c.body.visible,"fresh profile never inherits the last rider")
	await process_frame
	if not failed:print("PASS motorcycle complete")
	quit(int(failed))
