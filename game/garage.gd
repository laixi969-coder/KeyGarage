extends RefCounted
const ZONES=["garage","blocks","track","city","stunt","base"]
const NAMES=["超级车库","疯狂撞击场","极速赛道","探索城市","极限特技场","变形基地"]
const GUIDE=["随便按一个键","按住空格加速","按左右键转弯","方向键开车","空格漂移"]
var g
var u
var draft={}
var drive=preload("res://drive.gd").new()
var prior={}
var ratio=0
var elapsed=0.
var next_invite=55.
var invite=false
var invite_return=false
var cooldown=0.
var slogan=""
var saved_speed=0.
var meter
var stretch
var mileage
var score

func setup(game):
	g=game
	u=g.ui
	drive.event.connect(on_event)

func allowed(z):
	return z=="garage" or not g.p.settings.get("off",[]).has(z)

func regions():
	g.voice.stop()
	g.note=""
	g.show_mode("regions","想去哪里玩")

func guide():
	if g.world.coast and drive.level<=3:return "左右转弯，空格加速"
	return GUIDE[drive.level-1]

func select(z,long_route=false):
	if not allowed(z):return
	if z=="garage":g.open_garage();return
	if z=="base" and g.p.get("actions",[]).size()<3:
		g.note="试试 A、S、D"
		g.open_garage()
		return
	g.note=""
	g.lesson.action(g.p,"visit."+z)
	g.p.visits[z]=g.p.visits.get(z,0)+1
	g.save()
	g.world.enter(z,long_route and z=="track")
	if z=="base":
		g.world.car.reset_parts()
		g.world.orbit=2.85
		g.show_mode("robot","按空格变身")
	else:
		drive.start(g.world,g.keys,int(g.p.settings.get("lock",0)) if g.p.settings.get("lock",0)>0 else int(g.p.get("level",1)))
		elapsed=0.
		next_invite=55.
		invite=false
		g.show_mode("free",guide())

func on_event(key):
	if key=="pickup":
		g.voice.fx()
		return
	if key=="coast":
		if g.Rewards.earn(g.p,"coast"):g.schedule_save()
		if not g.reminder:g.voice.say("跑完一圈啦，继续出发")
		return
	if key=="bump":
		if cooldown<=0:g.voice.fx(true)
		cooldown=.66
		return
	if key=="park" and g.p.awards.has("park"):return
	var name=key+g.world.zone if key=="star" else key
	if g.Rewards.earn(g.p,name):
		g.schedule_save()
		g.voice.fx()
	g.note={"loop":"翻了一圈！","park":"停得真好","lap":"第 %d 圈"%drive.lap,"jump":"飞起来啦","star":"星星零件"}[key]
	g.draw_ui()

func change(delta):
	if g.p.settings.get("lock",0)!=0:return
	drive.level=clampi(drive.level+delta,1,5)
	g.p.level=drive.level
	g.keys.clear()
	g.schedule_save()
	g.show_mode("free",guide())

func style():
	draft=g.p.duplicate(true)
	g.show_mode("style","试试新颜色")

func alter(k,value):
	if k=="paint":draft.paint=value
	elif k=="default":
		draft.paint=0
		draft.wardrobe={}
	else:draft.wardrobe[k]=value
	g.world.car.style(draft)
	g.draw_ui()

func purchase():
	var key="paint"+str(int(draft.paint))
	if draft.paint>0 and not g.p.awards.has(key):
		if g.p.coins<10:
			g.note="再找些零件吧"
			g.draw_ui()
			return
		g.p.coins-=10
		g.Rewards.earn(g.p,key,0)
	prior={"paint":g.p.paint,"wardrobe":g.p.wardrobe.duplicate()}
	g.p.paint=draft.paint
	g.p.wardrobe=draft.wardrobe
	g.save()
	g.open_garage()

func undo():
	if prior:
		g.p.paint=prior.paint
		g.p.wardrobe=prior.wardrobe
		prior={}
		g.save()
	g.open_garage()

