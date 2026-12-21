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
	var tests=["erase","restore","legacy_actions","recovery","write_failure","rest","retention","large_save","plan_skip","repeats","sound","retry_async","day_change","snapshots","restore_edges","linked_files","extension","resume_edges"]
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

func legacy_actions():
	# Earlier versions could append an integer key after JSON decoded the same key as a float.
	var profile=db.fresh()
	profile.coins=23
	profile.actions=[float(KEY_S),float(KEY_A),KEY_S,KEY_A]
	profile.checkpoint={"target":"F","hint":2,"skill":"symbol.F"}
	var dir=db.root+profile.id+"/"
	DirAccess.make_dir_recursive_absolute(dir)
	var body=JSON.stringify(profile)
	var raw=JSON.stringify({"version":profile.version,"body":body,"digest":body.sha256_text()})
	put(dir+"save.json",raw)
	var loaded=db.load_profile(profile.id)
	check(loaded.get("coins")==23 and loaded.get("checkpoint",{}).get("target")=="F" and loaded.get("actions")==[KEY_S,KEY_A],"legacy repeated valid actions load without losing the current driver")
	check(FileAccess.get_file_as_string(dir+"save.json")==raw,"read leaves the legacy file untouched")
	if not loaded:return
	check(db.commit_snapshot(loaded) and db.load_profile(profile.id).actions==[KEY_S,KEY_A] and FileAccess.get_file_as_string(dir+"save.bak")==raw,"second load keeps two unique actions and the original backup")
	loaded.actions.append(65.5)
	check(not db.write(dir+"export.json",loaded) and not db.preview(dir+"export.json"),"fractional actions remain invalid with valid keys")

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

func retention():
	var b=db.fresh()
	var now=int(Time.get_unix_time_from_system())
	var old={"at":now-31*86400,"target":"D","skill":"symbol.D","day":"2025-01-01","first_key":"D","hint":0,"result":"independent"}
	var recent=old.duplicate()
	recent.at=now
	b.trials=[old,recent]
	b.checkpoint={"target":"D","hint":2,"attempt":{"key":"X","shown":old.at,"at":old.at,"latency":200}}
	var dir=db.root+b.id+"/"
	DirAccess.make_dir_recursive_absolute(dir)
	var body=JSON.stringify(b)
	var raw=JSON.stringify({"version":1,"body":body,"digest":body.sha256_text()})
	var copies=["save.json","save.bak","export.json","save.tmp","write.tmp","archive.tmp","prior.tmp"]
	for name in copies:put(dir+name,raw)
	put(dir+"family-copy.json",raw)
	db.expire_details()
	var clean=true
	for name in copies:
		var value=db.read(dir+name,b.id)
		if not value or value.trials.size()!=1 or value.trials[0].at!=now or value.checkpoint.has("attempt") or value.checkpoint.target!="D":clean=false
	check(clean and FileAccess.get_file_as_string(dir+"family-copy.json")==raw,"expire details on inactive managed copies only")
	db.commit_snapshot(b)
	db.export_profile(b)
	check(db.load_profile(b.id).trials.size()==1 and db.preview(dir+"export.json").trials.size()==1,"expired records cannot reappear via save or export")

func large_save():
	g.p=db.fresh()
	g.activate()
	g.open_garage()
	var now=int(Time.get_unix_time_from_system())
	for i in 3000:
		g.p.trials.append({"at":now-i*500,"id":db.id(),"target":"D","skill":"symbol.D","day":g.clock.date,"first_key":"D","hint":0,"result":"independent","latency":312,"session":"synthetic","zone":"garage","shown":now-i*500,"first_at":now-i*500,"speech_end":0})
	g.garage.select("track")
	var started=Time.get_ticks_usec()
	g.tick(2.01)
	print("DRIVE scheduling milliseconds ",(Time.get_ticks_usec()-started)/1000.)
	g.p.coins=83
	g.guardian.enter()
	var old=g.p.id
	var loaded=db.load_profile(old)
	check(loaded.get("coins")==83 and loaded.trials.size()==3000,"switch waits for newest snapshot and all trials")
	g.guardian.unlocked=true
	g.guardian.page(4)
	g.guardian.family.select(db.fresh())
	g.guardian.exit_page()
	g.open_garage()
	g.p.coins=4
	g.tick(2.01)
	for frame in 1800:
		await process_frame
		if FileAccess.file_exists(db.root+g.p.id+"/save.bak") and db.load_profile(g.p.id).get("coins")==4:break
	check(db.load_profile(g.p.id).coins==4 and not g.info,"background write reaches disk before any synchronous save")
	g.p.coins=7
	g.save()
	check(db.load_profile(g.p.id).coins==7 and db.load_profile(old).coins==83,"new driver cannot overwrite previous driver")

