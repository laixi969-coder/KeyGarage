extends RefCounted
const ZONES=["garage","blocks","track","city","stunt","base"]
const NAMES=["超级车库","疯狂撞击场","极速赛道","探索城市","极限特技场","变形基地"]
const GUIDE=["随便按一个键","按住空格加速","按左右键转弯","方向键开车","空格漂移"]
var g
var u
var draft={}
var drive=preload("res://drive.gd").new()
var prior={}
const Letters=preload("res://road_letters.gd")
var letters=Letters.new()
var cooldown=0.
var saved_speed=0.
var meter
var stretch
var mileage
var score
var gallery=true
var backdrop=ShaderMaterial.new()

func portrait():
	return preload("res://assets/comet/viper.png") if g.p.get("bike",{}).get("selected",false) else preload("res://assets/comet/solar.png")

func toggle_view():
	gallery=not gallery
	g.draw_ui()

func inspect_model():
	if gallery:
		gallery=false
		g.draw_ui()

func showroom():
	if g.mode!="garage" and not (g.mode=="robot" and g.world.car.fraction==1. and g.world.car.destination==1.):return
	if gallery:
		var canvas=TextureRect.new()
		canvas.texture=portrait()
		canvas.material=backdrop
		canvas.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u.place(canvas,0,0,1280,800)
	u.button("旋转模型" if gallery else "双形态",31,496,180,toggle_view,u.SKY,24,68)
	if g.mode=="garage" and gallery:
		u.button("同款改装",31,581,180,preview_set,u.SUN,24,68)

func preview_set():
	draft=outfit()
	if g.world.car.biking:draft.bike.merge({"paint":5,"rim":2,"screen":1,"wings":false},true)
	else:
		draft.paint=2
		draft.wardrobe.merge({"rim":2,"fin":0,"rally":false},true)
	g.world.style(draft)
	g.show_mode("style","试试这套改装")

func setup(game):
	g=game
	backdrop.shader=preload("res://showroom.gdshader")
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
	g.world.style(g.p)
	g.world.enter(z,long_route and z=="track")
	if z=="base":
		g.show_mode("robot","按空格变身")
	else:
		drive.start(g.world,g.keys,int(g.p.settings.get("lock",0)) if g.p.settings.get("lock",0)>0 else int(g.p.get("level",1)))
		letters=Letters.new()
		g.show_mode("free",guide())
		if g.typing.pending(g):g.typing.open(g,"free")
		elif g.p.checkpoint and letters.allowed(g):letters.present(g)

func on_event(key):
	if key!="bump":g.lesson.action(g.p,"drive."+key)
	if key=="pickup":
		g.voice.fx()
		return
	if key=="coast":
		if g.Rewards.earn(g.p,"coast"):g.schedule_save()
		if g.mode=="free" and not g.reminder:g.voice.say("跑完一圈啦，继续出发")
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
	if letters.stopped():return
	if g.p.settings.get("lock",0)!=0:return
	drive.level=clampi(drive.level+delta,1,5)
	g.p.level=drive.level
	g.keys.clear()
	g.schedule_save()
	g.show_mode("free",guide())

func select_vehicle(bike):
	if g.p.theme!="comet" or g.mode not in ["garage","review"]:return
	if g.p.get("bike",{}).get("selected",false)==bike:return
	if not g.p.has("bike"):g.p.bike={}
	g.p.bike.selected=bike
	g.world.car.lift=false
	g.world.car.spin=0.
	prior={}
	g.voice.fx()
	if not g.save():return
	if g.mode=="review":
		# Only update the parked model. Keep the rest screen and clock intact.
		g.world.style(g.p)
		g.draw_ui()
	else:g.open_garage()

func outfit():
	return {"paint":g.p.paint,"wardrobe":g.p.wardrobe.duplicate(),"bike":g.p.get("bike",{}).duplicate()}

func style():
	draft=outfit()
	g.world.style(draft)
	g.show_mode("style","试试新颜色")

func alter(k,value):
	if k=="hat":draft.wardrobe.hat=value
	elif g.world.car.biking:
		if k=="default":draft.bike={"selected":true}
		else:draft.bike[k]=value
	elif k=="paint":draft.paint=value
	elif k=="default":
		draft.paint=0
		draft.wardrobe={}
	else:draft.wardrobe[k]=value
	g.world.style(draft)
	g.draw_ui()

func apply_outfit(look):
	g.p.paint=look.paint
	g.p.wardrobe=look.wardrobe
	if look.bike:g.p.bike=look.bike
	if g.save():
		g.open_garage()
		inspect_model()

func purchase():
	var key="paint"+str(int(draft.paint))
	if not g.world.car.biking and draft.paint>0 and not g.p.awards.has(key):
		if g.p.coins<10:
			g.note="再找些零件吧"
			g.draw_ui()
			return
		g.p.coins-=10
		g.Rewards.earn(g.p,key,0)
	prior=outfit()
	apply_outfit(draft)

func undo():
	if not prior:return
	var old=prior
	prior={}
	apply_outfit(old)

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
		if c.fraction==1.:gallery=true
		g.prompt="按空格还原" if c.fraction==1. else ("按空格变身" if c.fraction==0. else "试试下一步")
	g.voice.fx()
	g.draw_ui()

