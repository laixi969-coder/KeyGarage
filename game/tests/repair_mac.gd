extends SceneTree
var g
var failed=false

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func press(title):
	for node in g.ui.get_children():
		if node is Button and node.text==title:
			node.pressed.emit()
			return
	check(false,"button "+title)

func pin_entry(pin):
	for node in g.ui.get_children():
		if node is LineEdit:
			node.text=pin
			return

func _initialize():run.call_deferred()

func run():
	var tmp=OS.get_environment("KEYGARAGE_TEMP")
	if tmp.is_empty() or not OS.get_user_data_dir().begins_with(tmp+"/") or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var db=preload("res://core/store.gd").new()
	if db.ids().size()>0:
		quit(1)
		return
	var bad=db.fresh()
	var good=db.fresh()
	good.nickname="蓝鲸"
	good.settings.voice=false
	db.commit_snapshot(bad)
	db.commit_snapshot(good)
	var file=FileAccess.open(db.root+bad.id+"/save.json",FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	file=FileAccess.open("user://active",FileAccess.WRITE)
	file.store_string(bad.id)
	file.close()
	g=preload("res://main.tscn").instantiate()
	root.add_child(g)
	check(g.mode=="error" and not g.qa and g.bad_key==bad.id,"damaged active driver reaches recovery")
	var pin=db.id().left(9)
	check(g.guardian.guard.create(pin),"test-only parent created")
	# Parent space locks on focus loss. Wait for actual window activation, not a fixed delay.
	DisplayServer.window_move_to_foreground()
	var stable=0
	for frame in 360:
		await process_frame
		stable=stable+1 if DisplayServer.window_is_focused() else 0
		if stable>=45:break
	if stable<45:
		check(false,"test window did not gain focus")
		quit(1)
		return
	press("家长恢复")
	pin_entry(pin)
	press("进入")
	await g.capture("recovery")
	if not g.guardian.unlocked:
		check(false,"parent form closed during recovery")
		quit(1)
		return
	press("恢复原档")
	pin_entry(pin)
	press("确认恢复")
	press("取消")
	press("蓝鲸")
	check(g.p.get("id")==good.id and FileAccess.get_file_as_string(db.root+bad.id+"/save.json")=="{}","authenticated choice keeps bad original")
	press("游戏设置")
	press("语音  关")
	press("试听")
	await create_timer(.15).timeout
	check(g.voice.speaking() and not DisplayServer.tts_is_speaking(),"settings preview plays the local driver")
	await g.capture("driver")
	press("语音  开")
	check(not g.voice.speaking() and not g.voice.enabled,"parent mute interrupts the preview")
	press("今天提前休息")
	await create_timer(.32).timeout
	check(g.mode=="wash","entered wash after parent ended play")
	if not g.paused:press("Ⅱ")
	check(g.paused,"pause is active during wash")
	press("回车库")
	check(g.mode=="review" and g.clock.left==0.,"early rest blocks pause shortcut")
	press("家长")
	pin_entry(pin)
	press("进入")
	press("今天加 5 分钟")
	press("返回首页")
	g.open_garage()
	g.school.open()
	g.school.choose(4)
	press("听音挑战")
	await g.capture("silent")
	check(g.mode=="sound_fallback" and not g.p.trials,"silent mode offers visual learning")
	press("看字母练习")
	g.school.key(g.target)
	g.voice.enabled=true
	if g.voice.can_listen("A"):
		g.school.start("sound","A")
		var count=g.p.trials.size()
		g.school.key("A")
		check(g.p.trials.size()==count,"early guess ignored until utterance ends")
		await create_timer(.2).timeout
		g.repeat_instruction()
		var elapsed=0.
		while elapsed<7. and g.mode=="course" and not g.school.heard():
			await create_timer(.1).timeout
			elapsed+=.1
		check(g.school.heard() and g.mode=="course","replay completes on Mandarin voice")
		if g.school.heard():
			g.school.key("A")
			check(g.p.trials.back().skill=="sound.A" and g.p.trials.back().result=="independent","audible question can count")
		g.school.start("sound","B")
		await create_timer(.2).timeout
		g.voice.stop()
		await create_timer(.6).timeout
		check(g.mode=="sound_fallback","interrupted audio has no score")
	else:print("UNAVAILABLE Mandarin voice")
	g.voice.enabled=false
	g.open_garage()
	var block=db.root+good.id+"/save.tmp"
	DirAccess.make_dir_absolute(block)
	g.school.save_item()
	await g.capture("retry")
	g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await process_frame
	press("暂不退出")
	DirAccess.remove_absolute(block)
	press("重试保存")
	check(db.load_profile(good.id).get("work")=="彗星 07" and not g.info,"retry after blocked close")
	print("MAC CHECK COMPLETE")
	quit(int(failed))
