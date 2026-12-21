extends SceneTree
var g
var failed=false
func _initialize():run.call_deferred()
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)
func frames(n):
	for i in n:await physics_frame
func shot(label,tint=null):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	await g.capture(label)
	g.set_physics_process(true)
	if tint==null:return
	# Sample only the middle of the game view, excluding the HUD and palette.
	# This catches a poster covering a perfectly correct underlying 3D rig.
	var img=Image.load_from_file("user://"+label+".png")
	var matches=0
	for y in range(int(img.get_height()*.33),int(img.get_height()*.83),3):
		for x in range(int(img.get_width()*.41),int(img.get_width()*.59),3):
			var px=img.get_pixel(x,y)
			if px.s>.34 and px.v>.31 and absf(wrapf(px.h-tint.h,-.5,.5))<.052:matches+=1
	check(matches>24,label+" has visible body paint in the rendered centre")
func key(k,down,echo=false):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	e.echo=echo
	root.push_input(e,true)
func tap(k):
	key(k,true)
	key(k,false)
func button(label):
	for node in g.ui.get_children():
		if node is Button and node.text==label:return node
	return null
func caption(label):
	for node in g.ui.get_children():
		if node is Label and label in node.text:return true
	return false
func press(label):
	var b=button(label)
	if not b:check(false,"missing "+label);return
	click(b.get_rect().get_center())
func click(point):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=point
		e.global_position=point
		e.pressed=down
		root.push_input(e,true)

func choose_paint(index):
	click(Vector2(73,204+index*73))

func same_vehicle(bike,color):
	var c=g.world.car
	if not c.is_visible_in_tree() or c.biking!=bike or not c.active_paint().albedo_color.is_equal_approx(color):return false
	if bike:
		return c.bike.visible and not c.body.visible and c.bike.parts.WingL.visible and c.bike.screen.scale.y>1.3 and c.bike.rims.albedo_color.is_equal_approx(Color("ffb12a"))
	return c.body.visible and (not c.bike or not c.bike.visible) and c.parts.Spoiler.visible and c.parts.Spoiler.scale.x>1.2 and c.rims.albedo_color.is_equal_approx(Color("ffad2a"))

func tour(bike):
	var id="bike" if bike else "car"
	var slot=3 if bike else 4
	var c=g.world.car
	var tint=Color("9857ed" if bike else "f73349")
	if bike:press("骑摩托")
	press("改装")
	choose_paint(slot)
	press("换轮毂")
	if bike:
		press("换风挡")
		press("装飞翼")
	else:press("换尾翼")
	check(same_vehicle(bike,tint),id+" live preview")
	await shot("style_"+id,tint)
	press("看变形")
	check(c.mech.visible and c.fraction==1. and c.joints.Head.visible!=bike,id+" live armour preview")
	choose_paint(1)
	check(c.active_paint().albedo_color.is_equal_approx(Color("02bfe3")) and c.fraction==1.,id+" repaint without losing robot")
	choose_paint(slot)
	await shot("preview_"+id,tint)
	press("看车辆")
	check(same_vehicle(bike,tint) and not c.mech.visible,id+" preview reverses without losing fittings")
	press("看变形")
	var balance=g.p.coins
	press("装上" if bike else "10 币装上")
	check(g.mode=="garage" and g.p.coins==balance-(0 if bike else 10),id+" fitted at displayed price")
	tap(KEY_X)
	check(same_vehicle(bike,tint),id+" arbitrary keys keep colour and fittings")
	press("改装")
	choose_paint(1)
	press("看变形")
	press("取消")
	check(same_vehicle(bike,tint),id+" cancelled preview restores all parts")
	g.p=g.db.load_profile(g.p.id)
	g.activate()
	g.open_garage()
	check(same_vehicle(bike,tint),id+" persisted through reload")
	await shot("parked_"+id,tint)
	press("车型图鉴")
	await shot("pair_"+id)
	press("回车库")
	press("看车尾")
	await shot("rear_"+id,tint)
	tap(KEY_D)
	tap(KEY_S)
	press("环岛长途")
	await frames(14)
	check(g.world.coast and same_vehicle(bike,tint) and not c.lift,id+" island uses parked configuration")
	await shot("ride_"+id,tint)
	press("回车库")
	for i in range(1,6):
		press("开车地图")
		click(Vector2(274+i%3*368,333+int(i/3)*226))
		check(g.world.zone==g.garage.ZONES[i] and same_vehicle(bike,tint),id+" "+g.garage.ZONES[i]+" keeps fittings")
		if i<5:
			press("复位")
			check(same_vehicle(bike,tint),id+" reset in "+g.world.zone)
			press("回车库")
		else:
			press("跳到末尾")
			await frames(2)
			check(c.mech.visible and c.biking==bike and c.active_paint().albedo_color.is_equal_approx(tint),id+" armour colour")
			await shot("mech_"+id,tint)
			press("跳到末尾")
			check(same_vehicle(bike,tint) and not c.mech.visible,id+" robot reversal")
			press("回库")
	g.school.choose(8)
	g.school.save_item()
	check(g.p.work_paint==slot and g.p.work==("疾风 07" if bike else "彗星 07"),id+" saved computer work")
	press("出发   ▶")
	check(g.mode=="ask" and same_vehicle(bike,tint),id+" wall lesson")
	tap(g.target.unicode_at(0))
	g.open_garage()

