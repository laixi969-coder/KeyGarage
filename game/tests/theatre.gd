extends SceneTree

var g
var failed=false
var graphics=DisplayServer.get_name()!="headless"

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func frames(n):
	for i in n:await physics_frame

func button(title):
	for c in g.ui.get_children():
		if c is Button and c.text==title:return c
	return null

func caption(line):
	for c in g.ui.get_children():
		if c is Label and line in c.text:return true
	return false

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

func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)
	await process_frame

func shot(label):
	if not graphics:return
	g.set_physics_process(false)
	for i in 4:await RenderingServer.frame_post_draw
	var picture=root.get_texture().get_image()
	var path="user://theatre-"+label+".jpg"
	check(picture.get_size()==Vector2i(1280,800) and picture.save_jpg(path,.95)==OK,"capture "+label)
	g.set_physics_process(true)

func until(text):
	for i in 300:
		if caption(text):return true
		await physics_frame
	check(false,"unreached scene "+text)
	return false

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	await key(KEY_RIGHT)
	await shot("door")
	await key(KEY_X)
	var letter=g.palace.question.target
	var today=g.p.usage[g.clock.date]
	var before=g.p.palace.duplicate(true)
	var learned=today.learn
	var remaining=g.clock.left
	await click("花园剧场")
	check(button("开演  ▶") and not g.palace.question,"theatre suspends an existing letter")
	if failed:quit(1);return
	await click("换戏服")
	await click("玫瑰花")
	await shot("edit")
	await key(KEY_RIGHT)
	await click("蹦蹦花桥")
	await key(KEY_RIGHT)
	await key(KEY_A)
	check(g.p.palace==before and caption("点亮") and caption("玫瑰花"),"three choices preview a connected story without changing the child")
	await key(KEY_SPACE)
	await frames(96)
	await shot("wish")
	var cast=g.palace.theatre
	var pose=cast.gift.position
	await click("Ⅱ")
	var paused=g.clock.left
	await frames(30)
	check(g.paused and g.clock.left==paused and cast.gift.position==pose,"pause freezes stage and family clock")
	await key(KEY_ESCAPE)
	if not await until("第二幕"):quit(1);return
	await frames(45)
	pose=cast.gift.position
	await frames(53)
	check(cast.gift.position.distance_to(pose)>.15 and caption("花桥"),"the selected present moves over the flower bridge")
	await shot("bridge")
	if not await until("第三幕"):quit(1);return
	await frames(192)
	await shot("stars")
	if not await until("谢幕"):quit(1);return
	await shot("end")
	var saved=g.p.palace.get("show",{}).duplicate(true)
	check(saved.get("acts")==[1,1,0] and saved.costume.dress==7 and g.p.palace.dress==before.dress,"complete performance stores choices and stage costume only")
	check(g.p.trials.is_empty() and today.learn==learned and g.clock.left<remaining,"theatre uses play time only")
	if failed:quit(1);return
	await click("改编故事")
	await click("草莓蛋糕")
	await key(KEY_RIGHT)
	await key(KEY_D)
	await key(KEY_RIGHT)
	await key(KEY_S)
	await click("开演  ▶")
	if not await until("第二幕"):quit(1);return
	await frames(116)
	await shot("relay")
	if not await until("第三幕"):quit(1);return
	await frames(200)
	await shot("flowers")
	await key(KEY_ESCAPE)
	check(not g.paused and button("花园剧场") and g.p.palace.show==saved and g.palace.question.get("target")==letter,"Escape during the finale keeps the old play and restores the letter")
	await key(letter.unicode_at(0))
	await frames(85)
	check(g.p.trials.size()==1 and g.p.trials[0].first_key=="X" and g.p.palace.built==1,"returning preserves the original first error and castle action")
	await click("回首页")
	await key(KEY_LEFT)
	check(g.mode=="garage" and not g.p.get("palace",{}).has("show"),"the other profile never inherits a play")
	await click("回首页")
	await key(KEY_RIGHT)
	await click("花园剧场")
	check(caption("玫瑰花") and g.p.palace.show==saved,"the last finished script opens after a disk reload")
	await key(KEY_A)
	await key(KEY_RIGHT)
	await key(KEY_A)
	await key(KEY_RIGHT)
	await click("兔兔舞会")
	await key(KEY_ENTER)
	if not await until("第二幕"):quit(1);return
	await frames(107)
	await shot("flight")
	if not await until("第三幕"):quit(1);return
	await frames(180)
	await shot("dance")
	if not await until("谢幕"):quit(1);return
	check(g.p.palace.show.acts==[0,0,2],"a complete new ending replaces the previous script")
	await click("再演一遍")
	check(caption("第一幕") and caption("星星灯"),"replay starts from act one with the new gift")
	await click("改剧本")
	await click("回城堡")
	check(button("小兔工坊") and g.p.palace.built==1,"exit restores the former room")
	if not graphics:
		await remix()
		await guardrails()
	if not failed:print("PASS theatre complete")
	quit(1 if failed else 0)

func remix():
	await click("试衣间")
	await click("我的搭配")
	await click("换发型")
	await click("收藏搭配")
	await click("返回试衣间")
	await click("小花房")
	await click("花园剧场")
	await click("换戏服")
	await click("换戏服")
	var keys=[KEY_A,KEY_S,KEY_D]
	var previews={}
	for gift in keys:
		for route in keys:
			for ending in keys:
				for code in [gift,KEY_RIGHT,route,KEY_RIGHT,ending]:await key(code)
				var script=""
				for node in g.ui.get_children():
					if node is Button and "\n" in node.text:script+=node.text
				previews[script]=true
				await key(KEY_RIGHT)
	check(previews.size()==27,"all 27 combinations have distinct visible storyboards")
	await key(KEY_SPACE)
	for scene in ["第二幕","第三幕","谢幕"]:
		if not await until(scene):return
	var d=g.p.palace
	check(d.show.costume==d.looks[0] and d.show.acts==[2,2,2] and d.dress==0,"custom fitting-room favourite becomes a costume without changing the worn dress")
	await click("再演一遍")
	await click("Ⅱ")
	await click("回城堡")
	check(button("花园剧场") and d.room=="flowers" and not g.paused,"pause menu can leave a replay for the original flower room")

func guardrails():
	var show=g.p.palace.show
	for bad in [null,[],{},{"acts":[0,0],"costume":show.costume},{"acts":[1,1,3],"costume":show.costume},{"acts":[0,0,.5],"costume":show.costume},{"acts":[0,1,2],"costume":{}},{"acts":show.acts,"costume":show.costume,"bonus":1}]:
		var broken=g.p.duplicate(true)
		broken.palace.show=bad
		check(not g.db.validated(broken),"reject malformed play")
	var broken=g.p.duplicate(true)
	broken.palace.show.costume.crown=-1
	check(not g.db.validated(broken),"reject malformed costume")
	g.p.settings.low=true
	g.activate()
	await click("回首页")
	await key(KEY_RIGHT)
	await click("花园剧场")
	await key(KEY_SPACE)
	if not await until("第二幕"):return
	var at=g.palace.theatre.gift.position
	await frames(85)
	check(g.world.low and at==g.palace.theatre.gift.position,"reduced motion holds a still pose within each scene")
	g.clock.left=60.04
	await frames(6)
	check(caption("还有一分钟"),"family reminder remains visible during a play")
	g.clock.left=.04
	await frames(7)
	check(g.mode=="review" and g.p.palace.show==show,"time limit stops the show without replacing a saved script")
