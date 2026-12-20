extends SceneTree
var g
var failed=false
func check(result,what):
	if not result:failed=true
	print("PASS " if result else "FAIL ",what)
func _initialize():run.call_deferred()
func input(code,pressed,echo=false):
	var e=InputEventKey.new()
	e.pressed=pressed
	e.echo=echo
	e.physical_keycode=code
	g._input(e)
func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	g.open_garage()
	var s=g.school
	var original=g.p
	s.choose(9)
	input(KEY_F,true)
	input(KEY_F,true,true)
	input(KEY_D,false)
	check(s.releasing and not g.p.trials,"wait for matching release")
	input(KEY_F,false)
	check(g.target=="J" and g.p.trials.size()==1,"first release one trial")
	input(KEY_J,true)
	g.pause_game()
	g.resume()
	input(KEY_J,false)
	check(g.p.trials.size()==1 and not s.releasing,"focus release does not score")
	input(KEY_J,true)
	input(KEY_J,false)
	check(g.p.awards.has("release"),"release exercise completed")
	s.choose(5)
	for k in "CAR":s.key(k)
	s.choose(6)
	check(s.sequence=="CHE" and g.p.word_index==1,"separate pinyin and English cursors")
	s.key("C")
	g.open_garage()
	s.resume_course()
	check(g.target=="H" and s.pos==1,"resume mid syllable")
	s.key("H")
	s.key("E")
	s.choose(7)
	check(s.HAN[s.index]=="车","independent Han cursor")
	s.entry.text="车"
	s.submit_han()
	s.choose(10)
	for k in "ASDFJ":
		s.key(k)
		for i in 66:await physics_frame
	check(g.mode=="robot" and g.world.car.fraction==1 and g.p.awards.has("assembly"),"five learning steps drive complete 3D transformation")
	g.open_garage()
	s.start("symbol","X")
	s.key("Z")
	s.key("X")
	g.lesson.action(g.p,"open")
	g.lesson.action(g.p,"lamp")
	g.p.settings.letters="X"
	s.choose(11)
	check(s.sequence=="X" and g.p.skills["symbol.X"].level==2,"review weak key after two different actions")
	s.key("X")
	var dates=g.lesson.dates(g.clock.date,8)
	g.p.usage[dates[1]]={"learn":45,"time":60,"seen":[]}
	g.p.usage[dates[7]]={"learn":120,"time":120,"seen":[]}
	var stats=g.lesson.usage(g.p,g.clock.date)
	check(abs(stats.practice-45.-g.p.usage[g.clock.date].learn)<.001,"rolling seven local dates exclude eighth")
	g.p.settings.no_class=true
	g.open_garage()
	g.play()
	check(g.mode=="drive" and not g.world.target.visible,"rest setting skips learning")
	g.p.settings.no_class=false
	g.guardian.enter()
	var panel=g.guardian
	panel.unlocked=true
	panel.page(4)
	var family=panel.family
	var db=g.db
	var path=db.root+original.id+"/export.json"
	check(db.export_profile(original) and db.preview(path).size()>0,"valid full archive parses")
	family.preview_file(path)
	check(db.ids().size()==1 and family.pending,"preview has no write")
	family.accept_import()
	family.accept_import()
	check(g.p.id!=original.id and g.p.coins==original.coins and db.ids().size()==2 and db.load_profile(original.id).trials==g.p.trials,"import once with new id, preserve source")
	var bad=g.p.duplicate(true)
	bad.wardrobe.rim=65
	db.write(db.root+"bad.json",bad)
	check(not db.preview(db.root+"bad.json") and db.ids().size()==2,"reject invalid appearance even with matching digest")
	family.preview_file(path)
	panel.exit_page()
	family.accept_import()
	check(not panel.unlocked and not family.pending and db.ids().size()==2,"lock invalidates pending import")
	if OS.get_cmdline_user_args():
		var old=db.preview(OS.get_cmdline_user_args()[0])
		check(old and old.coins==17 and old.paint==4 and old.checkpoint.target=="J","read real 0.5.2 synthetic archive")
	quit(int(failed))