func plan_skip():
	g.p=db.fresh()
	g.activate()
	var plans=g.school.Plan
	plans.approve(g.p,plans.parse("今天在车库复习 B 和 D",g.p))
	g.open_garage()
	press("小任务")
	press("跳过")
	var plan=g.p.plans[0]
	check(plan.progress==0 and not plans.current(g.p) and "已练 0 / 2" in g.guardian.family.describe(plan),"skip stays unpracticed and deferred")
	if plan.progress!=0:return
	plan.skipped_on="2001-01-01"
	g.school.do_plan()
	g.school.key("X")
	g.school.record("skip")
	var report=g.lesson.summary(g.p.trials)
	check(report.skip==2 and report.errors==0 and report.valid==0 and plan.progress==0 and plan.skips==2,"wrong then skip is not a scored attempt")
	g.p=db.load_profile(g.p.id)
	plan=g.p.plans[0]
	check(not plans.current(g.p) and plan.skips==2,"skip survives restart")
	plan.skipped_on="2001-01-01"
	g.school.do_plan()
	g.school.key("B")
	check(plan.progress==1 and plans.current(g.p).targets[1]=="D","only a completed key advances plan")

func repeats():
	g.p=db.fresh()
	g.lesson=g.lesson.get_script().new()
	g.activate()
	var targets=[]
	for i in 4:
		g.open_garage()
		g.play()
		if g.mode=="ask":
			targets.append(g.target)
			g.attempt(g.target)
	check(targets.size()>=2 and targets[0]!=targets[1] and targets.count("A")<=2,"correct answers rotate default target "+str(targets))
	g.p=db.fresh()
	g.p.settings.letters="X"
	g.lesson=g.lesson.get_script().new()
	g.activate()
	g.open_garage()
	g.lesson.record(g.p,{"skill":"symbol.X","target":"X","day":g.clock.date,"at":int(Time.get_unix_time_from_system()),"first_key":null,"hint":3,"zone":"blocks","result":"skip"})
	g.play()
	check(g.mode=="drive" and not g.p.checkpoint,"one waiting key gives uninterrupted drive")
	g.open_garage()
	g.free_key(KEY_A)
	g.free_key(KEY_D)
	g.play()
	check(g.mode=="ask" and g.target=="X","different actions allow a waiting key again")
	g.attempt("X")
	g.open_garage()
	g.free_key(KEY_A)
	g.free_key(KEY_D)
	g.play()
	check(g.mode=="ask" and g.target=="X","after break the next request can ask a second time")
	g.attempt("X")
	g.open_garage()
	g.free_key(KEY_A)
	g.free_key(KEY_D)
	g.play()
	check(g.mode=="drive","two consecutive answers take a free-drive break")
	g.open_garage()
	g.school.start("symbol","X")
	check(g.mode=="course" and g.target=="X","child can request the same letter")
	g.open_garage()
	g.p.settings.off=["blocks"]
	g.clock.left=100
	g.play()
	check(g.mode=="regions","short session with closed blocks offers another region")

