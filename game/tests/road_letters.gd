extends SceneTree
const Signs=preload("res://road_letters.gd")
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failed=true

func key(k,down,echo=false):
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=down
	e.echo=echo
	g._input(e)

func tap(k):
	key(k,true)
	key(k,false)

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
		for c in "AS":
			g.lesson.record(g.p,{"skill":"symbol."+c,"target":c,"at":int(Time.get_unix_time_from_system()),"day":g.clock.date,"result":"independent","hint":0,"zone":"blocks","first_key":c})
		g.voice.enabled=true
		key(KEY_SPACE,true)
		var target=await next_sign()
		await g.capture("letter")
		check(target=="D" and g.voice.speaking(),"moving car shows and voices the pending key")
		var d=g.world.coast.distance
		await frames(104)
		tap(KEY_D)
		await g.capture("passed")
		check(g.p.awards.has("stage.1") and g.world.coast.distance>d and g.keys.down(KEY_SPACE),"stage celebration keeps moving with gas down")
		await frames(3)
		check(await next_sign(27)=="F","following stage appears without a click")
		await g.capture("next")
		press("只开车")
		await g.capture("quiet")
		check(g.garage.letters.phase==Signs.Phase.QUIET,"quiet driving hides future signs")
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
	await frames(900)
	check(await next_sign(32)=="D" and g.p.trials.size()==1,"ignoring a sign rotates the letter without scoring a mistake")
	fresh(4)
	g.p.settings.letters="W"
	g.garage.select("track",true)
	key(KEY_W,true)
	check(await next_sign()=="W" and g.p.trials.is_empty() and g.world.speed>15,"manual throttle and custom letter pool")
	key(KEY_W,false)
	tap(KEY_W)
	check(g.p.trials.is_empty(),"WASD still drives before switching to arrows")
	key(KEY_UP,true)
	key(KEY_W,true)
	key(KEY_UP,false)
	check(not g.keys.down(KEY_W) and g.p.trials.size()==1,"letter used to answer cannot become throttle")
	key(KEY_W,false)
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
	g.p.checkpoint={"target":"S","skill":"symbol.S","hint":1,"zone":"blocks"}
	g.garage.select("track",true)
	check(await next_sign()=="S","road can continue a saved letter")
	g.open_garage()
	check(g.p.checkpoint.target=="S" and not g.p.trials,"exit keeps an unanswered checkpoint")
	g.garage.select("track",true)
	await next_sign()
	tap(KEY_S)
	g.save()
	var loaded=g.db.load_profile(g.p.id)
	check(not loaded.checkpoint and loaded.trials.size()==1 and g.lesson.lit(loaded,"S"),"road answer clears only the matching checkpoint and survives reload")
	fresh()
	g.p.settings.ratio=50
	g.garage.select("track",true)
	var order=""
	for i in 26:
		var c=await next_sign(22)
		if not c:break
		order+=c
		tap(c.unicode_at(0))
	check(order=="ASDFJKLGHQWERTYUIOPZXCVBNM" and g.p.trials.size()==26 and g.lesson.total(g.p)==26,"all 26 letters answered in motion without clicking")
	check(g.p.awards.has("stage.8") and g.garage.drive.lap>0 and g.mode=="free","eight stages and a lap on the same map")
	var review=await next_sign(27)
	check(review!="" and review!="M","after the last stage review starts automatically")
	g.open_garage()
	await process_frame
	if not failed:print("PASS road letters complete")
	quit(int(failed))