func build():
	g.home()
	press("女孩   ·   星光城堡    ▶")
	var d=g.p.palace
	var steps=true
	for i in 9:
		if not g.palace.question:check(false,"missing build question");return
		var k=g.palace.question.target.unicode_at(0)
		tap(KEY_X)
		steps=steps and d.built==i
		tap(k)
		tap(k)
		await frames(84)
		steps=steps and d.built==i+1 and g.palace.stage.pieces.filter(func(piece):return piece.visible).size()==i+1
		if i==3:await shot("building")
	check(steps,"each correct answer adds exactly one visible part, no credit for X")
	var coins=g.p.coins
	var trials=g.p.trials.size()
	g.home()
	press("女孩   ·   星光城堡    ▶")
	d=g.p.palace
	var roof=d.roof
	tap(KEY_A)
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	check(g.mode=="castle" and d.built==9 and d.roof==roof and not g.palace.question and not caption("魔法纸条") and button("再搭一座"),"completed save stays complete without another job")
	await shot("completed")
	press("换屋顶颜色")
	check(d.built==9 and d.roof!=roof and g.p.trials.size()==trials and coins==g.p.coins,"only the roof control changes roof colour")
	press("试衣间")
	var target=g.palace.question.get("target","")
	tap(KEY_X)
	press("搭城堡")
	press("再搭一座")
	check(d.built==0 and d.roof!=roof and g.p.awards.has("palace") and target in "FJK" and g.palace.question.get("target","")==target,"rebuild retains the roof, badge and next group")
	await shot("again")
	if not target:return
	tap(target.unicode_at(0))
	await frames(84)
	check(d.built==1 and g.p.trials.back().first_key=="X","return to the same first attempt after visiting a finished room")
	press("自由玩")
	for i in 8:
		tap(KEY_SPACE)
		await frames(84)
	check(d.built==9 and g.p.coins==coins and g.p.trials.size()==trials+1,"free replay does not award coins or practice credit twice")
	press("公主彩妆")
	press("贴花钿")
	click(Vector2(220,587))
	await frames(84)
	press("试衣间")
	press("换发型")
	click(Vector2(149,587))
	await frames(84)
	check(d.hair==1 and not d.dress and not d.crown and d.sticker==2,"direct selection only changes the chosen accessory")
	press("冰雪公主")
	await frames(84)
	check(d.sticker==2 and d.hair==2,"outfit preserves makeup")

func new_routes():
	g.p.settings.off=["track"]
	press("开车地图")
	check(not button("雪山邮路    ▶") and not button("星夜花城    ▶"),"family track lock covers all long roads")
	g.p.settings.off=[]
	g.open_garage()
	for route in [2,3]:
		press("开车地图")
		if route==2:await shot("routes")
		press("雪山邮路    ▶" if route==2 else "星夜花城    ▶")
		var w=g.world
		var trip=w.coast
		if not trip:check(false,"long route not found");return
		var ok=trip.length>4000. and trip.route_id==route
		for k in 256:
			var x=trip.frame(trip.length*k/256.)
			ok=ok and x.is_finite() and abs(x.basis.z.y)<.3
		print("ROAD ",route," length_m=",trip.length)
		check(ok and trip.position_at(0).distance_to(trip.position_at(trip.length))<.01,"continuous closed route "+str(route))
		var coins=g.p.coins
		var first=g.garage.letters
		for i in 8:
			trip.distance=trip.length*(i+.14)/8.
			trip.recenter(w)
			trip.advance(w,g.garage.drive,0.,0.)
			g.garage.road_info()
			if i==0 or i==1:await shot(("snow" if route==2 else "night")+str(i))
			first.remaining=0.
			await frames(3)
			if not first.stopped():check(false,"road question missing");return
			var at=trip.distance
			tap(KEY_X)
			await frames(2)
			ok=ok and first.stopped() and trip.distance==at and trip.stamps(g.p,route)==i
			tap(first.target.unicode_at(0))
			ok=ok and not first.stopped() and trip.stamps(g.p,route)==i+1
			first.remaining=0.
			await frames(3)
		check(ok and g.p.awards.has("tour."+str(route)),"stamp each district once after a correct key")
		var bounty=g.p.coins
		trip.deliver(g)
		check(g.p.coins==bounty and bounty>=coins and trip.stamps(g.p,route)==8,"repeated delivery gives no duplicate prize")
		if route==3:
			tap(KEY_ENTER)
			press("回车库")
			g.p=g.db.load_profile(g.p.id)
			g.activate()
			g.play()
			check(g.mode=="typing" and w.coast and w.coast.route_id==route and w.speed==0,"unfinished mission reopens on the same long route")
			press("回车库")
		else:press("回车库")