func sound():
	g.p=db.fresh()
	g.activate()
	g.open_garage()
	g.school.open()
	g.school.choose(4)
	press("听音挑战")
	var letter=g.target
	g.school.key(letter)
	check(g.mode=="sound_fallback" and not g.p.trials,"muted challenge cannot score an unheard letter")
	if g.mode!="sound_fallback":return
	press("看字母练习")
	g.school.key(g.target)
	check(g.p.trials.size()==1 and g.p.trials.back().skill.begins_with("symbol."),"visual alternative scores symbol only")
	g.voice.enabled=true
	g.voice.voices=[]
	g.voice.clips.erase("找一找 B")
	g.school.start("sound","B")
	check(g.mode=="sound_fallback" and g.p.trials.size()==1,"missing voice offers visual choice")
	g.voice.enabled=false
	g.open_garage()

func retry_async():
	g.p=db.fresh()
	g.activate()
	g.open_garage()
	g.save()
	g.garage.select("track")
	var block=db.root+g.p.id+"/save.tmp"
	DirAccess.make_dir_absolute(block)
	g.p.coins=19
	g.tick(2.1)
	for frame in 600:
		await process_frame
		if g.info:break
	check(g.info!="" and db.load_profile(g.p.id).coins==0,"failed autosave keeps old disk snapshot")
	await process_frame
	var held=g.clock.left
	for i in 4:await physics_frame
	check(g.clock.left==held,"write error freezes daily usage")
	DirAccess.remove_absolute(block)
	press("重试保存")
	check(not g.info and db.load_profile(g.p.id).coins==19,"retry saves newest in-memory state")
	g.p.coins=25
	g.tick(2.1)
	g.p.coins=26
	g.schedule_save()
	for frame in 900:
		await process_frame
		if not g.saving:break
	check(not g.info and db.load_profile(g.p.id).coins==26,"overlapping requests coalesce to newest state")
	g.open_garage()

func day_change():
	# End yesterday with the same letter that starts today's one-letter pool.
	g.p.settings.letters="A"
	g.play()
	g.attempt("A")
	var current=g.p.usage[g.clock.date]
	g.clock.end_early(g.p)
	g.p.usage["2001-01-01"]=current
	g.p.usage.erase(g.clock.date)
	g.clock.date="2001-01-01"
	g.open_garage()
	check(g.mode=="garage" and g.clock.left==900 and current.ended,"new calendar day clears rest without changing history")
	g.p.settings.letters="A"
	g.play()
	g.attempt(g.target)
	g.p.skills["symbol.A"].wait_day="2001-01-01"
	g.open_garage()
	g.play()
	check(g.mode=="ask" and g.target=="A","next day releases deferred key even before 24 hours")
	g.open_garage()
	g.p.settings.off=["blocks"]
	g.play()
	g.school.key("X")
	g.open_garage()
	g.garage.select("track",true)
	check(g.garage.letters.stopped() and g.garage.letters.target=="A" and g.world.speed==0,"exiting the replacement course cannot release a parked car")
	g.open_garage()
	g.play()
	g.school.key("A")
	check(g.p.checkpoint.is_empty() and g.p.trials.back().first_key=="X","garage replacement clears the stop and retains the original error")

func snapshots():
	var b=db.fresh()
	b.coins=26
	db.commit_snapshot(b)
	var dir=db.root+b.id+"/"
	DirAccess.rename_absolute(dir+"save.json",dir+"save.tmp")
	var recovered=db.load_profile(b.id)
	var broken=recovered.duplicate(true)
	broken.coins=-1
	check(not db.commit_snapshot(broken) and db.load_profile(b.id).get("coins")==26,"a failed write preserves the only recoverable temporary snapshot")
	b.coins=28
	check(db.commit_snapshot(b) and db.load_profile(b.id).get("coins")==28,"a retry promotes a verified snapshot")
	var future='{"version":999}'
	put(dir+"save.bak",future)
	b.coins=30
	check(not db.commit_snapshot(b) and FileAccess.get_file_as_string(dir+"save.bak")==future and db.load_profile(b.id).coins==28,"a future backup cannot be replaced by an older writer")

