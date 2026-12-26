extends SceneTree
# Diagnostic probes, not pass assertions. The QA scene gets a new private profile.
var g

func _initialize():
	var home = OS.get_environment("KEYGARAGE_TEMP")
	if home.is_empty() or not OS.get_user_data_dir().begins_with(home + "/") or OS.get_environment("HOME") != home or DisplayServer.get_name() != "headless":
		quit(2)
		return
	run.call_deferred()

func keyboard(code, pressed):
	var e = InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	root.push_input(e, true)

func tap(code):
	keyboard(code, true)
	keyboard(code, false)

func click(title, skip=0):
	for node in g.ui.get_children():
		if not node is Button or node.text != title: continue
		if skip > 0:
			skip -= 1
			continue
		for down in [true, false]:
			var e = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = node.get_rect().get_center()
			e.global_position = e.position
			e.pressed = down
			root.push_input(e, true)
		await process_frame
		return
	print("ERROR control_missing mode=", g.mode)
	quit(1)

func frames(n):
	for i in n: await physics_frame

func road(target):
	g.p.settings.letters = target
	g.p.level = 4
	await click("环岛长途")

func audio_answer(scene, target):
	var speaking = g.voice.speaking()
	tap(target.unicode_at(0))
	var trial = g.p.trials.back()
	print("AUDIO scene=", scene, " speaking=", speaking, " speech_ended=", trial.speech_end > 0, " latency_ms=", trial.latency)
	g.voice.enabled = false
	g.voice.stop()

func run():
	g = preload("res://main.tscn").instantiate()
	g.qa = true
	root.add_child(g)
	await process_frame

	# Start in the synthetic parent's settings. Authentication is outside this test.
	g.guardian.enter()
	g.guardian.unlocked = true
	g.guardian.page(0)
	var fields = g.ui.find_children("*", "LineEdit", false, false)
	fields[1].text = "8"
	await click("低动态  关")
	var shown = g.ui.find_children("*", "LineEdit", false, false)[1].text
	var saved = g.db.load_profile(g.p.id).settings
	var banner = g.ui.get_children().any(func(n): return n is Label and n.text == "已保存")
	print("PARENT draft_minutes=8 shown_minutes=", shown, " saved_minutes=", saved.get("minutes",15), " low=", saved.get("low",false), " saved_banner=", banner)
	await click("返回首页")
	tap(KEY_LEFT)
	for i in 2:
		await click("练习室")
		await click("")
		await click("A")
		if i == 0:
			tap(KEY_X)
			await click("回车库")
			print("SCHOOL before_reselect target=A first=", g.p.course.attempt.key, " hint=", g.p.course.hint)
	tap(KEY_A)
	var trial = g.p.trials.back()
	print("SCHOOL after_reselect target=", trial.target, " first=", trial.first_key, " hint=", trial.hint, " result=", trial.result)

	for library in [false, true]:
		g.clock.left = 181.5
		g.clock.seen.erase(180)
		g.draw_ui()
		await click("练习室")
		await click("", 5 if library else 0)
		if library: await click("选卡片")
		var old = g.mode
		await frames(105)
		await click("返回")
		print("CUTOFF from=", old, " seconds_left=%.2f" % g.clock.left, " after_back=", g.mode)
		if g.mode == "letters":
			await click("A")
			print("CUTOFF after_pick=", g.mode, " new_course=", g.p.has("course"))
			if g.mode == "course": tap(KEY_A)
		if g.mode != "garage": g.open_garage()

	await click("回首页")
	tap(KEY_RIGHT)
	g.voice.enabled = true
	await frames(40)
	audio_answer("castle", g.palace.question.target)
	await frames(85)
	for i in 5:
		tap(g.palace.question.target.unicode_at(0))
		await frames(85)
	tap(KEY_Z)
	print("CASTLE before_home target=", g.palace.question.target, " first=", g.palace.first, " hint=", g.palace.hint)
	await click("回首页")
	tap(KEY_RIGHT)
	tap(g.palace.question.target.unicode_at(0))
	trial = g.p.trials.back()
	print("CASTLE after_home target=", trial.target, " first=", trial.first_key, " hint=", trial.hint, " result=", trial.result)
	await click("回首页")
	tap(KEY_LEFT)

	for target in ["W", "A"]:
		await road(target)
		keyboard(KEY_W, true)
		await frames(260)
		print("DRIVE target=", g.garage.letters.target, " W_held=", g.keys.down(KEY_W), " stopped=", g.garage.letters.stopped(), " release_fence=", g.keys.waiting)
		if target == "W":
			keyboard(KEY_W, false)
			tap(KEY_W)
		else:
			keyboard(KEY_A, true)
			await frames(30)
			print("DRIVE W_and_A_held stopped=", g.garage.letters.stopped(), " speed_mps=%.2f" % g.world.speed)
			keyboard(KEY_A, false)
			keyboard(KEY_W, false)
		await click("回车库")
	await road("S")
	g.voice.enabled = true
	await frames(275)
	audio_answer("road", g.garage.letters.target)
	await frames(32)
	print("LEARNING probes_complete")
	g.quit()