func robot(action):
	var c=g.world.car
	match action:
		"auto":c.destination=0. if c.destination>=1 else 1.
		"step":
			for to in c.STOPS:
				if to>c.fraction+.0001:
					c.destination=to
					break
		"rewind":c.destination=0.
		"back":
			for i in range(c.STOPS.size()-1,-1,-1):
				if c.STOPS[i]<c.fraction-.0001:
					c.destination=c.STOPS[i]
					break
		"slow":c.slow=not c.slow
		"end":
			if c.destination==c.fraction:c.destination=0. if c.fraction==1. else 1.
			c.pose(c.destination)
		"again":c.pose(0.);c.destination=1.
	if c.destination==c.fraction:
		g.prompt="按空格还原" if c.fraction==1. else ("按空格变身" if c.fraction==0. else "试试下一步")
	g.voice.fx()
	g.draw_ui()

func dashboard():
	match g.mode:
		"regions":
			u.panel(57,132,1166,582,"082140ef",34,"8297aa")
			if allowed("track"):
				u.button("环岛长途    ▶",101,154,340,select.bind("track",true),u.SUN,29,72,"环岛长途")
				u.text("8 段风景    ·    一路捡星星    ·    跑完接着开",475,158,675,64,25,u.WHITE,0)
			else:u.text("想去哪里玩",101,151,1079,72,30,u.SKY)
			for i in 6:
				var z=ZONES[i]
				var x=101+i%3*368
				var y=242+int(i/3)*226
				var label=NAMES[i] if allowed(z) else "今天休息"
				u.button("",x,y,343,select.bind(z),"214366",28,207,label)
				var badge=preload("res://zone_badge.gd").new(i)
				badge.position=Vector2(x+104,y+12)
				u.add_child(badge)
				u.text(label,x,y+114,343,53,30)
				if z=="base" and g.p.get("actions",[]).size()<3:u.text("先试试 A、S、D",x,y+167,343,28,18,u.SUN)
		"free":
			if g.world.zone in ["track","city"]:u.add_child(preload("res://minimap.gd").new(g.world))
			u.button("回车库",32,692,154,g.open_garage,u.WHITE,24,68,"回车库")
			if g.world.coast:
				u.button("回正",204,692,122,reset,u.WHITE,24,68,"回到路中间")
				u.panel(523,28,400,76,u.NAVY,23)
				stretch=u.text("",534,32,378,37,23,u.SKY)
				mileage=u.text("",534,66,378,32,18,u.WHITE)
				u.panel(945,32,217,66,u.NAVY,22)
				score=u.text("",945,32,217,66,25,u.SUN)
				road_info()
			else:u.button("复位",204,692,122,reset,u.WHITE,24,68,"重新开始")
			if not g.p.settings.get("lock",0):
				u.button("−",452,693,70,change.bind(-1),u.NAVY,35,68,"简单一点")
				u.button("＋",718,693,70,change.bind(1),u.NAVY,35,68,"试试下一档")
			u.panel(535,693,170,68,u.NAVY)
			meter=u.text("L%d   %d km/h"%[drive.level,abs(g.world.speed)*3.6],535,693,170,68,24)
			if g.clock.left>180 and g.school.available("symbol"):u.button("找字母",1061,692,182,request_quiz,u.SUN if invite else u.WHITE,24,68,"找字母")
			if invite:u.button("继续开",1061,607,182,decline,u.SKY,23)
			if drive.level==5:u.text("Shift  加速",839,695,178,66,22)
		"robot":
			var c=g.world.car
			u.panel(36,146,159,66,"0b1f3ddd",19)
			for j in 5:
				u.panel(50+27*j,169,21,18,u.SUN if c.destination>=c.STOPS[j+1] else "405975",6)
			for i in 6:
				var name=["还原" if c.destination==1. else "变身","下一步","上一步","常速" if c.slow else "慢动作","跳到末尾","再看一次"][i]
				u.button(name,27+i*175,696,164,robot.bind(["auto","step","back","slow","end","again"][i]),u.SUN if i==0 else u.WHITE,23,68,name)
			u.button("回库",1093,696,155,g.open_garage,u.SKY)
		"style":
			u.panel(24,159,100,459,"0c223fe0",30)
			for i in 6:
				var c=g.world.car.COLORS[i]
				u.button("✓" if draft.paint==i else "",41,172+i*73,65,alter.bind("paint",i),c,31,64,"试试车漆")
			u.button("换轮毂",1057,194,177,alter.bind("rim",(int(draft.wardrobe.get("rim",0))+1)%4),u.WHITE)
			u.button("换尾翼",1057,281,177,alter.bind("fin",(int(draft.wardrobe.get("fin",1))+1)%3),u.WHITE)
			u.button("伙伴装扮",1057,368,177,alter.bind("hat",(int(draft.wardrobe.get("hat",0))+1)%4),u.WHITE)
			u.button("默认",32,687,144,alter.bind("default",0),u.WHITE)
			u.button("取消",194,687,144,g.open_garage,u.WHITE)
			if prior:u.button("撤销改装",357,687,181,undo,u.SKY)
			u.text("金币   %d"%g.p.coins,560,689,240,65,28,u.SUN)
			var paid=draft.paint>0 and not g.p.awards.has("paint"+str(int(draft.paint)))
			u.button("10 币装上" if paid else "装上",926,675,299,purchase,u.SUN,29,84)

