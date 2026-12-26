extends RefCounted
# FIND owns the whole keyboard. Only a correct physical press releases travel.
const UI=preload("res://ui.gd")
const Lesson=preload("res://core/lesson.gd")
const Keyboard=preload("res://keyboard.gd")
enum Phase { REST, FIND, WON, QUIET }
var phase=Phase.REST
var remaining=4.
var answers=0
var target=""
var release=""
var stage=-1
var marker
var carrier=-1
var group=""
var base=0
var finished=false
var age=0.
var shown=0
var heard=0
var first=null
var pressed_at=0
var reaction=0.
var hint=0
var cleared=false
func stopped():
	return phase==Phase.FIND

func allowed(g):
	return g.mode=="free" and g.school.available("symbol") and (g.clock.left>180 or stopped() or g.p.checkpoint)

func ready_road(g):
	var d=g.garage.drive
	var w=g.world
	# The small circular track has no straight. Its guided gears steer continuously.
	var hands_busy=(d.level>=3 or w.coast) and absf(d.steer)>.4 and absf(w.speed)>9
	return not d.in_air and not (w.road and w.road.loop_view>0) and not hands_busy and w.speed>=0 and d.collision_wait<=0

func toggle(g):
	if not allowed(g) or stopped():return
	var quiet=phase!=Phase.QUIET
	phase=Phase.QUIET if quiet else Phase.REST
	remaining=.2
	if not g.reminder:g.voice.say("只开车" if quiet else "边开边学")
	g.draw_ui()

func rest(g):
	if stopped():return
	phase=Phase.REST
	var ratio=g.p.settings.get("ratio",0)
	if not ratio:ratio=g.p.get("ratio",10)
	var recent=Lesson.usage(g.p,g.clock.date)
	# Keep the family practice ratio and time for free travel.
	remaining=lerpf(10.,5.,clampf((ratio-10.)/40.,0,1))
	if recent.percent>=ratio:remaining+=4.
	if finished:remaining+=12.
	g.draw_ui()

# Keep the same keys even across laps and temporary switches to drive-only.
func question(g):
	if not group:
		group=Lesson.focus_group(g.p)
		base=Lesson.baseline(g.p,group)
	finished=Lesson.baseline(g.p,group)>base
	return g.lesson.choose(g.p,int(Time.get_unix_time_from_system()),[],group)

func present(g):
	var q=question(g)
	if not q:
		remaining=9.
		return
	target=q.target
	carrier=-1
	stage=Lesson.stage_of(target) if not g.p.settings.get("letters","") else -1
	phase=Phase.FIND
	remaining=0.
	hint=int(g.p.settings.get("guide",0))
	if not hint or q.has("attempt"):hint=maxi(hint,q.get("hint",0))
	age=0.
	var attempt=q.get("attempt",{})
	shown=attempt.get("shown",int(Time.get_unix_time_from_system()))
	heard=0
	first=attempt.get("key")
	pressed_at=attempt.get("at",0)
	reaction=attempt.get("latency",0)/1000.
	cleared=false
	g.p.checkpoint=q.duplicate()
	g.p.checkpoint.zone=g.world.zone
	g.p.checkpoint.hint=hint
	g.garage.halt()
	g.schedule_save()
	cue(g,held_key(g))

# The router stores a new press before calling key(). Only an older press
# of the target blocks the answer. Other controls, including Space, stay held.
func held_key(g,pressed=0):
	if g.keys.held.has(KEY_SHIFT):return "Shift"
	var code=target.unicode_at(0)
	if pressed!=code and g.keys.held.has(code):return target
	return "按键" if g.keys.waiting else ""

func cue(g,held):
	release=held
	g.prompt="先松开 "+release if release else "按对 "+target+" 再出发"
	g.draw_ui()
	if not g.reminder:repeat(g)

func repeat(g):
	# A pause clears held keys. Let the next tick refresh both cues together.
	if release==held_key(g):g.voice.say("松开按键" if release else "找一找 "+target)

func help(g):
	if not stopped():return
	hint=maxi(2,hint)
	Lesson.remember(g.p.checkpoint,hint,first,shown,pressed_at,reaction)
	g.schedule_save()
	g.draw_ui()
	if not g.reminder:repeat(g)

func tick(g,dt):
	if phase==Phase.QUIET:return
	if stopped():
		var held=held_key(g)
		if held!=release:cue(g,held)
		if held or g.voice.speaking() or g.reminder:return
		if not heard:heard=int(Time.get_unix_time_from_system())
		age+=dt
		if hint<2 and age>=g.p.settings.get("wait",6):help(g)
		return
	if not allowed(g):
		if phase!=Phase.REST:
			phase=Phase.REST
			g.draw_ui()
		return
	remaining-=dt
	if remaining>0:return
	if phase==Phase.WON:
		if g.world.speed>0:g.lesson.action(g.p,"road.travel")
		rest(g)
		return
	if not ready_road(g) or g.voice.speaking() or g.reminder or g.keys.waiting:return
	if g.typing.automatic(g,answers):return
	g.lesson.action(g.p,"road.cruise")
	present(g)

