extends SceneTree
# Exercise handoffs within a single frame as well as after a disk round trip.
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func button(label):
	for node in g.ui.get_children():
		if node is Button and node.text==label:return node
	return null

func click(label):
	var node=button(label)
	if not node:
		check(false,"missing "+label)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=node.get_rect().get_center()
		e.global_position=e.position
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)

func tap(k):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func fresh():
	g.save()
	g.p=g.db.fresh()
	g.p.settings.letters="A"
	g.activate()
	g.open_garage()

func shared_question():
	for road in [true,false]:
		fresh()
		g.p.settings.off=["blocks"]
		tap(KEY_SPACE)
		tap(KEY_X)
		check(g.mode=="course" and g.target=="A" and not g.p.trials,"blocked wall has one pending question")
		click("回车库")
		g.save()
		g.p=g.db.load_profile(g.p.id)
		g.activate()
		if road:click("环岛长途")
		else:
			g.p.settings.off=[]
			tap(KEY_SPACE)
		tap(KEY_A)
		g.open_garage()
		g.save()
		var loaded=g.db.load_profile(g.p.id)
		click("练习室")
		check(loaded.trials.size()==1 and loaded.trials[0].first_key=="X" and loaded.trials[0].result=="assisted","answer keeps first error via "+("road" if road else "wall"))
		check(not loaded.checkpoint and not loaded.has("course") and not button("接着玩"),"finished stop cannot be scored again via "+("road" if road else "wall"))

	fresh()
	g.school.start("symbol","A")
	tap(KEY_X)
	click("回车库")
	tap(KEY_SPACE)
	tap(KEY_A)
	check(g.p.trials.size()==1 and g.p.trials[0].first_key=="X" and not g.p.has("course"),"same manual letter and wall keep one first input")
	fresh()
	g.school.start("word","CAR")
	tap(KEY_C)
	click("回车库")
	tap(KEY_SPACE)
	tap(KEY_A)
	check(g.p.get("course",{}).get("sequence")=="CAR" and g.p.course.pos==1,"an unrelated spelling exercise keeps its place")

func time_boundary():
	fresh()
	g.tick(g.clock.left)
	check(g.mode=="wash" and button("跳过") and not button("出发   ▶"),"expiration retires garage controls in the same frame")
	if button("出发   ▶"):click("出发   ▶")
	tap(KEY_A)
	check(g.mode=="wash" and not g.p.trials and not g.p.checkpoint,"queued input cannot start or score a task at zero time")
	fresh()
	g.guardian.enter()
	g.guardian.unlocked=true
	g.guardian.page(0)
	click("今天提前休息")
	check(g.mode=="wash" and button("跳过") and not button("今天加 5 分钟"),"early rest retires unlocked controls before the next event")
	if button("今天加 5 分钟"):click("今天加 5 分钟")
	g.activate()
	check(g.clock.left==0 and not g.guardian.unlocked,"early rest cannot be undone by a queued click")

	# At 60 Hz, subtracting from 480 and accumulating 1/60 independently
	# can leave a fraction of a nanosecond after opening the parent page.
	fresh()
	g.p.settings.minutes=8
	g.activate()
	var today=g.p.usage[g.clock.date]
	while g.clock.left>0:
		var dt=minf(g.clock.left,1./60)
		today.time+=dt
		g.clock.advance(dt)
	g.review()
	click("家长")
	click("返回首页")
	tap(KEY_LEFT)
	check(g.mode=="review" and g.clock.left==0,"reopening after eight minutes cannot restore a fractional frame")

func audio_fallback():
	fresh()
	g.p.settings.hidden=["symbol"]
	g.voice.voices=[]
	g.voice.clips.erase("找一找 D")
	g.school.start("sound","D")
	check(g.mode=="sound_fallback" and button("回车库") and not button("看字母练习"),"unavailable audio respects disabled letter practice")
	g.school.start("symbol","D")
	check(g.mode=="sound_fallback" and not g.p.has("course"),"stale fallback action cannot open a disabled course")
	g.p.settings.hidden=[]
	g.school.start("sound","D")
	click("看字母练习")
	check(g.mode=="course" and g.target=="D" and not g.p.trials,"enabled visual fallback still works without scoring audio")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	shared_question()
	time_boundary()
	audio_fallback()
	if not failed:print("PASS boundaries complete")
	quit(int(failed))