func hobbies():
	press("小花房")
	press("边玩边学")
	for i in 3:
		click(Vector2(130,310+84*[2,0,1][i]))
		tap(KEY_X)
		check(g.p.palace.flowers.size()==i,"wrong key cannot arrange flower "+str(i))
		if not g.palace.question:check(false,"flower prompt missing");return
		tap(g.palace.question.target.unicode_at(0))
		await frames(85)
	await shot("flowers")
	check(g.p.palace.flowers==[2,0,1] and button("再插一桌花"),"three chosen vases finish the table")
	press("找小兔")
	await shot("rabbit")
	for i in 6:
		if not g.palace.question:check(false,"rabbit question missing");return
		tap(g.palace.question.target.unicode_at(0))
		await frames(86)
		if i==1:
			g.home()
			press("女孩   ·   星光城堡    ▶")
			check(g.p.palace.hops==2 and g.p.palace.flowers.size()==3,"flower colours and bunny progress persist")
	await shot("party")
	check(g.p.palace.hops==6 and not g.palace.question and button("再找一次") and g.p.awards.has("bunny"),"six hops lead to a real ending")
	press("再找一次")
	check(g.p.palace.hops==0 and g.p.palace.built==9 and g.p.palace.flowers.size()==3,"replay only resets this activity")
	press("自由玩")
	for room in ["去餐厅","去卧室"]:
		press(room)
		for j in 3:
			tap(KEY_SPACE)
			await frames(83)
	press("搭城堡")
	check(g.p.awards.has("ballroom") and g.palace.stage.lanterns.visible,"all seven activities light the completed castle")
	await shot("festival")
	g.home()
	press("女孩   ·   星光城堡    ▶")
	check(g.palace.stage.lanterns.visible and g.palace.collected(g)==7,"lantern festival survives a restart")
	for bad in [{"flowers":[1,4]},{"hops":7},{"flowers":0}]:
		var invalid=g.p.duplicate(true)
		invalid.palace.merge(bad,true)
		check(not g.db.validated(invalid),"malformed activity rejected")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	check(g.p.paint==2 and g.p.wardrobe.fin==0,"new driver gets the gold coupe")
	# Exercise migration of the earlier, sparsely populated wardrobe.
	g.p.paint=0
	g.p.wardrobe={}
	g.p.bike={"selected":false}
	g.p.coins=23
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	g.open_garage()
	await tour(false)
	await tour(true)
	press("开汽车")
	check(same_vehicle(false,Color("f73349")),"car survives bike changes")
	g.p.wardrobe.rally=true
	g.p.wardrobe.hat=2
	g.p.awards.erase("paint4")
	g.open_garage()
	var balance=g.p.coins
	press("改装")
	press("换轮毂")
	press("装上")
	check(g.p.coins==balance and g.p.wardrobe.rim==2,"legacy installed colour is not charged on a rim change")
	press("改装")
	press("默认")
	press("装上")
	check(g.p.wardrobe.rally and g.world.car.kit.visible and g.p.wardrobe.hat==2 and g.world.car.paint.albedo_color.is_equal_approx(Color("0badcf")),"factory paint respects model and companion")
	press("改装")
	press("撤销改装")
	check(g.p.paint==4 and g.p.wardrobe.rally and g.p.wardrobe.rim==2,"undo recovers rally kit")
	press("改装")
	press("默认")
	press("装上")
	press("改装")
	choose_paint(4)
	check(button("装上") and not button("10 币装上"),"previously fitted legacy colour is still owned")
	press("取消")
	await new_routes()
	await build()
	await hobbies()
	if not failed:print("PASS continuity complete")
	g.quit()