func key(g,k):
	if not stopped():return false
	if k<KEY_A or k>KEY_Z or held_key(g,k):return true
	var letter=String.chr(k)
	if first==null:
		first=letter
		pressed_at=int(Time.get_unix_time_from_system())
		reaction=age
	if letter!=target:
		help(g)
		return true
	var new_key=not Lesson.lit(g.p,target)
	var result="independent" if hint==0 and first==letter else "assisted"
	var now=int(Time.get_unix_time_from_system())
	answers+=1
	g.lesson.action(g.p,"road.answer")
	g.lesson.record(g.p,{"skill":"symbol."+target,"day":g.clock.date,"shown":shown,"first_at":pressed_at,"speech_end":heard,"latency":int(reaction*1000),"target":target,"first_key":first,"hint":hint,"result":result,"zone":g.world.zone,"id":g.db.id(),"at":now})
	Lesson.finish_stop(g.p,target)
	if result=="independent":g.Rewards.earn(g.p,"solo",0)
	cleared=stage>=0 and new_key and Lesson.complete(g.p,stage)
	finished=Lesson.baseline(g.p,group)>base
	phase=Phase.WON
	remaining=3. if cleared else 2.
	if g.world.coast:g.world.coast.deliver(g)
	g.garage.release_stop()
	g.prompt=g.garage.guide()
	if not g.reminder:
		var line="找对啦"
		if cleared:line="二十六个字母，全部点亮啦" if Lesson.total(g.p)==26 else "闯关成功啦"
		g.voice.say("太棒啦，继续开" if not cleared and g.world.coast and g.world.coast.score%2==1 else line)
	g.voice.fx()
	g.schedule_save()
	g.draw_ui()
	return true

# Prefer the usual colour. If it has fallen behind, choose a car still in
# view at the stop and keep that choice for the answer animation.
func follow_car(g):
	if not is_instance_valid(marker) or not marker.is_inside_tree():return
	var w=g.world
	var cars=w.traffic.cars
	var preferred=maxi(0,group.find(target))
	var safe=Rect2(375,202,655,398)
	marker.hide()
	for i in cars.size():
		var slot=(preferred+i)%cars.size()
		if carrier>=0 and carrier!=slot:continue
		var car=cars[slot]
		var roof=car.position+Vector3.UP*w.traffic.HEADROOM[slot]
		if not car.visible or w.cam.is_position_behind(roof):continue
		var point=w.cam.unproject_position(roof)
		if not safe.has_point(point):continue
		carrier=slot
		marker.position=(point-Vector2(36,88)).round()
		marker.show()
		return
	# Out in front with no visible partner, carry the letter ourselves.
	if stopped():
		marker.position=(w.cam.unproject_position(w.driver.position+Vector3.UP*2.1)-Vector2(36,88)).round()
		marker.show()

func panel(g):
	marker=null
	if not allowed(g):return
	var u=g.ui
	var quiet=phase==Phase.QUIET
	if not stopped():u.button("边开边学" if quiet else "只开车",1061,692,182,toggle.bind(g),UI.SKY if quiet else UI.WHITE,24,68)
	if phase not in [Phase.FIND,Phase.WON]:return
	var won=phase==Phase.WON
	var accent="71ebbe" if won else UI.SUN
	if g.world.coast:
		marker=u.panel(0,0,72,72,"0c2545",36,"ffffff",5)
		var pin=u.panel(0,0,18,18,"0c2545",3)
		pin.reparent(marker,false)
		pin.position=Vector2(36,56)
		pin.rotation=PI/4
		var disk=u.panel(6,6,60,60,accent,30)
		disk.reparent(marker,false)
		var badge=u.text(target,0,-2,72,72,45,UI.INK)
		badge.reparent(marker,false)
		follow_car(g)
	var assist=not won and hint>=2
	u.panel(30,132,304,219 if assist else 142,"0b203af5",23,accent,5)
	if not won:u.button("",46,151,99,help.bind(g),accent,22,103,"找一找 "+target)
	else:u.panel(46,151,99,103,accent,17,UI.WHITE)
	u.text(target,46,146,99,106,73,UI.INK)
	var caption="自选字母" if stage<0 else ("复习挑战" if base>0 else "第 %d 关"%(stage+1))
	if finished:caption="这组练好啦" if won else "巩固练习"
	else:caption+=" · 找三次"
	u.text(caption,151,145,173,31,20,UI.SKY)
	var title="停车找键"
	if won:title=("全部点亮" if Lesson.total(g.p)==26 else "★ 过关啦") if cleared else "找对啦"
	elif first!=null:title="再试试"
	elif hint==1:
		for i in Keyboard.GROUPS.size():
			if target in Keyboard.GROUPS[i]:
				title="左手区" if i<5 else "右手区"
				break
	u.text(title,150,177,175,40,29,accent)
	for j in group.length():
		var k=group[j]
		var x=237-group.length()*25+j*50
		var count=Lesson.finds(g.p,k)-base
		var color=accent if k==target else ("71ebbe" if count>=Lesson.REPEATS else "304a6c")
		u.panel(x,218,44,39,color,10)
		var ink=UI.WHITE if color=="304a6c" else UI.INK
		u.text(k,x,216,44,32,20,ink)
		for dot in Lesson.REPEATS:
			u.panel(x+7+11*dot,247,8,6,ink if dot<count else ("5c7797" if ink==UI.WHITE else "00000036"),3)
	if assist:u.letter_keys(target,51,263)
	if not won:
		u.panel(425,685,430,80,"091b35fb",22,accent,4)
		var action="松开 "+release+" 后再按 "+target if release else "已停车   ·   按 "+target+" 继续"
		u.text(action,438,688,404,72,32,accent)
		u.button("看提示",1061,692,182,help.bind(g),UI.SKY,24,68)
