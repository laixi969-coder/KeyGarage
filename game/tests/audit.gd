extends SceneTree
var failed=false
var g
var db
func check(value,label):
	print("PASS " if value else "FAIL ",label)
	if not value:failed=true

func press(title):
	for node in g.ui.get_children():
		if node is Button and node.text==title:
			node.pressed.emit()
			return
	check(false,"button "+title)

func put(path,content):
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(content)
	file.close()

func _initialize():run.call_deferred()
func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	db=g.db
	var tests=["erase","restore","recovery","write_failure","rest"]
	for label in tests:
		if not OS.get_cmdline_user_args() or label in OS.get_cmdline_user_args():
			await call(label)
	await process_frame
	check(not failed,"audit complete")
	quit(int(failed))

func erase():
	var b=db.fresh()
	var dir=db.root+b.id+"/"
	db.commit_snapshot(b)
	b.coins=8
	db.commit_snapshot(b)
	db.export_profile(b)
	DirAccess.make_dir_absolute(dir+"extra")
	var removed=db.erase_profile(b.id)
	check(not removed and db.load_profile(b.id).get("coins")==8 and FileAccess.file_exists(dir+"save.bak") and FileAccess.file_exists(dir+"export.json"),"extra directory leaves all snapshots intact")
	if not FileAccess.file_exists(dir+"save.json"):return
	DirAccess.remove_absolute(dir+"extra")
	put(dir+".private","keep")
	check(not db.erase_profile(b.id) and FileAccess.file_exists(dir+"save.json"),"hidden file blocks deletion before changes")
	DirAccess.remove_absolute(dir+".private")
	check(db.erase_profile(b.id) and not db.ids().has(b.id) and db.load_profile(g.p.id).id==g.p.id,"erase only selected driver")
	var c=db.fresh()
	db.commit_snapshot(c)
	DirAccess.rename_absolute(db.root+c.id,db.root+"removing-"+c.id)
	db.retry_removals()
	check(not DirAccess.dir_exists_absolute(db.root+"removing-"+c.id) and db.ids().has(g.p.id),"interrupted deletion finishes on restart")

func restore():
	var b=db.fresh()
	var dir=db.root+b.id+"/"
	db.commit_snapshot(b)
	b.coins=47
	db.commit_snapshot(b)
	var prior=FileAccess.get_file_as_string(dir+"save.bak")
	var active=FileAccess.get_file_as_string(dir+"save.json")
	for change in [{"wardrobe":{"rim":65}},{"home_index":"?"},{"course":{"kind":"word","sequence":"CAR","index":0,"pos":0.5}},{"settings":{"no_class":"yes"}},{"usage":{"day":{"time":10,"seen":[],"learn":0,"ended":"no"}}},{"actions":[1,2,3]}]:
		var copy=b.duplicate(true)
		copy.merge(change,true)
		db.write(dir+"export.json",copy)
		check(not db.restore(b.id) and not db.preview(dir+"export.json") and FileAccess.get_file_as_string(dir+"save.json")==active and FileAccess.get_file_as_string(dir+"save.bak")==prior,"reject invalid "+str(change.keys()[0])+" before write")
	var valid=b.duplicate(true)
	valid.coins=3
	valid.settings.minutes=12
	b.settings.minutes=4
	b.usage[g.clock.date]={"time":240,"learn":0,"seen":[300,180,60]}
	db.commit_snapshot(b)
	db.export_profile(valid)
	var restored=db.restore(b.id)
	check(restored and restored.coins==3 and restored.settings.minutes==4 and restored.usage[g.clock.date].time==240 and restored.usage[g.clock.date].seen.has(60),"restore progress keeps current limit and usage")

func recovery():
	var alt=db.fresh()
	alt.nickname="云朵"
	db.commit_snapshot(alt)
	var broken=db.fresh()
	db.commit_snapshot(broken)
	var path=db.root+broken.id+"/save.json"
	put(path,"{}")
	var pin=db.id().left(8)
	g.guardian.guard.create(pin)
	g.p={}
	g.bad_key=broken.id
	g.recovery()
	press("家长恢复")
	g.ui.find_children("*","LineEdit",false,false)[0].text=pin
	press("进入")
	if not g.ui.get_children().any(func(n):return n is Button and n.text=="云朵"):
		check(false,"healthy driver visible after authenticated recovery")
		return
	press("恢复原档")
	press("取消")
	press("云朵")
	check(g.p.id==alt.id and not g.bad_key and FileAccess.get_file_as_string(path)=="{}","another driver opens without overwriting the broken one")
	g.guardian.exit_page()
	g.open_garage()
	check(g.mode=="garage" and not g.guardian.unlocked,"play and relock after recovery")

func write_failure():
	g.open_garage()
	g.school.choose(8)
	var block=db.root+g.p.id+"/save.tmp"
	DirAccess.make_dir_absolute(block)
	g.school.save_item()
	g.end_day()
	await process_frame
	for i in 5:g._physics_process(1.1)
	check(g.info!="" and g.note!="作品已保存" and g.prompt!="保存好啦" and not db.load_profile(g.p.id).has("work"),"failed save never claims success")
	if not g.ui.get_children().any(func(n):return n is Button and n.text=="重试保存"):return
	g.quit()
	await process_frame
	check(g.info!="" and not g.get_tree().auto_accept_quit,"failed close waits for decision")
	press("暂不退出")
	DirAccess.remove_absolute(block)
	press("重试保存")
	var stored=db.load_profile(g.p.id)
	check(not g.info and stored.get("work")=="彗星 07" and stored.coins==g.p.coins,"retry persists work and rewards exactly once")
	g.review()

func rest():
	g.guardian.enter()
	g.guardian.unlocked=true
	g.guardian.page(0)
	press("今天提前休息")
	await physics_frame
	await physics_frame
	check(g.mode=="wash" and g.clock.left==0 and not g.guardian.unlocked,"end today immediately closes allowance")
	g.pause_game()
	press("回车库")
	check(g.mode=="review" and db.load_profile(g.p.id).usage[g.clock.date].ended,"pause during wash cannot resume")
	g.activate()
	g.open_garage()
	check(g.mode=="review" and g.clock.left==0,"rest survives reload")
	g.guardian.enter()
	g.guardian.unlocked=true
	g.guardian.page(0)
	press("今天加 5 分钟")
	g.guardian.exit_page()
	g.open_garage()
	check(g.mode=="garage" and is_equal_approx(g.clock.left,300.),"explicit extension grants five minutes only")
