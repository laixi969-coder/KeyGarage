extends SceneTree
const Signs=preload("res://road_letters.gd")
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed=true

func key(k,down,echo=false,shift=false):
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=down
	e.echo=echo
	e.shift_pressed=shift
	g._input(e)

func tap(k):
	key(k,true)
	key(k,false)

func caption(text):
	return g.ui.get_children().any(func(node):return node is Label and node.text==text)

func press(text):
	for node in g.ui.get_children():
		if node is Button and node.text==text:
			node.pressed.emit()
			return
	check(false,"missing "+text)

func frames(n):
	for i in n:await physics_frame

func fresh(level=2):
	g.p=g.db.fresh()
	g.p.level=level
	g.lesson=g.lesson.get_script().new()
	g.keys.clear()
	g.activate()
	g.open_garage()

func next_sign(seconds=12):
	for i in int(seconds*60):
		if g.garage.letters.phase==Signs.Phase.FIND:return g.garage.letters.target
		await physics_frame
	return ""

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	fresh()
	g.garage.select("track",true)
	if DisplayServer.get_name()!="headless":
		g.p.settings.ratio=50
		g.voice.enabled=true
		key(KEY_SPACE,true)
		var d=g.world.coast.distance
		var order=""
		for i in 4:
			var target=await next_sign(25)
			if target.is_empty():
				printerr("FAIL sign timeout after ",order," phase ",g.garage.letters.phase," speaking ",g.voice.speaking())
				quit(1)
				return
			order+=target
			await g.capture(["letter","next","third","repeat"][i])
			check(g.voice.speaking() and g.garage.letters.marker.visible,"stopped companion shows and voices "+target)
			await frames(82)
			tap(target.unicode_at(0))
			if i==0:await g.capture("passed")
		check(order=="ASDS" and g.lesson.finds(g.p,"S")==2,"second pass repeats a letter after a different key")
		check(g.world.coast.distance>d+190 and g.keys.down(KEY_SPACE),"correct responses release the throttle")
		press("只开车")
		await g.capture("quiet")
		check(g.garage.letters.phase==Signs.Phase.QUIET and not g.garage.letters.marker,"quiet driving hides signs and roof badges")
		key(KEY_SPACE,false)
		for zone in ["track","city"]:
			fresh()
			g.garage.select(zone)
			await frames(39)
			await g.capture(zone)
			check(g.world.traffic.cars.size()==3,"other drivers in "+zone)
		# Pause stops the motor. Give the mixer time to retire the last spoken clip.
		g.pause_game()
		await create_timer(.25).timeout
		if not failed:print("PASS road letters complete")
		g.quit()
		return
	for zone in ["track","city","stunt","blocks"]:
		fresh()
		g.garage.select(zone)
		if zone=="track":key(KEY_SPACE,true)
		var letter=await next_sign(16)
		check(g.mode=="free" and letter=="A" and not g.garage.drive.in_air,"automatic first letter in "+zone)
		tap(KEY_A)
		check(g.p.trials.size()==1 and g.p.trials[0].zone==zone and g.mode=="free","one answer in "+zone)
		if zone=="track":
			await frames(15)
			check(g.keys.down(KEY_SPACE) and g.world.speed>7,"holding Space across a sign keeps acceleration")
	fresh()
	g.garage.select("track",true)
	key(KEY_A,true)
	await next_sign()
	key(KEY_A,true,true)
	check(g.p.trials.is_empty(),"held key and repeating key do not answer")
	key(KEY_A,false)
	g.pause_game()
	var d=g.world.coast.distance
	await frames(70)
	tap(KEY_A)
	check(g.p.trials.is_empty() and d==g.world.coast.distance,"paused driving cannot score")
	g.resume()
	tap(KEY_Q)
	tap(KEY_A)
	tap(KEY_A)
	check(g.p.trials.size()==1 and g.p.trials[0].first_key=="Q" and g.p.trials[0].result=="assisted","retry records one assisted answer")
	press("只开车")
	await frames(1800)
	check(g.garage.letters.phase==Signs.Phase.QUIET and g.p.trials.size()==1 and g.world.coast.distance>d+180,"drive-only continues quietly")
	press("边开边学")
	check(await next_sign()=="S","resume starts with next unlit key")
	d=g.world.coast.distance
	var pos=g.world.driver.global_transform
	var score=g.world.coast.score
	key(KEY_UP,true)
	tap(KEY_D)
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	g.garage.letters.toggle(g)
	g.garage.reset()
	g.garage.change(1)
	await frames(1500)
	check(await next_sign()=="S" and g.p.trials.size()==1 and d==g.world.coast.distance and g.world.speed==0 and pos==g.world.driver.global_transform and score==g.world.coast.score,"no bypass by waiting 25 seconds, accelerating, turning, resetting, radio or quiet driving")
	key(KEY_UP,false)
	g.open_garage()
	g.p=g.db.load_profile(g.p.id)
	g.activate()
	g.garage.select_vehicle(true)
	g.garage.select("city")
	check(g.garage.letters.stopped() and g.garage.letters.target=="S" and g.world.car.biking,"return on a motorcycle in another area still requires the original answer")
	g.clock.left=181
	await frames(140)
	check(g.garage.letters.stopped() and g.world.speed==0,"crossing the last three minutes never auto-answers")
	tap(KEY_S)
	await frames(20)
	check(g.p.trials.size()==2 and not g.p.checkpoint and g.world.speed>0,"correct key releases travel after the last prompt")

	fresh(4)
	g.p.settings.letters="W"
	g.p.settings.guide=1
	g.garage.select("track",true)
	key(KEY_W,true)
	check(await next_sign()=="W" and g.p.trials.is_empty() and g.world.speed==0,"manual throttle and custom letter pool")
	check(caption("先松开 W") and g.voice.last=="松开按键","held throttle shows a release instruction")
	key(KEY_W,true,true)
	tap(KEY_X)
	await frames(390)
	check(g.p.trials.is_empty() and g.world.speed==0 and g.p.checkpoint.hint==1 and not g.p.checkpoint.has("attempt"),"held W freezes hints and ignores stray input")
	key(KEY_W,false)
	await frames(2)
	check(caption("左手区") and g.voice.last=="找一找 W","W release restores the left-hand cue")
	key(KEY_UP,true)
	key(KEY_W,true)
	key(KEY_UP,false)
	check(not g.keys.down(KEY_W) and g.p.trials.size()==1,"letter used to answer cannot become throttle")
	check(g.p.trials.size()==1 and g.p.trials[0].first_key=="W" and g.p.trials[0].latency<100,"release wait is excluded from reaction time")
	key(KEY_W,false)
	fresh(5)
	g.garage.select_vehicle(true)
	g.p.settings.letters="J"
	g.p.settings.guide=1
	g.garage.select("track",2)
	key(KEY_SHIFT,true,false,true)
	check(await next_sign()=="J" and caption("先松开 Shift"),"motorcycle boost explains how to release Shift")
	key(KEY_J,true,false,true)
	key(KEY_SHIFT,false)
	await frames(2)
	check(caption("先松开 J") and g.world.speed==0 and not g.p.trials,"holding the target after Shift keeps the same stop")
	key(KEY_J,false)
	await frames(2)
	check(caption("右手区") and not caption("左手区"),"J shows only the right-hand cue")
	tap(KEY_J)
	check(g.p.trials.size()==1 and g.p.trials[0].first_key=="J" and not g.p.checkpoint,"a new J press clears the original checkpoint exactly once")
	fresh()
	g.p.checkpoint={"target":"A","hint":0,"zone":"track","skill":"symbol.A"}
	g.garage.select("track",1)
	check(caption("停车找键") and not caption("左手区") and not caption("Q"),"unassisted sign omits side and keyboard")
	key(KEY_SHIFT,true,false,true)
	await frames(2)
	check(caption("先松开 Shift"),"boost pressed during a stop also prompts release")
	key(KEY_SHIFT,false)
	await frames(2)
	press("看提示")
	check(caption("Q") and caption("P") and not caption("左手区"),"stronger hint keeps the full letter keyboard")
	g.voice.enabled=true
	g.repeat_instruction()
	var reading=g.voice.speaking()
	g.garage.letters.tick(g,1.)
	tap(KEY_A)
	check(reading and g.p.trials.size()==1 and g.p.trials[0].latency<100,"speaking time is excluded even on an early answer")
	g.voice.enabled=false
	g.voice.stop()
	fresh(4)
	g.garage.select("track",true)
	key(KEY_UP,true)
	await frames(190)
	key(KEY_RIGHT,true)
	await frames(115)
	check(g.garage.letters.phase==Signs.Phase.REST,"delay a new question during a fast turn")
	key(KEY_RIGHT,false)
	check(await next_sign()=="A","resume after turn")
	key(KEY_A,true)
	await frames(40)
	check(absf(g.garage.drive.steer)<.01 and g.p.trials.size()==1,"steering key consumed once until released")
	key(KEY_A,false)
	key(KEY_UP,false)
	for restrict in ["no_class","hidden","rest"]:
		fresh()
		if restrict=="no_class":g.p.settings.no_class=true
		if restrict=="hidden":g.p.settings.hidden=["symbol"]
		if restrict=="rest":g.clock.left=182
		g.garage.select("track",true)
		await frames(390)
		check(g.garage.letters.phase==Signs.Phase.REST and g.p.trials.is_empty(),"no new prompt under "+restrict)
	fresh()
	g.p.settings.letters="JJ"
	g.p.settings.ratio=50
	g.garage.select("track",true)
	var attempts=0
	for i in 3:
		if await next_sign(30)!="J":break
		tap(KEY_J)
		attempts+=1
	check(attempts==3 and g.lesson.lit(g.p,"J") and g.lesson.total(g.p)==1,"a single chosen key can repeat safely after a break")
	fresh()
	g.p.checkpoint={"target":"S","skill":"symbol.S","hint":1,"zone":"blocks"}
	g.garage.select("track",true)
	check(await next_sign()=="S","road can continue a saved letter")
	tap(KEY_X)
	g.open_garage()
	g.p=g.db.load_profile(g.p.id)
	check(g.p.checkpoint.target=="S" and not g.p.trials,"exit keeps an unanswered checkpoint")
	g.garage.select("track",true)
	await next_sign()
	tap(KEY_S)
	g.save()
	var loaded=g.db.load_profile(g.p.id)
	check(loaded.trials.size()==1 and loaded.trials[0].first_key=="X" and loaded.trials[0].result=="assisted","exiting a stopped car cannot turn a correction into a first-try success")
	check(not loaded.checkpoint and loaded.trials.size()==1 and g.lesson.finds(loaded,"S")==1 and not g.lesson.lit(loaded,"S"),"road answer clears only the matching checkpoint and survives reload")
	fresh()
	g.p.settings.ratio=50
	g.garage.select("track",true)
	key(KEY_SPACE,true)
	var order=""
	var cues=[]
	for i in 14:
		if i==9:
			for frame in 2100:
				if g.mode=="typing":break
				await physics_frame
			check(g.mode=="typing" and g.typing.kind=="memory" and g.typing.line=="AS" and not g.world.speed,"automatic radio after first small set")
			if g.mode!="typing":g.quit();return
			var stopped_at=g.world.coast.distance
			tap(KEY_ENTER)
			tap(KEY_X)
			await frames(17)
			check(g.world.coast.distance==stopped_at and not g.p.get("typed",0),"wrong hidden pair never advances the drive")
			tap(KEY_BACKSPACE)
			tap(KEY_A)
			tap(KEY_S)
			tap(KEY_ENTER)
			await frames(98)
			check(g.mode=="free" and g.p.typed==1 and g.world.coast.distance>stopped_at,"correct pair resumes same ride")
			# Also verify the remaining letter-only prompts under a parent restriction.
			g.p.settings.hidden=["typing"]
			key(KEY_SPACE,false)
			key(KEY_SPACE,true)
		var c=await next_sign(34)
		if not c:break
		order+=c
		cues.append(g.garage.letters.hint)
		tap(c.unicode_at(0))
		if i==2:check(not g.p.awards.has("stage.1") and g.lesson.total(g.p)==0,"one pass is not a completed stage")
		if i==8:check(g.p.awards.has("stage.1") and g.garage.letters.cleared,"last of three passes completes the stage")
	check(order.begins_with("ASDSDADAS") and order.length()==14 and g.lesson.total(g.p)==3 and g.p.trials.all(func(t):return t.target in "ASD"),"one small set even across laps "+order)
	check(cues.slice(0,9)==[3,3,3,2,2,2,0,0,0],"keyboard help fades on a clean third pass")
	check(g.garage.drive.lap>0 and g.mode=="free","practice continues after the island finish line")
	key(KEY_SPACE,false)
	g.open_garage()
	g.garage.select("track",true)
	check(await next_sign()=="F","the next trip starts a new group")
	fresh()
	# Old fully lit profiles still get a small review group, never a 26-key queue.
	for k in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		g.lesson.record(g.p,{"skill":"symbol."+k,"target":k,"at":99,"day":g.clock.date,"result":"independent","hint":0,"zone":"blocks","first_key":k})
		g.p.skills["symbol."+k].erase("finds")
	g.p.trials=[]
	g.p.skills["symbol.Q"].due=1
	g.p.settings.ratio=50
	g.garage.select("track",true)
	var review=""
	for i in 4:
		var c=await next_sign(23)
		if not c:break
		review+=c
		tap(c.unicode_at(0))
	g.save()
	var resumed=g.db.load_profile(g.p.id)
	check(review=="QWEW" and g.lesson.total(resumed)==26 and g.lesson.focus_group(resumed)=="QWE","old lit profile repeats within one due group after save and reload")
	g.open_garage()
	await process_frame
	if not failed:print("PASS road letters complete")
	quit(int(failed))
