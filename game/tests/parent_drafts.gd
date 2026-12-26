extends SceneTree

var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed=true

func enter():
	# Login and access control are exercised separately by parent_flow.
	g.guardian.enter()
	g.guardian.unlocked=true
	g.guardian.page(0)

func edits():
	return g.ui.find_children("*","LineEdit",false,false)

func notice(text):
	return g.ui.get_children().any(func(c):return c is Label and text in c.text)

func click(title):
	for node in g.ui.get_children():
		if not node is Button or node.text!=title:continue
		for down in [true,false]:
			var e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
			e.position=node.get_rect().get_center()
			e.global_position=e.position
			e.pressed=down
			root.push_input(e,true)
		await process_frame
		return
	check(false,"missing control "+title)
	quit(1)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	enter()
	var original=g.p.id
	var name=g.p.nickname
	edits()[1].grab_focus()
	edits()[1].select_all()
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=KEY_8
		event.physical_keycode=KEY_8
		event.unicode=KEY_8
		event.pressed=down
		root.push_input(event,true)
		await process_frame
	check(edits()[1].text=="8" and notice("时长尚未保存"),"typing shows the pending change immediately")
	await click("低动态  关")
	var saved=g.db.load_profile(original)
	check(edits()[1].text=="8" and saved.settings.low and saved.settings.get("minutes",15)==15,"toggle saves only low motion and keeps the minutes draft")
	check(notice("低动态已开启") and notice("时长尚未保存"),"feedback distinguishes toggles from pending fields")

	edits()[0].text="小风"
	edits()[2].text="AS2"
	await click("提示等待  6 秒")
	await click("学习报告")
	await click("游戏设置")
	check(edits()[0].text=="小风" and edits()[1].text=="8" and edits()[2].text=="AS2","drafts survive cycling and same-profile tabs")
	await click("应用")
	check(notice("只填写") and edits()[2].text=="AS2","invalid letters remain editable")
	await click("保存时长")
	saved=g.db.load_profile(original)
	check(saved.settings.minutes==8 and saved.nickname==name and not saved.settings.get("letters","") and edits()[2].text=="AS2","explicit time save leaves the other two drafts alone")
	check(notice("时长已保存") and notice("昵称、自选字母尚未保存"),"remaining drafts listed after a partial save")
	edits()[2].text="asd"
	await click("应用")
	check(edits()[2].text=="ASD" and notice("昵称尚未保存"),"letters normalize only on application")
	await click("保存昵称")
	check(notice("昵称已保存") and not notice("尚未保存"),"last save clears draft status")
	edits()[1].text="181"
	await click("保存时长")
	await click("语音  开")
	check(edits()[1].text=="181" and g.db.load_profile(original).settings.minutes==8,"invalid minutes cannot ride along with an immediate setting")
	await click("存档管理")
	await click("新建档案")
	await click("游戏设置")
	check(g.p.id!=original and edits()[1].text=="15" and not notice("尚未保存"),"new child never inherits a draft")
	await click("存档管理")
	await click("小风")
	await click("游戏设置")
	check(g.p.id==original and edits()[1].text=="8","returning to a child reads committed values")
	edits()[0].text="临时"
	await click("返回首页")
	g.p=g.db.load_profile(original)
	g.activate()
	enter()
	check(edits()[0].text=="小风" and edits()[1].text=="8" and edits()[2].text=="ASD","reopen restores only saved fields")
	edits()[2].text=""
	await click("低动态  开")
	check(edits()[2].text=="" and notice("自选字母尚未保存"),"cleared text is a real draft")
	g.guardian.idle=91
	for i in 2:await physics_frame
	enter()
	check(edits()[2].text=="ASD" and not notice("尚未保存"),"auto-lock discards drafts")
	if not failed:print("PASS parent drafts complete")
	quit(int(failed))
