extends SceneTree
var g
var failed=false

func _initialize():run.call_deferred()
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func key(code,is_down,repeat=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=is_down
	e.echo=repeat
	root.push_input(e,true)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.open_garage()
	key(KEY_A,true)
	for i in 180:
		key(KEY_A,true,true)
		await physics_frame
	check(g.world.car.headlights.emission_enabled,"3 simulated seconds single action")
	key(KEY_A,false)
	key(KEY_A,true)
	key(KEY_A,false)
	check(not g.world.car.headlights.emission_enabled,"release rearms")
	g.school.choose(0)
	var alphabet=true
	for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
		g.school.start("symbol",c)
		key(c.unicode_at(0),true)
		key(c.unicode_at(0),false)
		if g.mode!="garage" or not g.p.skills.has("symbol."+c):alphabet=false
	check(alphabet and g.p.trials.size()==26,"26 physical codes mapped")
	g.school.start("case","Q")
	key(KEY_Q,true)
	key(KEY_Q,false)
	check(g.p.skills.has("case.Q") and g.p.skills.has("symbol.Q"),"distinct case evidence")
	g.p.settings.letters="Z"
	g.play()
	g.help()
	g.attempt(g.target)
	var db=g.db
	g.p.paint=2
	g.save()
	var reloaded=db.load_profile(g.p.id)
	check(reloaded.paint==2 and reloaded.skills["symbol.Z"].waiting and reloaded.coins==g.p.coins,"assisted review, coins and paint after reload")
	g.open_garage()
	g.garage.select("track")
	for i in 3:g.garage.change(1)
	key(KEY_W,true)
	for i in 50:await physics_frame
	var before=g.clock.left
	g.qa=false
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.qa=true
	for i in 30:await physics_frame
	check(g.paused and not g.keys.held and g.clock.left==before,"focus-out notification freezes clock and clears throttle")
	g.resume()
	for i in 100:await physics_frame
	check(abs(g.world.speed)<.1,"no stuck throttle after resume")
	g.world.driver.rotation.z=PI
	for i in 3:await physics_frame
	check(g.world.driver.basis.y.y>.99,"rollover recovery")
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	g.garage.select("base")
	var car=g.world.car
	var valid=true
	for slow in [false,true]:
		car.slow=slow
		for i in 10:
			g.garage.robot("again")
			for frame in (610 if slow else 250):car.morph(1./60)
			valid=valid and car.fraction==1 and car.eyes.emission_enabled
			g.garage.robot("rewind")
			for frame in (610 if slow else 250):car.morph(1./60)
			valid=valid and car.fraction==0 and not car.mech.visible
			for obj in car.fixed_pose:
				valid=valid and obj.transform.is_equal_approx(car.fixed_pose[obj])
	check(valid,"10 normal + 10 slow forward and reverse poses")
	g.open_garage()
	g.guardian.enter()
	g.guardian.unlocked=true
	g.guardian.page(4)
	var first=g.p
	var second=db.fresh()
	g.guardian.family.select(second)
	check(g.p.trials.is_empty() and g.p.coins==0 and not g.p.settings.has("letters"),"new profile excludes all first profile progress")
	g.guardian.family.select(first)
	check(g.p.paint==2 and g.p.settings.letters=="Z" and g.p.trials.size()==28,"profile switch returns progress")
	g.guardian.exit_page()
	g.open_garage()
	g.p.settings.off=["blocks"]
	g.play()
	check(g.mode=="course" and g.world.zone=="garage","locked area redirects lesson")
	g.open_garage()
	g.clock.left=.02
	g.p.usage[g.clock.date].time=899.98
	for i in 430:await physics_frame
	g.activate()
	check(g.clock.left<=0. and g.mode=="review","reopen retains daily limit")
	g.p.usage[g.clock.date].extra=300.
	g.activate()
	check(g.clock.left>299,"parent extra time")
	quit(int(failed))
