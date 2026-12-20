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
	if unanswered:
		misses=mini(3,misses+1)
		passed.erase(target)
		passed.append(target)
		remaining+=misses*5.
	g.draw_ui()

func present(g):
	var q=g.lesson.choose(g.p,int(Time.get_unix_time_from_system()),passed)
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

func panel(g):
	if not allowed(g):return
	var u=g.ui
	var quiet=phase==Phase.QUIET
	u.button("边开边学" if quiet else "只开车",1061,692,182,toggle.bind(g),UI.SKY if quiet else UI.WHITE,24,68)
	if phase not in [Phase.FIND,Phase.WON]:return
	var won=phase==Phase.WON
	var needs_arrows=not won and reserved(g)
	var accent="71ebbe" if won else UI.SUN
	var assist=not won and not needs_arrows and hint>=2
	u.panel(30,132,304,219 if assist else 142,"0b203af5",23,accent,5)
	if not won:u.button("",46,151,99,g.garage.request_quiz,accent,22,103,"找一找 "+target)
	else:u.panel(46,151,99,103,accent,17,UI.WHITE)
	u.text(target,46,146,99,106,73,UI.INK)
	var caption="自选字母" if stage<0 else ("复习挑战" if Lesson.total(g.p)==26 and not cleared else "第 %d 关 / 8"%(stage+1))
	u.text(caption,151,145,173,31,20,UI.SKY)
	var title="找一找"
	if needs_arrows:title="换方向键"
	elif won:title=("全部点亮" if Lesson.total(g.p)==26 else "★ 过关啦") if cleared else "找对啦"
	elif first!=null:title="再试试"
	u.text(title,150,177,175,40,29,accent)
	if needs_arrows:u.text("松开 WASD" if arrows else "按 ↑ 开车",147,221,177,34,20)
	elif stage>=0:
		var row=Lesson.STAGES[stage]
		for j in row.length():
			var x=237-row.length()*19+j*38
			var color=accent if row[j]==target else ("71ebbe" if Lesson.lit(g.p,row[j]) else "304a6c")
			u.panel(x,222,34,33,color,9)
			u.text(row[j],x,221,34,34,19,UI.WHITE if color=="304a6c" else UI.INK)
	else:u.text("★" if won else "按字母键",150,221,175,34,21)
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
