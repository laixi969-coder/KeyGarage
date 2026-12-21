extends SceneTree
const Notes=preload("res://core/notes.gd")
var g
var failed=false
func _initialize():run.call_deferred()
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)
func frames(n):
	for i in n:await physics_frame
func shot(label):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	await g.capture(label)
	g.set_physics_process(true)
func key(k,down,echo=false):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	e.echo=echo
	root.push_input(e,true)
func tap(k):
	key(k,true)
	key(k,false)
func type_line(s):
	for c in s:tap(c.unicode_at(0))
func button(label):
	for node in g.ui.get_children():
		if node is Button and node.text==label:return node
	return null
func caption(label):
	for node in g.ui.get_children():
		if node is Label and label in node.text:return true
	return false
func press(label):
	var b=button(label)
	if not b:check(false,"missing "+label);return
	click(b.get_rect().get_center())
func click(point):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=point
		e.global_position=point
		e.pressed=down
		root.push_input(e,true)
func pick(han):
	var idx=g.typing.choices.find(han)
	if idx<0:check(false,"missing character "+han);return
	tap(KEY_1+idx)
func dictionary():
	var valid=true
	for name in Notes.CARDS:
		for row in [Notes.CARDS[name],Notes.PHRASES[name]]:
			var han=row[0]
			var words=row[1].split(" ")
			if han.length()!=words.size() or not ("拼一拼，"+han) in g.voice.clips:
				check(false,"word and speech "+name)
				return
			for i in han.length():
				var word=Notes.spelling(words[i])
				var alternatives=Notes.CHOICES.get(han[i],"")
				if not g.db.alphabet(word,6) or not alternatives or han[i] in alternatives:
					valid=false
					print("Invalid ",name," ",han[i]," ",word)
		var en=Notes.CARDS[name][2]
		if not " " in en or not g.db.alphabet(en.replace(" ",""),14):valid=false
	check(valid,"all 36 English lines and 72 spoken Chinese targets have playable keys and candidates")
func calendar():
	var p=g.db.fresh()
	p.notebook={"cards":{}}
	Notes.record(p,"pinyin.cake","2028-02-28",false,false)
	Notes.record(p,"pinyin.cake","2028-02-28",false,true)
	check(not Notes.due(p,"2028-02-28") and Notes.due(p,"2028-02-29")==["pinyin.cake"],"local midnight and leap day yield a single review")
	Notes.record(p,"pinyin.cake","2028-02-29",true,false)
	check(Notes.due(p,"2028-03-01")==["pinyin.cake"],"assisted review due the following day")
	Notes.record(p,"pinyin.cake","2028-03-01",true,true)
	check(not Notes.due(p,"2028-03-03") and Notes.due(p,"2028-03-04")==["pinyin.cake"],"an independent review advances three calendar days")
	Notes.record(p,"pinyin.cake","2028-03-04",true,true)
	check(not Notes.due(p,"2028-03-10") and Notes.due(p,"2028-03-11")==["pinyin.cake"],"next independent review advances seven calendar days")
	p.settings.hidden=["pinyin"]
	check(not Notes.due(p,"2028-03-12"),"disabled topics are excluded from review")
	p.settings.hidden=[]
	p.settings.letters="AS"
	Notes.record(p,"memory.AS","2028-03-11",false,true)
	check(Notes.due(p,"2028-03-12")==["memory.AS"],"family key selection limits the deck")
	var batch=g.db.fresh()
	batch.notebook={"cards":{}}
	for c in "ASDF":Notes.record(batch,"memory."+c,"2025-12-30",false,true)
	for c in "ASD":Notes.record(batch,"memory."+c,"2025-12-31",true,true)
	check(not Notes.offer_review(batch,"2025-12-31") and Notes.due(batch,"2025-12-31")==["memory.F"] and Notes.offer_review(batch,"2026-01-01"),"three automatic reviews per local day leave optional cards available")
	var legacy=g.db.fresh()
	legacy.trials=[{"skill":"symbol.K","day":"2025-12-31","first_key":"K","target":"K","result":"independent"},{"skill":"symbol.L","day":"2025-12-31","first_key":null,"target":"L","result":"skip"}]
	check(Notes.due(legacy,"2026-01-01")==["memory.K"] and not legacy.has("notebook"),"old records seed next-day recall without counting skips or mutating the profile")
	for bad in [{"cards":[]},{"cards":{"memory.X1":{"due":3,"step":1}}},{"cards":{"pinyin.unknown":{"due":3,"step":0}}},{"cards":{"sentence.go":{"due":3,"step":5}}},{"cards":{},"review":3},{"cards":{},"memory":-1},{"cards":{},"input":"private"}]:
		var broken=g.db.fresh()
		broken.notebook=bad
		check(not g.db.validated(broken),"malformed note data rejected")
