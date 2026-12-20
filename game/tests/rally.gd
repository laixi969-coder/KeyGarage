extends SceneTree
const Lesson=preload("res://core/lesson.gd")
var failed=false
var g

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func press(title):
	for button in g.ui.find_children("*","Button",false,false):
		if button.text==title and not button.disabled:
			button.pressed.emit()
			return true
	check(false,"button "+title)
	return false

func tap(code):
	for state in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=code
		e.pressed=state
		g._input(e)

func answer(p,key,result):
	g.lesson.record(p,{"skill":"symbol."+key,"target":key,"at":100,"day":g.clock.date,"result":result,"hint":0 if result=="independent" else 3,"zone":"blocks","first_key":null if result in ["skip","demo"] else key})

func shot(label):
	if DisplayServer.get_name()!="headless":await g.capture(label)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	var p=g.db.fresh()
	var order=""
	for i in 78:
		var question=g.lesson.choose(p,100)
		if question.is_empty():break
		order+=question.target
		answer(p,question.target,"assisted")
		g.lesson.action(p,"launch")
		g.lesson.action(p,"wall")
	check(order.begins_with("ASDSDADAS") and Lesson.total(p)==26,"three interleaved finds per key "+order)
	var cursor=0
	for group in ["ASD","FJK","LGH","QWE","RTY","UI","OP","ZX","CV","BNM"]:
		var block=order.substr(cursor,group.length()*3)
		for k in group:check(block.count(k)==3 and k+k not in block,"spaced finds "+k)
		cursor+=block.length()
	check(Lesson.stage(p)==8 and p.coins==40,"eight stage rewards")
	answer(p,"M","independent")
	check(p.coins==40 and g.lesson.choose(p,100).target!="M","review does not duplicate rewards or repeat the last key")
	p=g.db.fresh()
	g.lesson=Lesson.new()
	answer(p,"A","skip")
	answer(p,"S","demo")
	g.lesson.action(p,"one")
	g.lesson.action(p,"two")
	check(Lesson.total(p)==0 and g.lesson.choose(p,100).target=="D","skip and demo do not unlock a stage or crowd out new keys")
	answer(p,"D","retry")
	check(Lesson.finds(p,"D")==0 and not Lesson.lit(p,"D"),"retry without a match has no credit")
	p.settings.letters="QQYXW"
	check(Lesson.groups(p)==["QY","XW"],"a longer custom set splits into distinct pairs")
	p.settings.letters="QYX"
	p.checkpoint={"target":"S","hint":1}
	check(g.lesson.choose(p,100).target in "QYX","restricted set overrides an old checkpoint")
	g.p=g.db.fresh()
	g.activate()
	g.lesson=Lesson.new()
	# Simulate a legacy profile with only persistent skills and no recent trials.
	for c in "ASDFJ":
		answer(g.p,c,"independent")
		g.p.skills["symbol."+c].erase("finds")
	for i in 2:answer(g.p,"K","independent")
	g.p.trials.clear()
	g.p.awards.clear()
	g.p.coins=0
	g.p.index=30
	g.save()
	g.p=g.db.load_profile(g.p.id)
	g.lesson=Lesson.new()
	var broken=g.p.duplicate(true)
	broken.skills["symbol.K"].finds=-1
	check(g.db.validated(broken).is_empty(),"invalid find count is rejected")
	check(Lesson.finds(g.p,"K")==2,"partial group persists without detailed trials")
	g.open_garage()
	check(Lesson.stage(g.p)==1 and Lesson.total(g.p)==5,"old skills survive without trial history")
	await shot("garage")
	press("字母闯关")
	check(g.mode=="rally","garage opens the stage map")
	await shot("map")
	tap(KEY_SPACE)
	await shot("key")
	check(g.mode=="ask" and g.target=="K","legacy player gets K instead of another A or S")
	g.attempt("A")
	check(g.mode=="ask" and Lesson.total(g.p)==5,"wrong key never advances the route")
	tap(KEY_K)
	check(g.mode=="drive" and Lesson.stage(g.p)==2 and g.p.coins==5,"correct after help advances the stage")
	for i in 160:
		if g.world.impact:break
		await physics_frame
	check(g.world.impact and g.p.awards.has("stage.2"),"cleared stage reaches the collision and saves a badge")
	await shot("cleared")
	tap(KEY_SPACE)
	await shot("next")
	check(g.mode=="ask" and g.target=="L","space moves to the new stage")
	g.save()
	var restored=g.db.load_profile(g.p.id)
	check(restored.awards.has("stage.2") and Lesson.new().choose(restored,100).target=="L","saved progress resumes the pending new key")
	g.open_garage()
	press("字母闯关")
	press("第 3 关    ▶")
	check(g.mode=="ask" and g.target=="L","current stage button resumes exact target")
	g.open_garage()
	press("字母闯关")
	g.rally.revisit(g,0)
	check(g.mode=="course" and g.target=="A","unlocked stage can be revisited")
	g.open_garage()
	g.p.settings.no_class=true
	g.play()
	check(g.mode=="drive" and not g.rally.available(g),"free play retains no-class setting")
	g.open_garage()
	g.p.settings.no_class=false
	g.p.settings.letters="X"
	g.play()
	check(g.mode=="ask" and g.target=="X" and g.rally.current<0,"custom pool never displays default stages")
	g.open_garage()
	g.p=g.db.fresh()
	g.activate()
	g.lesson=Lesson.new()
	for c in "ASDFJKLGHQWERTYUIOPZXCVBN":
		for i in 3:answer(g.p,c,"independent")
	for i in 2:answer(g.p,"M","independent")
	g.lesson=Lesson.new()
	g.open_garage()
	g.play()
	tap(KEY_M)
	for i in 160:
		if g.world.impact:break
		await physics_frame
	check(g.rally.cleared and Lesson.total(g.p)==26 and g.world.impact,"last stage celebration")
	await shot("final")
	press("复习挑战   ▶")
	check(g.mode=="ask" and g.target!="M","final stage opens review without repeating M")
	g.open_garage()
	await process_frame
	if not failed:print("PASS rally complete")
	quit(int(failed))