func road_info():
	var trip=g.world.coast
	var i=trip.sector()
	stretch.text="第 %d 圈完成！"%(drive.lap) if trip.finish>0 else "%02d / 08    %s"%[i+1,trip.STOPS[i]]
	mileage.text="第 %d 圈    %.2f / %.2f 公里"%[floori(trip.distance/trip.length)+1,fposmod(trip.distance,trip.length)/1000.,trip.length/1000.]
	score.text="★  %d   ·   %d 米"%[trip.score,int(trip.distance)]

func reset():
	if g.world.coast:
		g.keys.clear()
		drive.reset()
		return
	var v=g.p.visits
	v[g.world.zone]=v.get(g.world.zone,0)+1
	g.world.enter(g.world.zone)
	drive.start(g.world,g.keys,drive.level)
	g.keys.clear()
	g.draw_ui()

func request_quiz():
	if not g.school.available("symbol"):return
	if g.clock.left<=180 or (not g.world.coast and (drive.in_air or (g.world.road and g.world.road.loop_view>0) or (abs(drive.steer)>.4 and abs(g.world.speed)>9) or abs(g.world.speed)>16)):
		g.prompt="慢下来再试"
		g.draw_ui()
		return
	decline()
	var question=g.lesson.choose(g.p,int(Time.get_unix_time_from_system()))
	if not question:
		g.prompt="先自由开一会儿"
		g.draw_ui()
		return
	invite_return=true
	saved_speed=g.world.speed
	g.world.speed=0.
	g.voice.rev(0)
	g.p.checkpoint=question
	g.p.checkpoint.zone=g.world.zone
	g.target=g.p.checkpoint.target
	g.save()
	g.begin_question()
	g.world.target.hide()
	if g.keys.waiting:
		g.prompt="松开按键"
		g.draw_ui()
		g.voice.say("车自己开啦，松开按键")

func decline():
	invite=false
	next_invite=elapsed+75
	g.prompt=guide()
	g.draw_ui()

func tick(dt):
	if g.mode=="robot":
		var car=g.world.car
		var prior_form=car.fraction
		car.morph(dt)
		if prior_form!=car.fraction and car.fraction==car.destination:
			g.prompt="按空格还原" if car.fraction==1. else ("按空格变身" if car.fraction==0. else "试试下一步")
			g.draw_ui()
		for point in car.STOPS:
			if (prior_form<point and car.fraction>=point) or (prior_form>point and car.fraction<=point):
				g.voice.clack(point)
		if car.fraction==1. and g.Rewards.earn(g.p,"robot"):
			g.save()
			g.note="变形勋章"
			g.draw_ui()
		g.world.camera_step()
	else:
		elapsed+=dt
		cooldown-=dt
		drive.step(dt)
		g.voice.rev(g.world.speed)
		meter.text="L%d   %d km/h"%[drive.level,abs(g.world.speed)*3.6]
		if g.world.coast:
			road_info()
			return
		if elapsed>=next_invite and g.school.available("symbol") and not invite and not drive.in_air and abs(drive.steer)<.4 and g.clock.left>180:
			var stats=g.lesson.usage(g.p,g.clock.date)
			next_invite=elapsed+55
			ratio=g.p.settings.get("ratio",0)
			if ratio==0:ratio=g.p.get("ratio",10)
			if stats.percent<ratio:
				invite=true
				g.prompt="想找字母吗"
				g.draw_ui()
