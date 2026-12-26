extends SceneTree
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed=true

func button(title,skip=0):
	for child in g.ui.get_children():
		if child is Button and child.text==title:
			if not skip:return child
			skip-=1
	return null

func click(title,skip=0):
	var node=button(title,skip)
	if not node:
		check(false,"missing "+title+" in "+g.mode)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=node.get_rect().get_center()
		e.global_position=e.position
		e.pressed=down
		root.push_input(e,true)

func tap(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)

func select_class(slot):
	click("练习室")
	click("",slot)

func fresh():
	g.save()
	g.p=g.db.fresh()
	g.activate()
	g.open_garage()

func legacy_castle():
	# An older export can supply the same fixture via outfit_compat.gd -- seed.
	var child=g.db.fresh()
	child.theme="castle"
	child.coins=53
	child.palace={"dress":2,"built":7,"meal":3,"room":"dress"}
	if "--wardrobe-seed" in OS.get_cmdline_user_args():
		var old=g.db.get_script().new()
		old.root="user://qa/wardrobe/2/"
		var ids=old.ids()
		if ids.size()!=1:
			check(false,"missing legacy test fixture")
			return
		child=old.load_profile(ids[0])
	g.guardian.family.activate_profile(child)
	tap(KEY_RIGHT)
	check(g.mode=="castle" and g.p.palace.dress==2 and g.p.palace.meal==3 and g.p.palace.built==7 and g.p.coins==53 and g.palace.first==null,"old castle without an attempt keeps room progress and starts clean")
	tap(g.palace.question.target.unicode_at(0))
	check(g.p.trials.size()==1 and g.p.trials[0].first_key==g.p.trials[0].target,"old castle can still answer once")
	click("回首页")
	tap(KEY_LEFT)

func castle_return():
	tap(KEY_RIGHT)
	if g.mode!="castle":
		check(false,"castle entrance")
		return
	# In the third pass this would count as independent if the miss were lost.
	for n in 6:
		tap(g.palace.question.target.unicode_at(0))
		for frame in 86:await physics_frame
	var target=g.palace.question.target
	check(g.palace.hint==0 and g.p.palace.built==6,"castle reaches an unassisted prompt")
	tap(KEY_Z)
	var latency=g.palace.latency
	var shown=g.palace.started
	var first_at=g.palace.first_at
	click("回首页")
	var data=g.db.load_profile(g.p.id)
	check(data.get("checkpoint",{}).get("target")==target and data.trials.size()==6,"castle stores a pending miss without awarding a piece")
	g.guardian.family.activate_profile(data)
	tap(KEY_RIGHT)
	check(g.palace.question.target==target and g.palace.hint>=2 and g.p.palace.built==6,"home and reload keep the same castle prompt and help")
	tap(KEY_X)
	tap(g.palace.question.target.unicode_at(0))
	var t=g.p.trials.back()
	check(g.p.trials.size()==7 and g.p.palace.built==7 and not g.p.checkpoint and t.target==target and t.first_key=="Z" and t.result=="assisted" and t.shown==shown and t.first_at==first_at and t.latency==latency,"castle retains only the first mistake and clears it on success")
	for frame in 86:await physics_frame
	tap(KEY_X)
	click("回首页")
	g.p.settings.letters="Q"
	tap(KEY_RIGHT)
	check(g.palace.question.target=="Q" and g.palace.first==null,"new family letter scope rejects a stale castle mistake")
	tap(KEY_Q)
	check(g.p.trials.back().first_key=="Q","new castle prompt records its own answer")
	click("回首页")
	legacy_castle()

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	await castle_return()
	for slot in [0,5,6,7]:
		fresh()
		select_class(slot)
		if slot:click("选卡片")
		var previous=g.p.get("course",{}).duplicate(true)
		var mode=g.mode
		g.tick(g.clock.left-179.75)
		check(mode==("library" if slot else "letters") and not button("A") and not button("") and not button("下一页"),"cutoff removes new choices "+str(slot))
		click("返回")
		check(g.mode=="garage" and not button("练习室") and g.p.get("course",{})==previous and is_equal_approx(g.clock.left,179.75),"return survives cutoff with no time or course reset "+str(slot))

	# A queued click can arrive after the clock changes, before a menu redraw.
	for seconds in [179,180,181]:
		fresh()
		select_class(0)
		g.clock.left=float(seconds)
		click("A")
		check((g.mode=="course")== (seconds>180) and g.p.has("course")== (seconds>180),"new letter at "+str(seconds)+" seconds")
		fresh()
		select_class(0)
		click("A")
		tap(KEY_X)
		g.tick(g.clock.left-seconds)
		tap(KEY_A)
		check(g.mode=="garage" and g.p.trials.size()==1 and g.p.trials[0].first_key=="X" and g.p.trials[0].result=="assisted","active answer at "+str(seconds)+" seconds")

	fresh()
	select_class(7)
	click("选卡片")
	g.clock.left=180.
	click("")
	check(g.mode!="han","queued Chinese card cannot start after cutoff")
	fresh()
	g.p.week=6
	click("练习室")
	click("首周  ·  第 7 站")
	g.clock.left=180.
	click("A")
	check(not g.p.has("course") and g.p.week==6,"weekly choice also obeys cutoff")

	fresh()
	select_class(0)
	click("A")
	for i in 15:await physics_frame
	tap(KEY_X)
	click("提示")
	click("回车库")
	g.save()
	g.p=g.db.load_profile(g.p.id)
	g.activate()
	var pending=g.p.course
	select_class(0)
	click("A")
	tap(KEY_A)
	var t=g.p.trials.back()
	check(g.p.trials.size()==1 and t.result=="assisted" and t.first_key=="X" and t.hint==pending.hint and t.latency==pending.attempt.latency and t.first_at==pending.attempt.at,"manual reselect after reload preserves first mistake, hint and timing")
	select_class(0)
	click("A")
	tap(KEY_A)
	check(g.p.trials.size()==2 and g.p.trials.back().result=="independent","a finished letter can start fresh")
	select_class(5)
	tap(KEY_C)
	tap(KEY_X)
	click("选卡片")
	click("")
	check(g.target=="A" and g.first=="X","same spelling card keeps the unfinished position and mistake")
	tap(KEY_A)
	tap(KEY_R)
	check(g.mode=="garage" and g.p.get("word_index")==1 and g.p.trials.size()==5,"reopening a word does not repeat completed letters")
	if not failed:print("PASS school return complete")
	quit(int(failed))