func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	dictionary()
	calendar()
	g.p.level=4
	g.p.coins=33
	g.p.bike={"selected":true,"paint":4}
	g.p.settings.minutes=30
	g.activate()
	var id=g.p.id
	var today=Notes.day(g.clock.date)
	g.open_garage()
	press("环岛长途")
	key(KEY_W,true)
	await frames(107)
	await shot("radio")
	tap(KEY_ENTER)
	if g.mode!="typing":
		check(false,"return opens the radio")
		g.quit()
		return
	key(KEY_W,false)
	check(g.typing.kind=="memory" and g.world.car.biking,"motorcycle opens a job while holding throttle")
	await shot("peek")
	tap(KEY_SPACE)
	await frames(12)
	await shot("hide")
	var before=g.world.coast.distance
	key(KEY_A,true)
	key(KEY_A,true,true)
	await frames(24)
	check(g.typing.buffer=="A","radio ignores repeated physical key")
	check(g.world.coast.distance==before and g.world.speed==0,"stopped radio isolates held throttle")
	check(absf(g.world.coast.lane)<.01,"radio input cannot steer")
	key(KEY_A,false)
	g.pause_game()
	var paused=g.world.coast.distance
	tap(KEY_D)
	await frames(19)
	check(g.typing.buffer=="A" and g.world.coast.distance==paused,"paused practice freezes input and travel")
	g.resume()
	tap(KEY_S)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(g.p.get("typed",0)==1 and g.p.notebook.independent==1 and not Notes.due(g.p,g.clock.date),"memory delivery scores once and schedules tomorrow")
	await frames(98)
	check(g.mode=="free" and g.world.coast.distance>before and g.p.trials.is_empty() and g.garage.drive.nitro>1,"same trip resumes with no fabricated single-key attempts")
	tap(KEY_ENTER)
	press("短句")
	check(g.typing.line=="I SEE A LIGHT","radio message matches the current coast sector")
	type_line("I ")
	await shot("short")
	tap(KEY_X)
	tap(KEY_ENTER)
	check(g.p.typed==1,"unfinished line cannot be sent")
	tap(KEY_BACKSPACE)
	type_line("SEE A LIGHT")
	tap(KEY_ENTER)
	await frames(96)
	check(g.mode=="free" and g.p.typed==2 and g.p.edits==1 and g.p.notebook.sentence==1,"correction and spaces produce a sentence")
	press("只开车")
	tap(KEY_ENTER)
	check(g.mode=="free" and not caption("打字电台"),"drive only suppresses invitations")
	g.open_garage()
	press("开汽车")
	g.garage.select("city")
	await frames(35)
	click(Vector2(136,417))
	press("拼音")
	type_line("CHENG")
	pick("城")
	type_line("SHI")
	pick("市")
	await frames(98)
	check(g.mode=="free" and g.p.notebook.pinyin==1 and g.world.zone=="city" and not g.world.car.biking,"car stops for a city reply and returns to the same city")
	g.open_garage()
	g.home()
	tap(KEY_RIGHT)
	press("去餐厅")
	press("蛋糕")
	await shot("order")
	tap(KEY_ENTER)
	press("拼音")
	press("拼短句")
	check(g.typing.content()[0]=="我吃蛋糕","dinner uses the selected food for a Chinese sentence")
	type_line("WO")
	pick("我")
	type_line("CHI")
	pick("吃")
	type_line("DAN")
	await shot("candidates")
	var alt=g.typing.choices.replace("蛋","")[0]
	pick(alt)
	check(g.p.palace.meal==0 and not g.p.has("typed") and g.typing.wrong_choice,"wrong homophone serves nothing")
	pick("蛋")
	type_line("GAO")
	pick("糕")
	await frames(96)
	check(g.mode=="castle" and g.p.palace.meal==1 and g.p.palace.food==1 and g.p.typed==1 and not g.p.get("clean_typing",0),"selecting the characters serves the cake without a false clean credit")
	await shot("served")
	await frames(83)
	press("去卧室")
	tap(KEY_ENTER)
	press("短句")
	type_line("TIME FOR BED")
	tap(KEY_ENTER)
	await frames(178)
	check(g.p.palace.sleep==1 and g.p.notebook.sentence==1,"a bedtime sentence changes into sleepwear")
	tap(KEY_ENTER)
	press("无提示")
	await frames(160)
	check(not g.typing.preview and not g.typing.show_hint,"memory hides automatically without letter hints")
	press("看提示")
	await shot("help")
	type_line(g.typing.line)
	tap(KEY_ENTER)
	await frames(178)
	check(g.p.palace.sleep==2 and not g.p.notebook.get("independent",0),"hinted memory covers the doll without independent credit")
	tap(KEY_ENTER)
	press("拼音")
	type_line("WAN")
	pick("晚")
	type_line("AN")
	pick("安")
	await frames(177)
	tap(KEY_ENTER)
	check(g.palace.sleeping() and g.mode=="castle" and not caption("魔法纸条"),"good night switches off lights and further jobs")
	press("起床  ▶")
	await frames(86)
	press("自由玩")
	tap(KEY_ENTER)
	check(g.mode=="castle" and not caption("魔法纸条"),"quiet castle ignores invitation key")
	var sister=g.p.id
	g.home()
	tap(KEY_LEFT)
	check(g.p.id==id and g.p.typed==3 and g.p.coins==33 and g.p.notebook.pinyin==1,"driver and castle counters stay independent after reload")
	var saved=g.p.notebook
	saved.cards["memory.AS"].due=today
	g.save()
	g.p=g.db.load_profile(id)
	g.activate()
	press("环岛长途")
	await shot("due")
	tap(KEY_ENTER)
	check(g.typing.review and g.typing.line=="AS","review takes priority on the next trip")
	press("回车库")
	check(g.db.load_profile(id).get("dispatch",{}).get("card")=="memory.AS","return persists an unfinished radio card before the next frame")
	check(g.mode=="garage" and Notes.due(g.p,g.clock.date).has("memory.AS") and g.p.typed==3,"skipping keeps review pending")
	g.p=g.db.load_profile(id)
	g.activate()
	press("环岛长途")
	check(g.mode=="typing" and g.typing.line=="AS" and g.world.speed==0,"reloading a parked radio task cannot bypass the review")
	tap(KEY_SPACE)
	type_line("AS")
	tap(KEY_ENTER)
	await frames(100)
	check(g.p.notebook.cards["memory.AS"].due==today+3 and g.p.notebook.recalled==1,"independent next-day response saved separately")
	g.open_garage()
	g.guardian.enter()
	g.guardian.unlocked=true
	g.guardian.page(1)
	press("打字与复习")
	await shot("report")
	press("返回学习报告")
	g.guardian.exit_page()
	tap(KEY_RIGHT)
	check(g.p.id==sister and g.p.typed==4 and g.p.palace.meal==1,"castle notes and meal survive profile switching")
	g.p.notebook.cards["pinyin.cake+"].due=today
	press("去餐厅")
	tap(KEY_ENTER)
	check(g.typing.review and g.typing.content()[0]=="我吃蛋糕","castle can recall a Chinese sentence after restart")
	await shot("recall")
	g.clock.left=180.02
	await frames(6)
	check(g.mode=="castle" and g.p.typed==4 and g.p.palace.meal==1 and not caption("魔法纸条"),"last three minutes close unsubmitted exercise without a reward")
	g.save()
	if not failed:print("PASS notes complete")
	g.quit()
