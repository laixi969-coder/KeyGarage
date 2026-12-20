extends SceneTree

var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func button(label):
	for b in g.ui.get_children():
		if b is Button and b.text==label:return b
	return null

func click(label):
	var b=button(label)
	if not b:
		check(false,"missing "+label)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=b.get_rect().get_center()
		e.global_position=e.position
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
	await process_frame

func caption(part):
	for c in g.ui.get_children():
		if c is Label and part in c.text:return true
	return false

func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)

func shot(label):
	if DisplayServer.get_name()!="headless":await g.capture(label)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	var pin=g.db.id().left(8)
	check(g.guardian.guard.create(pin),"isolated guardian ready")
	g.p.settings.minutes=30
	g.p.coins=27
	g.p.bike={"selected":false,"paint":4,"wings":true}
	g.p.paint=2
	var id=g.p.id
	var date=g.clock.date
	g.p.usage[date].time=1800.016666
	g.p.usage[date].seen=[300,180,60,0]
	g.save()
	key(KEY_RIGHT)
	check(g.mode=="castle" and g.clock.left>0,"second profile has its own allowance")
	var other=g.p.id
	g.home()
	key(KEY_LEFT)
	check(g.mode=="review" and g.p.id==id and g.clock.left==0.,"spent garage stays at rest after profile switch")
	await shot("parkcar")
	check(caption("用完") and caption("30 分钟"),"rest explains the daily allowance")
	if not button("摩托车"):
		check(false,"vehicle choice on rest screen")
		g.quit()
		return
	var usage=g.p.usage.duplicate(true)
	await click("摩托车")
	key(KEY_SPACE)
	key(KEY_A)
	await shot("parkbike")
	check(g.world.car.biking and g.mode=="review" and not button("出发   ▶") and g.world.speed==0 and not g.p.trials,"parked motorcycle cannot drive or score")
	await click("汽车")
	check(not g.world.car.biking and g.mode=="review","parked car can be selected")
	await click("摩托车")
	await click("回首页")
	key(KEY_RIGHT)
	check(g.p.id==other and g.mode=="castle" and not g.p.has("bike"),"castle has no vehicle or shared allowance")
	g.home()
	key(KEY_LEFT)
	check(g.mode=="review" and g.world.car.biking and g.p.usage==usage and g.p.coins==27 and g.p.paint==2 and g.p.bike.paint==4 and g.p.bike.wings,"return keeps vehicle, both styles, time and rewards")
	await click("家长加时")
	check(g.mode=="parent" and not g.guardian.unlocked and g.clock.left==0,"time request waits for parent verification")
	await shot("extend")
	await click("返回首页")
	key(KEY_LEFT)
	check(g.mode=="review" and g.clock.left==0,"cancelling does not grant time")
	await click("家长加时")
	g.ui.find_children("*","LineEdit",false,false)[0].text=pin
	await click("确认加 5 分钟")
	check(g.mode=="garage" and g.world.car.biking and g.clock.left>299 and g.clock.left<=300 and not g.guardian.unlocked,"verified five minutes resume selected motorcycle with parent controls locked")
	await shot("resume")
	await click("开汽车")
	check(not g.world.car.biking and g.mode=="garage","car available after extension")
	await click("骑摩托")
	await click("环岛长途")
	check(g.world.car.biking and g.mode=="free" and g.world.coast,"motorcycle reaches island after extension")
	g.open_garage()
	g.home()
	key(KEY_LEFT)
	check(g.mode=="garage" and g.clock.left>297 and g.clock.left<300 and g.p.settings.minutes==30,"reopening keeps the extension and does not increase the daily limit")
	g.tick(301.)
	check(g.mode=="wash" and g.clock.left==0,"extra time ends even when all original reminders were already shown")
	g.home()
	g.p=g.db.load_profile(id)
	g.activate()
	key(KEY_LEFT)
	check(g.mode=="review" and g.world.car.biking and g.p.usage[date].time<=2100.017,"reloaded expired extension cannot drive or overcharge the last frame")
	g.clock.end_early(g.p)
	g.open_garage()
	check(caption("提前") and g.mode=="review","early rest has a separate explanation")
	g.home()
	key(KEY_RIGHT)
	g.clock.end_early(g.p)
	g.open_garage()
	check(g.mode=="review" and not button("摩托车") and not button("汽车") and caption("城堡"),"castle rest has no driving options")
	await shot("castlebreak")
	await click("家长加时")
	g.ui.find_children("*","LineEdit",false,false)[0].text="wrong"
	await click("确认加 5 分钟")
	check(g.mode=="parent" and not g.guardian.unlocked and g.clock.left==0,"wrong PIN cannot grant extra time")
	await click("返回首页")
	key(KEY_RIGHT)
	check(g.mode=="review" and g.clock.left==0,"rest survives rejected time request")
	g.clock.date="2000-01-01"
	g.p.usage.erase(date)
	for i in 65:await physics_frame
	check(g.mode=="home" and g.clock.left==1800,"new day releases rest without starting play")
	if not failed:print("PASS rest complete")
	g.quit()