func restore_edges():
	var b=db.fresh()
	var dir=db.root+b.id+"/"
	b.coins=20
	db.commit_snapshot(b)
	var other=b.duplicate(true)
	other.theme="castle"
	db.export_profile(other)
	check(not db.restore(b.id) and db.load_profile(b.id).theme=="comet","same ID cannot restore a different world over this child")
	db.commit_snapshot(b)
	db.export_profile(b)
	b.coins=80
	db.commit_snapshot(b)
	var restored=db.restore(b.id)
	db.commit_snapshot(restored)
	check(restored.coins==20 and db.preview(dir+"save.bak").coins==80,"saving unchanged restored progress preserves the pre-restore backup")
	b.course={}
	db.export_profile(b)
	check(not db.preview(dir+"export.json").has("course"),"empty optional course never offers a broken resume button")
	b.course={"kind":"word","sequence":"CAR","index":1,"pos":1}
	check(not db.write(dir+"export.json",b) and not db.preview(dir+"export.json"),"reject a spelling paired with a different English word")
	b.course={"kind":"pinyin","sequence":"MA","index":0,"pos":1}
	check(not db.write(dir+"export.json",b) and not db.preview(dir+"export.json"),"reject a spelling paired with the wrong character")
	b.erase("course")
	b.checkpoint={"target":"S","skill":"symbol.A","hint":0}
	check(not db.write(dir+"export.json",b) and not db.preview(dir+"export.json"),"reject a stop that credits another key")

func linked_files():
	var b=db.fresh()
	var dir=db.root+b.id+"/"
	db.commit_snapshot(b)
	var marker=db.root+"marker.txt"
	put(marker,"untouched")
	var folder=DirAccess.open(dir)
	for name in ["save.tmp","write.tmp","prior.tmp","archive.tmp"]:
		var linked=folder.create_link(ProjectSettings.globalize_path(marker),name)==OK
		b.coins+=1
		var ok=db.export_profile(b) if name=="archive.tmp" else db.commit_snapshot(b)
		check(linked and not ok and FileAccess.get_file_as_string(marker)=="untouched","decline redirected "+name+" and preserve its destination")
		if folder.is_link(name):folder.remove(name)
		put(marker,"untouched")
	var alias=db.id()
	var linked=DirAccess.open(db.root).create_link(ProjectSettings.globalize_path(dir),alias)==OK
	var copy=db.fresh()
	copy.id=alias
	check(linked and not db.commit_snapshot(copy) and db.load_profile(b.id).get("id")==b.id,"a redirected profile directory cannot replace a sibling")
	if linked:DirAccess.open(db.root).remove(alias)

func extension():
	var b=db.fresh()
	var timer=preload("res://core/clock.gd").new()
	timer.start(b)
	var today=b.usage[timer.date]
	today.time=900.
	today.seen=[300,180,60,0]
	timer.grant_five(b)
	var first=timer.advance(120.)
	today.time+=120.
	timer.start(b)
	var rest=timer.advance(120.)
	check(first.has(180) and rest==[60] and timer.advance(60.)==[0],"new allowance rearms each upcoming reminder once across reload")
	check(timer.advance(1.).is_empty(),"the end alert is single-use")

func resume_edges():
	g.p=db.fresh()
	g.activate()
	g.open_garage()
	g.p.settings.guide=1
	g.play()
	check(g.hint==1,"the selected parent guide overrides an automatic first hint")
	g.open_garage()
	g.p.settings.guide=0
	g.p.checkpoint={}
	g.school.start("symbol","A")
	g.school.key("X")
	g.open_garage()
	g.save()
	g.p=db.load_profile(g.p.id)
	g.school.resume_course()
	g.school.key("A")
	var t=g.p.trials.back()
	check(t.result=="assisted" and t.first_key=="X" and t.hint>0,"resuming a missed key preserves first input and assistance")
	g.p.plans=[g.school.Plan.parse("今天在车库练习D",g.p)]
	g.school.do_plan()
	g.open_garage()
	g.p.plans.clear()
	g.school.open()
	check(not g.ui.get_children().any(func(n):return n is Button and n.text=="接着玩"),"a revoked lesson leaves no dead resume action")
	g.school.choose(5)
	g.open_garage()
	g.school.open()
	g.clock.left=179.
	g.school.resume_course()
	check(g.mode=="school","resume uses the same quiet period as starting a lesson")