func dashboard():
	match g.mode:
		"regions":
			u.panel(57,132,1166,582,"082140ef",34,"8297aa")
			if allowed("track"):
				u.button("环岛长途    ▶",101,154,340,select.bind("track",true),u.SUN,29,72,"环岛长途")
				var preview="跟小车找字母" if g.school.available("symbol") and g.clock.left>180 else "跑完接着开"
				u.text("8 段风景    ·    "+preview+"    ·    一路捡星星",475,158,675,64,25,u.WHITE,0)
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
				if not letters.stopped():u.button("回正",204,692,122,reset,u.WHITE,24,68,"回到路中间")
				u.panel(523,28,400,76,u.NAVY,23)
				stretch=u.text("",534,32,378,37,23,u.SKY)
				mileage=u.text("",534,66,378,32,18,u.WHITE)
				u.panel(945,32,217,66,u.NAVY,22)
				score=u.text("",945,32,217,66,25,u.SUN)
				road_info()
			elif not letters.stopped():u.button("复位",204,692,122,reset,u.WHITE,24,68,"重新开始")
			if letters.stopped():
				letters.panel(g)
				return
			if not g.p.settings.get("lock",0):
				u.button("−",452,693,70,change.bind(-1),u.NAVY,35,68,"简单一点")
				u.button("＋",718,693,70,change.bind(1),u.NAVY,35,68,"试试下一档")
			u.panel(535,693,170,68,u.NAVY)
			meter=u.text("L%d   %d km/h"%[drive.level,abs(g.world.speed)*3.6],535,693,170,68,24)
			letters.panel(g)
			g.typing.invitation(g)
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
			var bike=g.world.car.biking
			var color=draft.bike.get("paint",1) if bike else draft.paint
			var gear=draft.bike if bike else draft.wardrobe
			u.panel(24,159,100,459,"0c223fe0",30)
			for i in 6:
				var c=g.world.car.COLORS[i]
				u.button("✓" if color==i else "",41,172+i*73,65,alter.bind("paint",i),c,31,64,"试试车漆")
			u.button("换轮毂",1057,194,177,alter.bind("rim",(int(gear.get("rim",0))+1)%4),u.WHITE)
			if bike:
				u.panel(531,28,400,76,u.NAVY,25)
				u.text("摩托车   ·   六色任选",531,28,400,76,26,u.SKY)
				u.button("换风挡",1057,281,177,alter.bind("screen",(int(gear.get("screen",1))+1)%3),u.WHITE,25,68)
				u.button("拆飞翼" if gear.get("wings",false) else "装飞翼",1057,376,177,alter.bind("wings",not gear.get("wings",false)),u.WHITE,25,68)
			else:
				u.button("换尾翼",1057,281,177,alter.bind("fin",(int(gear.get("fin",1))+1)%3),u.WHITE,25,68,"试试尾翼")
				u.button("伙伴装扮",1057,376,177,alter.bind("hat",(int(gear.get("hat",0))+1)%4),u.WHITE,24,68,"伙伴装扮")
			u.button("默认",32,687,144,alter.bind("default",0),u.WHITE)
			u.button("取消",194,687,144,g.open_garage,u.WHITE)
			if prior:u.button("撤销改装",357,687,181,undo,u.SKY)
			u.text("金币   %d"%g.p.coins,560,689,240,65,28,u.SUN)
			var paid=not bike and draft.paint>0 and not g.p.awards.has("paint"+str(int(draft.paint)))
			u.button("10 币装上" if paid else "装上",926,675,299,purchase,u.SUN,29,84)

func road_info():
	var trip=g.world.coast
	var i=trip.sector()
	stretch.text="第 %d 圈完成！"%(drive.lap) if trip.finish>0 else "%02d / 08    %s"%[i+1,trip.STOPS[i]]
	mileage.text="第 %d 圈    %.2f / %.2f 公里"%[floori(trip.distance/trip.length)+1,fposmod(trip.distance,trip.length)/1000.,trip.length/1000.]
	score.text="★  %d   ·   %d 米"%[trip.score,int(trip.distance)]

func reset():
	if letters.stopped():return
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

func halt():
	saved_speed=g.world.speed
	g.world.speed=0.
	g.world.driver.velocity=Vector3.ZERO
	drive.pulse=0.
	drive.nitro=0.
	g.voice.rev(0)
	if g.world.coast:
		for jet in g.world.coast.jets:jet.hide()
	g.world.car.rear.emission_energy_multiplier=2.8

func release_stop():
	g.world.speed=saved_speed
	saved_speed=0.
	if g.world.coast and drive.level<=3:drive.nitro=1.2
	elif drive.level==1:drive.pulse=1.44
	g.world.car.rear.emission_energy_multiplier=.65

func tick(dt):
	if g.mode=="robot":
		var car=g.world.car
		var prior_form=car.fraction
		car.morph(dt)
		if prior_form!=car.fraction and car.fraction==car.destination:
			if car.fraction==1.:gallery=true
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
		if letters.stopped():
			letters.tick(g,dt)
			return
		cooldown-=dt
		drive.step(dt)
		g.voice.rev(g.world.speed)
		meter.text="L%d   %d km/h"%[drive.level,abs(g.world.speed)*3.6]
		if g.world.coast:
			road_info()
		letters.tick(g,dt)
		letters.follow_car(g)
