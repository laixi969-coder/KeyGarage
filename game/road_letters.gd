extends RefCounted
# Each trip owns one optional, non-modal prompt. No unattempted prompt is a saved trial.
const UI=preload("res://ui.gd")
const Lesson=preload("res://core/lesson.gd")
const WASD=[KEY_W,KEY_A,KEY_S,KEY_D]
const ARROWS=[KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
enum Phase { REST, FIND, WON, QUIET }
var phase=Phase.REST
var remaining=4.
var target=""
var stage=-1
var marker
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
var arrows=false
var locked=false
var passed=[]
var misses=0

func allowed(g):
	return g.mode=="free" and g.clock.left>180 and g.school.available("symbol")

func ready_road(g):
	var d=g.garage.drive
	var w=g.world
	# The small circular track has no straight. Its guided gears steer continuously.
	var hands_busy=(d.level>=3 or w.coast) and absf(d.steer)>.4 and absf(w.speed)>9
	return not d.in_air and not (w.road and w.road.loop_view>0) and not hands_busy and w.speed>=0 and d.collision_wait<=0

func toggle(g):
	if not allowed(g):return
	var quiet=phase!=Phase.QUIET
	phase=Phase.QUIET if quiet else Phase.REST
	remaining=.2
	misses=0
	if not g.reminder:g.voice.say("只开车" if quiet else "边开边学")
	g.draw_ui()

func rest(g,unanswered=false):
	phase=Phase.REST
	var ratio=g.p.settings.get("ratio",0)
	if not ratio:ratio=g.p.get("ratio",10)
	var recent=Lesson.usage(g.p,g.clock.date)
	# The family target controls spacing. Leave more free road after ignored prompts.
	remaining=lerpf(10.,5.,clampf((ratio-10.)/40.,0,1))
	if recent.percent>=ratio:remaining+=4.
	if finished:remaining+=12.
	if unanswered:
		misses=mini(3,misses+1)
		passed.erase(target)
		passed.append(target)
		remaining+=misses*5.
	g.draw_ui()

# Keep the same keys even across laps and temporary switches to drive-only.
func question(g):
	if not group:
		group=Lesson.focus_group(g.p)
		base=Lesson.baseline(g.p,group)
	finished=Lesson.baseline(g.p,group)>base
	return g.lesson.choose(g.p,int(Time.get_unix_time_from_system()),passed,group)

func present(g):
	var q=question(g)
	if not q:
		remaining=9.
		return
	target=q.target
	stage=Lesson.stage_of(target) if not g.p.settings.get("letters","") else -1
	phase=Phase.FIND
	remaining=0.
	hint=int(g.p.settings.get("guide",0)) if g.p.settings.get("guide",0) else int(q.get("hint",0))
	age=0.
	shown=int(Time.get_unix_time_from_system())
	heard=0
	first=null
	cleared=false
	locked=reserved(g)
	g.draw_ui()
	repeat(g)

func reserved(g):
	return g.garage.drive.level>=4 and target in "WASD" and (not arrows or driving_wasd(g))

func driving_wasd(g):
	for k in WASD:
		if g.keys.down(k):return true
	return false

func repeat(g):
	g.voice.say("用方向键开车，再找字母" if reserved(g) else "找一找 "+target)

func tick(g,dt):
	if phase==Phase.QUIET:return
	if not allowed(g):
		if phase!=Phase.REST:
			phase=Phase.REST
			g.draw_ui()
		return
	if phase==Phase.FIND:
		if locked!=reserved(g):
			locked=reserved(g)
			g.draw_ui()
			if not g.reminder:repeat(g)
		if locked:
			# Keep a throttle that predates the sign from turning into an answer.
			remaining-=dt
			if remaining<=-14.:rest(g,true)
			return
		age+=dt
		if not heard and not g.voice.speaking():heard=int(Time.get_unix_time_from_system())
		var wait=g.p.settings.get("wait",6)
		if age>=maxf(14.,wait+8.):rest(g,true)
		elif age>=wait and hint<2:
			hint=2
			g.draw_ui()
		return
	remaining-=dt
	if remaining>0:return
	if phase==Phase.WON:
		if g.world.speed>0:g.lesson.action(g.p,"road.travel")
		rest(g)
		return
	if not ready_road(g) or g.voice.speaking() or g.reminder or g.keys.waiting:return
	g.lesson.action(g.p,"road.cruise")
	present(g)

# Return true only when this key belongs to the lesson instead of the car.
func key(g,k):
	var manual=g.garage.drive.level>=4
	if manual and k in ARROWS:arrows=true
	if manual and k in WASD:
		if phase!=Phase.FIND or not arrows or k!=target.unicode_at(0) or not allowed(g):
			arrows=false
			return false
		for other in WASD:
			if other!=k and g.keys.down(other):return false
	if manual and locked and not arrows:return false
	if phase!=Phase.FIND or k<KEY_A or k>KEY_Z or not allowed(g):return false
	var letter=String.chr(k)
	# In L1 any key can propel the car. Never mark an unrelated throttle tap wrong.
	if g.garage.drive.level==1 and letter!=target:return false
	if first==null:
		first=letter
		pressed_at=int(Time.get_unix_time_from_system())
		reaction=age
	if letter!=target:
		if hint<2:hint=2
		g.draw_ui()
		return true
	var new_key=not Lesson.lit(g.p,target)
	var result="independent" if hint==0 and first==letter else "assisted"
	var now=int(Time.get_unix_time_from_system())
	g.lesson.action(g.p,"road.answer")
	g.lesson.record(g.p,{"skill":"symbol."+target,"day":g.clock.date,"shown":shown,"first_at":pressed_at,"speech_end":heard,"latency":int(reaction*1000),"target":target,"first_key":first,"hint":hint,"result":result,"zone":g.world.zone,"id":g.db.id(),"at":now})
	if g.p.checkpoint.get("target","")==target:g.p.checkpoint={}
	if result=="independent":g.Rewards.earn(g.p,"solo",0)
	g.p.usage[g.clock.date].learn+=age
	cleared=stage>=0 and new_key and Lesson.complete(g.p,stage)
	finished=Lesson.baseline(g.p,group)>base
	misses=0
	passed.clear()
	phase=Phase.WON
	remaining=3. if cleared else 2.
	if g.world.coast and g.world.speed>0 and g.garage.drive.level<=3:g.garage.drive.nitro=1.2
	elif g.garage.drive.level==1:g.garage.drive.pulse=1.44
	if not g.reminder:
		var line="找对啦"
		if cleared:line="二十六个字母，全部点亮啦" if Lesson.total(g.p)==26 else "闯关成功啦"
		g.voice.say("太棒啦，继续开" if not cleared and g.world.coast and g.world.coast.score%2==1 else line)
	g.voice.fx()
	g.schedule_save()
	g.draw_ui()
	return true

# Project the badge above the same coloured car on every visit to this key.
# Its screen size stays readable as the car moves away around a bend.
func follow_car(g):
	if not is_instance_valid(marker) or not marker.is_inside_tree():return
	var w=g.world
	var car=w.traffic.cars[group.find(target)]
	var roof=car.position+Vector3.UP*1.64
	var point=w.cam.unproject_position(roof)
	marker.visible=not w.cam.is_position_behind(roof) and point.x>375 and point.x<1030 and point.y>202 and point.y<600
	marker.position=(point-Vector2(36,88)).round()

func panel(g):
	marker=null
	if not allowed(g):return
	var u=g.ui
	var quiet=phase==Phase.QUIET
	u.button("边开边学" if quiet else "只开车",1061,692,182,toggle.bind(g),UI.SKY if quiet else UI.WHITE,24,68)
	if phase not in [Phase.FIND,Phase.WON]:return
	var won=phase==Phase.WON
	var needs_arrows=not won and reserved(g)
	var accent="71ebbe" if won else UI.SUN
	if g.world.coast and not needs_arrows:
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
	var assist=not won and not needs_arrows and hint>=2
	u.panel(30,132,304,219 if assist else 142,"0b203af5",23,accent,5)
	if not won:u.button("",46,151,99,g.garage.request_quiz,accent,22,103,"找一找 "+target)
	else:u.panel(46,151,99,103,accent,17,UI.WHITE)
	u.text(target,46,146,99,106,73,UI.INK)
	var caption="自选字母" if stage<0 else ("复习挑战" if base>0 else "第 %d 关"%(stage+1))
	if finished:caption="这组练好啦" if won else "巩固练习"
	else:caption+=" · 找三次"
	u.text(caption,151,145,173,31,20,UI.SKY)
	var title="找一找"
	if needs_arrows:title="换方向键"
	elif won:title=("全部点亮" if Lesson.total(g.p)==26 else "★ 过关啦") if cleared else "找对啦"
	elif first!=null:title="再试试"
	u.text(title,150,177,175,40,29,accent)
	if needs_arrows:u.text("松开 WASD" if arrows else "按 ↑ 开车",147,221,177,34,20)
	else:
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
	if assist:
		var rows=["QWERTYUIOP","ASDFGHJKL","ZXCVBNM"]
		for j in rows.size():
			var row=rows[j]
			for i in row.length():
				var x=51+j*12+i*26
				var y=263+j*26
				var lit=row[i]==target
				u.panel(x,y,24,24,UI.SUN if lit else "2a4563",6)
				u.text(row[i],x,y-1,24,24,16,UI.INK if lit else UI.WHITE)
