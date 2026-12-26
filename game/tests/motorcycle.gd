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

func progress_lamps():
	var lit=0
	for c in g.ui.get_children():
		if c is Panel and c.size==Vector2(21,18) and c.get_theme_stylebox("panel").bg_color==Color(g.ui.SUN):lit+=1
	return lit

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
	await press("车型图鉴")
	await press("试装青柠套装" if c.biking else "试装金黄套装")
	check(g.mode=="style" and g.garage.draft.paint==2 and g.garage.draft.wardrobe.fin==0,"preview the striped coupe")
	await press("取消")
	check(g.p.wardrobe.fin==2 and g.p.wardrobe.rally,"preview leaves the car kit untouched")
	await press("骑摩托")
	check(c.biking and c.bike.visible and not c.bike.rider.visible and not c.kit.visible and not c.body.visible,"garage selects two wheels without car parts")
	if not c.biking:quit(1);return
	await shot("moto")
	await press("车型图鉴")
	await press("试装青柠套装" if c.biking else "试装金黄套装")
	check(g.mode=="style" and c.bike.paint.albedo_color.is_equal_approx(Color(c.COLORS[5])),"preview the green motorcycle")
	await press("取消")
	await press("看车尾")
	await press("看车头")
	await press("改装")
	await click(Vector2(75,571))
	await press("换轮毂")
	await press("装飞翼")
	await press("换风挡")
	await shot("style")
	check(c.bike.paint.albedo_color.is_equal_approx(Color(c.COLORS[5])) and c.bike.screen.scale.y>1.3,"preview separate paint and high screen")
	await press("取消")
	check(c.bike.paint.albedo_color.is_equal_approx(Color(c.COLORS[5])) and c.bike.screen.scale.y==1.,"cancel clears preview")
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
	check(c.biking and spec.paint==4 and spec.rim==3 and spec.screen==2 and spec.wings and g.p.coins==0,"motorcycle loadout saved and restored without charging coins")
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
	check(w.speed==0 and sign.target=="A" and sign.marker.visible,"bike stops at the letter companion")
	await shot("ride")
	key(KEY_A,true)
	key(KEY_A,false)
	key(KEY_LEFT,true)
	await frames(24)
	check(w.coast.distance>pos and g.p.trials.size()==1 and w.coast.lane<0 and c.bike.rotation.z>.15,"answer while accelerating and banking left")
	var trail=w.coast.jets[0]
	var outlet=c.bike.to_global(Vector3(-.657,1.148,1.508))
	if not w.low:check(trail.visible and (trail.global_transform*Vector3(0,0,-.5)).distance_to(outlet)<.015,"boost stays attached to the leaning exhaust")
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
			await press("只开车")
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
	check(c.biking and not c.bike.rider.visible and not c.body.visible,"bike arrives in base without car or pilot")
	var parked={}
	for part in c.bike.parts.values():parked[part]=part.transform
	await shot("parked")
	await press("变身")
	check(progress_lamps()==0,"transform starts with empty progress")
	await frames(120)
	check(progress_lamps()==2,"two joints lit halfway through transformation")
	check(c.fraction>.46 and c.fraction<.54 and c.bike.front.position.x<0 and c.bike.rear.position.x>0,"front and rear swing to different shoulders")
	await shot("unfold")
	await frames(140)
	check(c.biking and c.fraction==1. and c.mech.visible and c.bike.parts.SparkHead.visible and not c.joints.Head.visible and not c.joints.ArchL.visible and not c.joints.ArchR.visible and not c.body.visible and not c.kit.visible,"motorcycle gets its own robot helmet and armour")
	check(c.bike.front.position.y>3 and c.bike.rear.position.y>3 and c.bike.parts.Mask.position.y>3 and c.bike.parts.WingL.visible,"original wheels lights and optional wings mount on the robot")
	await shot("spark")
	var coins=g.p.coins
	await press("还原")
	await frames(48)
	check(progress_lamps()==3,"reverse progress follows the actual pose")
	await frames(202)
	check(progress_lamps()==0,"reverse completes at zero")
	var exact=true
	for part in parked:exact=exact and part.transform.is_equal_approx(parked[part])
	check(exact and not c.mech.visible and not c.bike.parts.SparkHead.visible,"restores every fitted bike part after a full cycle")
	await press("慢动作")
	await press("下一步")
	await frames(104)
	check(progress_lamps()==1 and is_equal_approx(c.fraction,c.STOPS[1]),"slow motion stops on the first joint")
	await press("上一步")
	await frames(104)
	await press("常速")
	check(c.fraction==0.,"backward step returns to motorcycle")
	await press("再看一次")
	await frames(85)
	await press("跳到末尾")
	check(progress_lamps()==5 and c.fraction==1. and g.p.coins==coins,"skipping to the end cannot double a reward")
	g.open_garage()
	check(c.biking and c.bike.visible and not c.mech.visible and not c.body.visible and g.p.bike==spec,"returns from robot to saved bike")
	g.school.choose(10)
	for k in "AS":
		g.school.key(k)
		await frames(73)
	g.open_garage()
	g.school.resume_course()
	check(g.mode=="course" and g.target=="D" and c.biking and c.fraction==c.STOPS[2],"resume assembly with the current motorcycle")
	for k in "DFJ":
		g.school.key(k)
		await frames(75)
	check(g.mode=="robot" and c.fraction==1. and c.bike.parts.SparkHead.visible,"five-key course finishes the bike robot")
	g.open_garage()
	await press("开汽车")
	g.garage.select("base")
	g.garage.robot("auto")
	await frames(252)
	check(c.fraction==1. and not c.biking and c.body.visible and c.joints.Head.visible and c.joints.ArchL.visible and c.joints.ArchR.visible and not c.bike.visible,"switching back restores original car robot")
	await shot("comet")
	g.open_garage()
	await press("骑摩托")
	g.garage.select("base")
	g.garage.robot("end")
	await frames(2)
	check(c.biking and c.bike.parts.SparkHead.visible and not c.body.visible and not c.joints.Head.visible,"switching back again leaves no car body")
	g.open_garage()
	g.p=g.db.fresh()
	g.activate()
	g.open_garage()
	check(not c.biking and not c.bike.visible and c.body.visible,"fresh profile never inherits the last rider")
	await process_frame
	if not failed:print("PASS motorcycle complete")
	quit(int(failed))
