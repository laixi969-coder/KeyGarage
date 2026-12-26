extends SceneTree
var g
var failed=false
func _initialize():run.call_deferred()
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)
func frames(n):
	for i in n:await physics_frame
func press(label):
	for button in g.ui.get_children():
		if button is Button and button.text==label:
			for down in [true,false]:
				var e=InputEventMouseButton.new()
				e.button_index=MOUSE_BUTTON_LEFT
				e.position=button.get_rect().get_center()
				e.global_position=e.position
				e.pressed=down
				root.push_input(e,true)
			await process_frame
			return
	check(false,"missing "+label)
func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)
func shot(n):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	await g.capture(n)
	g.set_physics_process(true)
func answer():
	var q=g.palace.question
	if not q:check(false,"interactive key missing");return
	key(q.target.unicode_at(0))
	await frames(86)
func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	await shot("choose")
	var original=g.p.id
	g.p.coins=39
	g.p.bike={"selected":true,"paint":2}
	g.p.settings.minutes=21
	g.save()
	await press("女孩   ·   星光城堡    ▶")
	check(g.mode=="castle" and g.p.theme=="castle" and g.p.id!=original and g.p.settings.minutes==21 and not g.p.has("bike") and not g.p.coins,"girls entrance creates an independent profile with family limits")
	if g.mode!="castle":quit(1);return
	var palace_id=g.p.id
	var d=g.p.palace
	await shot("garden")
	g.pause_game()
	key(KEY_A)
	await frames(9)
	check(not d.built and g.paused,"paused castle ignores input")
	g.resume()
	key(KEY_X)
	check(d.built==0 and g.p.trials.is_empty(),"mistake does not place a piece")
	await press("去餐厅")
	await press("搭城堡")
	var order=""
	for i in 9:
		order+=g.palace.question.get("target","?")
		await answer()
		if i==4:await shot("towers")
		if i==5 and DisplayServer.get_name()=="headless":
			var waiting=g.palace.question.target
			check(g.palace.hint==0,"third pass starts without a hint")
			await frames(384)
			check(g.palace.hint>=2,"waiting reveals the keyboard before any first press")
			await press("回首页")
			var saved=g.db.load_profile(palace_id)
			check(saved.checkpoint.get("target")==waiting and saved.checkpoint.get("hint",0)>=2 and not saved.checkpoint.has("attempt"),"saved help contains no fabricated key")
			g.guardian.family.activate_profile(saved)
			d=g.p.palace
			await press("女孩   ·   星光城堡    ▶")
			check(g.palace.question.target==waiting and g.palace.hint>=2,"returning home cannot erase a revealed keyboard")
	check(order=="ASDSDADAS" and d.built==9 and g.p.awards.has("palace") and g.lesson.total(g.p)==3,"nine steps finish the castle with three interleaved letters "+order)
	check(g.p.trials[0].first_key=="X" and g.p.trials[0].result=="assisted","switching rooms cannot erase a first attempt")
	if DisplayServer.get_name()=="headless":
		var trial=g.p.trials[6]
		check(trial.first_key==trial.target and trial.result=="assisted","a correct key after a revealed hint is still assisted")
	await shot("built")
	await press("试衣间")
	await shot("rose")
	await answer()
	await answer()
	await answer()
	check(d.dress==1 and d.hair==1 and d.crown==1,"gown hair and tiara change on separate turns")
	await shot("dress")
	await answer()
	await answer()
	await answer()
	await shot("blue")
	check(d.dress==2 and d.hair==2 and d.crown==2,"blue gown and flower crown")
	await press("礼服图册")
	await press("玫瑰公主")
	key(KEY_X)
	await frames(2)
	check(d.hair==2 and d.dress==2,"a missed letter keeps the existing outfit")
	await answer()
	check(d.hair==0 and d.dress==0 and d.crown==1,"rose set applies only after answering")
	await press("礼服图册")
	await press("冰雪公主")
	await answer()
	check(d.hair==2 and d.dress==2 and d.crown==0,"snow set applies to the same child")
	await shot("ice")
	await press("礼服图册")
	await press("玫瑰公主")
	await answer()
	check(g.mode=="typing" and g.typing.kind=="memory","automatic note at the wardrobe after nine letters")
	var worn=d.dress
	await shot("invited")
	if g.mode=="typing":await press("回城堡")
	check(g.mode=="castle" and d.dress==worn and g.palace.question and not g.p.get("typed",0),"declining a note preserves the pending action")
	await press("公主彩妆")
	for i in 3:await answer()
	check(d.cheek==1 and d.lips==1 and d.sticker==1,"blush lip colour and painted stars")
	await shot("make")
	await press("去餐厅")
	await press("蛋糕")
	await answer()
	check(d.food==1 and d.meal==1,"serve selected cake")
	check(g.p.trials.back().zone!=g.p.trials[0].zone,"dining and building count as distinct practice settings")
	await shot("meal")
	key(g.palace.question.target.unicode_at(0))
	await frames(21)
	await shot("spoon")
	await frames(66)
	await answer()
	check(d.meal==3 and g.palace.stage.meal==null,"two bites finish the meal")
	await press("去卧室")
	await answer()
	await answer()
	await shot("blanket")
	await answer()
	check(g.palace.sleeping() and not g.palace.question and g.palace.stage.asleep,"lights out stops lessons")
	await shot("dream")
	await press("回首页")
	await press("男孩   ·   小小车库    ▶")
	check(g.p.id==original and g.p.coins==39 and g.p.bike.paint==2 and g.p.trials.is_empty() and g.world.car.biking,"garage profile retains bike coins and learning")
	await press("连打练习")
	key(KEY_X)
	key(KEY_S)
	check(g.typing.buffer=="X" and not g.p.has("typed"),"another letter cannot replace a needed correction")
	await shot("correct")
	key(KEY_BACKSPACE)
	key(KEY_A)
	key(KEY_S)
	key(KEY_ENTER)
	check(g.p.get("typed",0)==1 and g.p.edits==1 and not g.p.get("clean_typing",0),"backspace and return complete one corrected line")
	await frames(100)
	for c in g.typing.line:key(c.unicode_at(0))
	key(KEY_ENTER)
	await frames(100)
	check(" " in g.typing.line and g.p.clean_typing==1,"next level introduces a real space")
	key(g.typing.line[0].unicode_at(0))
	key(g.typing.line[1].unicode_at(0))
	await shot("space")
	for c in g.typing.line.substr(2):key(c.unicode_at(0))
	key(KEY_ENTER)
	check(g.p.typed==3 and g.p.clean_typing==2,"third line submitted with space")
	await press("回车库")
	await press("回首页")
	await press("女孩   ·   星光城堡    ▶")
	check(g.p.id==palace_id and not g.p.has("typed") and g.palace.sleeping() and g.db.ids().size()==2,"two saves only and castle resumes asleep")
	check(d.keys().all(func(k):return g.p.palace.get(k)==d[k]),"each item in the castle survives switching profiles")
	await press("起床  ▶")
	await frames(86)
	check(not g.palace.sleeping() and g.palace.question,"wake up to play again")
	await press("自由玩")
	await press("去餐厅")
	var count=g.p.trials.size()
	await press("收拾餐桌  ▶")
	await frames(86)
	check(g.p.palace.meal==0 and g.p.trials.size()==count,"direct actions without learning do not score")
	g.p.settings.hidden=["typing"]
	g.home()
	key(KEY_SPACE)
	check(g.palace.question and not g.typing.allowed(g) and g.palace.question.target not in "ASD","new visit advances the group with continuous typing disabled")
	g.p.settings.hidden=[]
	await press("去卧室")
	await press("连打练习")
	key(KEY_X)
	await press("回城堡")
	check(g.mode=="castle" and g.p.palace.room=="bed" and not g.p.has("edits"),"return to same room without storing incomplete typing")
	g.p.settings.no_class=true
	g.home()
	key(KEY_SPACE)
	check(g.mode=="castle" and not g.palace.question and not g.typing.allowed(g),"no-class survives reopening")
	var broken=g.p.duplicate(true)
	broken.palace.built=11
	check(not g.db.validated(broken),"out-of-range room state rejected")
	g.clock.left=.025
	await frames(5)
	check(g.mode=="review","castle respects time limit")
	g.save()
	await process_frame
	if not failed:print("PASS palace complete")
	g.quit()
