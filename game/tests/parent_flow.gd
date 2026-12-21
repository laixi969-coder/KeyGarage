extends SceneTree
var g
var bad=false
func _initialize():run.call_deferred()
func check(v,name):
	print("PASS " if v else "FAIL ",name)
	if not v:bad=true

func press(title):
	for button in g.ui.find_children("*","Button",false,false):
		if button.text==title:
			button.pressed.emit()
			return true
	check(false,"button present "+title)
	return false

func fields(values):
	var entries=g.ui.find_children("*","LineEdit",false,false)
	for i in values.size():entries[i].text=values[i]

func tap(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e)
		await process_frame

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	var parent=g.guardian
	var pin=g.db.id().substr(0,8)
	var updated=g.db.id().substr(0,8)
	press("家长")
	fields([pin,pin])
	press("设置并进入")
	check(parent.unlocked and parent.guard.exists(),"set guardian password from login form")
	var nick=g.p.nickname
	fields(["   ","181","AS2"])
	press("保存昵称")
	check(g.p.nickname==nick and g.ui.get_children().any(func(c):return c is Label and "昵称" in c.text),"blank name reports the problem instead of success")
	press("保存时长")
	check(not g.p.settings.has("minutes") and g.ui.get_children().any(func(c):return c is Label and "180" in c.text),"invalid minutes show the range without modifying the allowance")
	if DisplayServer.get_name()!="headless":await g.capture("parent_limit")
	press("应用")
	var edits=g.ui.find_children("*","LineEdit",false,false)
	check(edits[1].text=="181" and edits[2].text=="AS2" and not g.p.settings.has("letters"),"invalid input retains the editable settings")
	edits[1].text="18"
	edits[1].grab_focus()
	await tap(KEY_TAB)
	var focused=root.gui_get_focus_owner()
	var ready=focused is Button and focused.text=="保存时长"
	if ready:await tap(KEY_ENTER)
	check(ready and g.db.load_profile(g.p.id).settings.get("minutes")==18,"Tab and Enter can save the corrected parent setting")
	press("存档管理")
	press("修改口令 / 恢复码")
	fields([pin])
	press("生成新恢复码")
	var token=""
	for label in g.ui.find_children("*","Label",false,false):
		if label.text.length()==24 and label.text.is_valid_hex_number():token=label.text
	check(not token.is_empty(),"recovery key shown only on issue")
	press("我已记下")
	press("返回首页")
	press("家长")
	press("用恢复码重设")
	fields([token,updated,updated])
	press("确认修改")
	check(parent.unlocked and parent.guard.verify(updated),"reset from original form")
	press("区域与奖励")
	press("课程设置")
	press("英语单词  ·  开")
	press("手指示范")
	check(not g.school.available("word") and g.p.settings.guide==3,"child course visibility and hint setting")
	press("返回区域与奖励")
	press("存档管理")
	press("备份并导出")
	var old_id=g.p.id
	press("导入其他档案副本")
	await process_frame
	var dialogs=g.ui.find_children("*","FileDialog",false,false)
	check(dialogs.size()==1 and dialogs[0].visible,"local chooser opens")
	if dialogs:dialogs[0].file_selected.emit(ProjectSettings.globalize_path(g.db.root+old_id+"/export.json"))
	await process_frame
	press("导入为新车手")
	check(g.p.id!=old_id and g.db.ids().size()==2,"guardian previews then imports a copy")
	press("学习报告")
	press("7 天")
	check(parent.days==7,"report range selected")
	parent.idle=91.
	await physics_frame
	await physics_frame
	check(not parent.unlocked and g.mode=="home","automatic relock")
	quit(int(bad))
