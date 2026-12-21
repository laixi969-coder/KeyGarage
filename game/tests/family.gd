extends SceneTree
var failed=false
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
	var g=preload("res://main.tscn").instantiate()
	root.add_child(g)
	var db=g.db
	var a=g.p
	var b=db.fresh()
	b.coins=51
	b.settings.minutes=3
	b.wardrobe.rim=2
	check(db.commit_snapshot(b) and db.load_profile(a.id).coins==0 and db.load_profile(b.id).wardrobe.rim==2,"profiles isolated")
	var plan=preload("res://core/plan.gd")
	var m=plan.parse("明天在撞击场复习 B 和 D，不考试",a)
	check(m.get("targets")==["B","D"] and a.plans.is_empty() and plan.approve(a,m) and not plan.current(a),"preview and approve tomorrow")
	a.plans.pop_back()
	check(not a.plans and not plan.parse("复习 $",a),"revoke and reject")
	a.coins=11
	db.commit_snapshot(a)
	db.export_profile(a)
	a.coins=47
	db.commit_snapshot(a)
	check(db.restore(a.id).coins==11,"restore export")
	check(db.erase_profile(b.id) and not db.ids().has(b.id) and db.load_profile(a.id).coins==11,"delete synthetic only")
	g.activate()
	g.open_garage()
	g.guardian.enter()
	g.guardian.unlocked=true
	for i in 6:g.guardian.page(i)
	g.guardian.family.certificate()
	check(FileAccess.file_exists(db.root+a.id+"/certificate.html"),"print card")
	g.guardian.exit_page()
	g.open_garage()
	g.school.open()
	g.school.choose(2)
	g.school.key("F")
	g.school.key("J")
	check(a.awards.has("home") and a.trials.size()==2,"home row")
	g.school.choose(5)
	for k in "CAR":g.school.key(k)
	check("CAR" in a.album,"word")
	g.school.choose(6)
	for k in g.school.sequence:g.school.key(k)
	check(a.awards.has("first_py"),"pinyin")
	g.school.choose(7)
	var n=a.trials.size()
	g.school.entry.text="pin"
	g.school.submit_han()
	check(a.trials.size()==n,"text outside teaching input")
	g.school.entry.text=g.school.HAN[g.school.index]
	g.school.submit_han()
	check(a.awards.has("han"),"committed han")
	g.show_mode("mouse")
	var e=InputEventMouseButton.new()
	e.button_index=1
	e.position=Vector2(240,490)
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
	check(g.mode=="mouse" and not a.awards.has("wheel"),"early release")
	e.pressed=true
	g._input(e)
	e.position=Vector2(920,530)
	e.pressed=false
	g._input(e)
	check(a.awards.has("wheel"),"fitted")
	g.school.choose(8)
	e.position=Vector2(601,381)
	e.pressed=true
	e.double_click=true
	g._input(e)
	g.school.save_item()
	var coins=a.coins
	g.school.save_item()
	check(a.coins==coins and a.work=="彗星 07","double click no duplicate")
	for i in 7:
		g.school.weekly()
		if i==6:g.school.start("week","A")
		for k in g.school.sequence:g.school.key(k)
		check(a.get("week",0)==i+1,"week "+str(i+1))
		g.open_garage()
	g.play()
	g.attempt("Z")
	for frame in 265:await physics_frame
	check(not g.world.impact and g.world.driver.position.z==0 and g.mode=="ask","a wrong key keeps the vehicle at the start")
	g.play()
	g.clock.left=.05
	for i in 420:await physics_frame
	check(g.mode=="review" and g.p.checkpoint.has("target"),"ritual preserves pending task")
	quit(int(failed))
