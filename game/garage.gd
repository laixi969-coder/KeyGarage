extends RefCounted
const ZONES=["garage","blocks","track","city","stunt","base"]
const NAMES=["超级车库","疯狂撞击场","极速赛道","探索城市","极限特技场","变形基地"]
const GUIDE=["随便按一个键","按住空格加速","按左右键转弯","方向键开车","空格漂移"]
var g
var u
var draft={}
var drive=preload("res://drive.gd").new()
var prior={}
const Coast=preload("res://coast.gd")
const Letters=preload("res://road_letters.gd")
var letters=Letters.new()
var cooldown=0.
var saved_speed=0.
var meter
var stretch
var road_caption=[]
var mileage
var score
const Display=preload("res://display.gd")
var preview=false
var map_focus=""
const Chart=preload("res://route_chart.gd")
const ROAD_INK=["","ffcf43","97e5ff","cfb6ff","ffac79"]
var choosing=0
var reverse_trip=false
var last_surprise=-1
var skill_hint:Label
var charge_bar:Control

func display(home=false):
	var canvas=Display.new()
	if home:u.place(canvas,65,197,548,343)
	else:u.place(canvas,0,0,1280,800)
	var driver=g.welcome.preview(g,"comet")
	var spec=outfit(driver if driver else g.db.fresh())
	if not spec.bike:spec.bike={"selected":false,"paint":5,"rim":2}
	canvas.present(spec,home,g.world.low)
	return canvas

func catalog():
	display()
	u.panel(24,23,300,64,u.NAVY,21)
	u.text(g.world.car.model_name()+"  ·  双形态",24,23,300,64,23,u.WHITE)
	u.button("回车库",41,713,182,g.open_garage,u.WHITE,25,63)
	u.button("改装",246,713,171,style,u.SKY,25,63)
	u.button("试装青柠套装" if g.world.car.biking else "试装金黄套装",909,713,313,style.bind(true),u.SUN,25,63)

func nameplate(x,y):
	var c=g.world.car
	u.panel(x,y,205,54,"0c223fee",20,"ffffff3d")
	u.panel(x+14,y+12,30,30,c.active_paint().albedo_color,15,"ffffffcc")
	u.text(c.model_name(),x+47,y,147,54,22)

func reverse_view():
	g.world.orbit=g.world.front_view() if cos(g.world.orbit)>0. else .32
	g.world.camera_step()
	g.draw_ui()

func setup(game):
	g=game
	u=g.ui
	drive.event.connect(on_event)

func allowed(z):
	return z=="garage" or not g.p.settings.get("off",[]).has(z)

func regions():
	choosing=0
	reverse_trip=false
	g.voice.stop()
	g.note=""
	map_focus=Coast.TITLES[1] if allowed("track") else "garage"
	g.show_mode("regions","想去哪里玩")

func map_choice(button,id,label):
	button.focus_entered.connect(func():
		map_focus=id
		u.hover_text=label
		u.delay=.35)
	if id==map_focus:button.grab_focus()

func pick_route(route):
	if not allowed("track"):return
	choosing=route
	map_focus=Coast.TITLES[route]
	g.show_mode("regions","选一站出发")

func flip_route():
	reverse_trip=not reverse_trip
	map_focus="direction"
	g.draw_ui()

func surprise():
	if not allowed("track"):return
	var choices=[]
	for id in (Coast.TITLES.size()-1)*8:
		if not g.p.awards.has(Coast.mark_id(1+id/8,id%8)):choices.append(id)
	if not choices:choices=range((Coast.TITLES.size()-1)*8)
	if choices.size()>1:choices.erase(last_surprise)
	last_surprise=choices.pick_random()
	select("track",1+last_surprise/8,last_surprise%8,randf()<.5)

func start_station(i):
	if choosing and g.mode=="regions":select("track",choosing,i,reverse_trip)

func station_menu(road):
	var ink=ROAD_INK[choosing]
	var chart=Chart.new(road,ink,false,reverse_trip)
	u.panel(100,245,415,416,"0b203a",29,"426181")
	u.place(chart,128,248,358,358)
	chart.depart.connect(start_station)
	var line="反向" if reverse_trip else "正向"
	u.text("%s    ·    %.2f 公里    ·    %d / 8 枚"%[line,road.length/1000.,Coast.stamps(g.p,choosing)],104,593,407,50,21,ink)
	for i in 8:
		var x=540+i%2*329
		var y=246+i/2*105
		var label=Coast.STOPS[choosing][i]
		var won=g.p.awards.has(Coast.mark_id(choosing,i))
		var b=u.button(label,x,y,308,start_station.bind(i),"24496e" if not won else "1d5e62",25,89)
		u.panel(x+18,y+22,45,45,ink,23)
		u.text(i+1,x+18,y+21,45,45,23,u.INK)
		u.text("✓" if won else "▶",x+246,y+20,48,48,24,u.SKY if won else u.WHITE)
		b.mouse_entered.connect(chart.highlight.bind(i))
		b.focus_entered.connect(chart.highlight.bind(i))
		map_choice(b,"station"+str(i),label)
	map_choice(u.button("返回地图",101,678,207,regions,u.WHITE,23,63),"back","返回地图")
	var direction="切换到正向" if reverse_trip else "切换到反向"
	map_choice(u.button(direction,324,678,220,flip_route,ink,23,63),"direction",direction)
	u.text("点地图上的数字，或按 1 到 8 出发",566,678,615,63,23,u.WHITE)

func start_challenge(race=false):
	var trip=g.world.coast
	if g.mode!="free" or not trip or trip.challenge or letters.phase not in [Letters.Phase.REST,Letters.Phase.QUIET]:return
	drive.clear_technique()
	trip.challenge=preload("res://road_challenge.gd").new(g,race)
	trip.challenge.start(g)

func guide():
	if g.world.coast and g.world.coast.challenge:
		if drive.level>=4:return "↑ 前进，左右转向"
		if g.world.coast.challenge.chase:
			return "空格加速，左右换道" if g.world.coast.challenge.chase.lead else "按住空格追上伙伴"
		return "左右键绕小旗" if g.world.car.biking else "左右键穿过门"
	if g.world.coast and drive.level<=3:return "左右转弯，空格加速"
	return GUIDE[drive.level-1]

func select(z,route=0,station=0,backward=false):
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
	g.world.enter(z,g.p,int(route) if z=="track" else 0,station,backward)
	if z=="base":
		g.show_mode("robot","按空格变身")
	else:
		drive.start(g.world,g.keys,int(g.p.settings.get("lock",0)) if g.p.settings.get("lock",0)>0 else int(g.p.get("level",1)))
		if g.world.coast:g.world.coast.round_index=int(g.p.visits[z])+int(route)-2
		letters=Letters.new()
		g.show_mode("free",guide())
		if g.typing.pending(g):g.typing.open(g,"free")
		elif g.p.checkpoint and letters.allowed(g):letters.present(g)

func on_event(key):
	if key!="bump":g.lesson.action(g.p,"drive."+key)
	if key=="pickup":
		if g.world.coast and (not letters.allowed(g) or letters.phase==Letters.Phase.QUIET):
			g.world.coast.deliver(g)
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
	drive.clear_technique()
	drive.level=clampi(drive.level+delta,1,5)
	g.p.level=drive.level
	g.keys.clear()
	g.schedule_save()
	g.show_mode("free",guide())

func select_vehicle(bike):
	if g.p.theme!="comet" or g.mode not in ["garage","review"]:return
	if g.p.get("bike",{}).get("selected",false)==bike:return
	if not g.p.has("bike"):g.p.bike={"paint":5,"rim":2}
	g.p.bike.selected=bike
	g.note=""
	prior={}
	g.voice.fx()
	if not g.save():return
	if g.mode=="review":
		# Only update the parked model. Keep the rest screen and clock intact.
		g.world.style(g.p)
		g.draw_ui()
	else:g.open_garage()

func outfit(profile=g.p):
	return {"paint":profile.paint,"wardrobe":profile.wardrobe.duplicate(),"bike":profile.get("bike",{}).duplicate()}

func style(preset=false):
	if g.mode not in ["garage","catalog"]:return
	preview=false
	draft=outfit()
	g.note=""
	if preset:
		if g.world.car.biking:draft.bike.merge({"paint":5,"rim":2,"screen":1,"wings":false},true)
		else:
			draft.paint=2
			draft.wardrobe.merge({"rim":2,"fin":0},true)
	g.world.car.park()
	g.world.style(draft)
	g.show_mode("style","试试新颜色")

func preview_form():
	preview=not preview
	var w=g.world
	if preview:
		w.car.reset_parts()
		w.car.pose(1.)
	else:w.car.park()
	w.orbit=2.92 if preview else w.front_view()
	w.camera_step()
	g.draw_ui()

func alter(k,value):
	g.note=""
	if k=="hat":draft.wardrobe.hat=value
	elif g.world.car.biking:
		if k=="default":draft.bike={"selected":true,"paint":5,"rim":2}
		else:draft.bike[k]=value
	elif k=="paint":draft.paint=value
	elif k=="default":
		if draft.wardrobe.get("rally",false):
			draft.paint=0
			draft.wardrobe.erase("rim")
			draft.wardrobe.erase("fin")
		else:
			draft.paint=2
			draft.wardrobe.merge({"rim":2,"fin":0},true)
	else:draft.wardrobe[k]=value
	var w=g.world
	w.car.park()
	w.style(draft)
	if preview:
		w.car.reset_parts()
		w.car.pose(1.)
		w.camera_step()
	g.draw_ui()

func apply_outfit(look):
	# Older saves can own their fitted paint without a separate purchase token.
	if g.p.paint and g.p.paint!=look.paint:
		g.Rewards.earn(g.p,"paint"+str(int(g.p.paint)),0)
	g.p.paint=look.paint
	g.p.wardrobe=look.wardrobe.duplicate()
	if look.bike:g.p.bike=look.bike.duplicate()
	if g.save():g.open_garage()

func paint_cost():
	if g.world.car.biking or draft.paint==g.p.paint or draft.paint in [0,2]:return 0
	return 0 if g.p.awards.has("paint"+str(int(draft.paint))) else 10

func purchase():
	if g.mode!="style":return
	var cost=paint_cost()
	if cost:
		if g.p.coins<cost:
			g.note="还差 %d 金币"%(cost-g.p.coins)
			g.draw_ui()
			return
		g.p.coins-=cost
		g.Rewards.earn(g.p,"paint"+str(int(draft.paint)),0)
	if draft!=outfit():prior=outfit()
	g.note=""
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
		g.prompt="按空格还原" if c.fraction==1. else ("按空格变身" if c.fraction==0. else "试试下一步")
	g.voice.fx()
	g.draw_ui()

func dashboard():
	if g.mode in ["garage","style","robot"] and not g.note:nameplate(952,39)
	match g.mode:
		"garage":
			u.button("车型图鉴",31,496,180,g.show_mode.bind("catalog"),u.SKY,24,68)
			u.button("看车头" if cos(g.world.orbit)>0. else "看车尾",31,581,180,reverse_view,u.WHITE,24,68)
		"regions":
			# Only map choices participate in native directional navigation.
			u.keyboard_controls=true
			u.panel(535,32,620,68,"0c223fee",22,"ffffff3d")
			u.text(g.reminder if g.reminder else "方向键选择　　空格或回车进入　　Esc 返回",535,32,620,68,22,u.SUN if g.reminder else u.WHITE)
			u.panel(57,132,1166,634,"082140f8",34,"8297aa")
			if allowed("track"):
				var selected
				for route in range(1,Coast.TITLES.size()):
					var x=93+(route-1)*278
					var ink=ROAD_INK[route]
					var title=Coast.TITLES[route]
					var road=Coast.new(route)
					var action=pick_route.bind(route) if choosing else select.bind("track",route)
					var active=not choosing or choosing==route
					var b=u.button(title+("" if choosing else "    ▶"),x,145,260,action,ink if active else "aec1d7",24,67,title)
					for state in ["normal","hover","pressed"]:b.get_theme_stylebox(state).content_margin_left=43
					map_choice(b,title,title)
					u.place(Chart.new(road,ink,true),x+4,147,62,62)
					if g.p.awards.has(Coast.lead_id(route,g.world.car.biking)):
						u.text("★",x+217,145,39,67,23,u.INK)
					for j in 8:
						var won=g.p.awards.has(Coast.mark_id(route,j))
						u.panel(x+15+j*29,220,24,10,ink if won else "385777",5)
					if choosing==route:selected=road
				if selected:
					station_menu(selected)
					return
				map_choice(u.button("选站出发",101,683,199,pick_route.bind(Coast.Route.CANYON),u.SKY,23,61),"choose","选站出发")
				map_choice(u.button("随机出发",314,683,190,surprise,u.SUN,23,61),"surprise","随机出发")
				u.text("答题集邮戳，选「只开车」捡星也能集章",513,683,484,61,19,u.WHITE)
			else:u.text("想去哪里玩",101,151,1079,72,30,u.SKY)
			map_choice(u.button("回车库",1005,683,174,g.open_garage,u.WHITE,23,61),"back","回车库")
			for i in 6:
				var z=ZONES[i]
				var x=101+i%3*368
				var y=242+int(i/3)*226
				var label=NAMES[i] if allowed(z) else "今天休息"
				map_choice(u.button("",x,y,343,select.bind(z),"214366",28,196,label),z,label)
				var badge=preload("res://zone_badge.gd").new(i,g.world.car)
				badge.position=Vector2(x+104,y+12)
				u.add_child(badge)
				u.text(label,x,y+114,343,53,30)
				if z=="base" and g.p.get("actions",[]).size()<3:u.text("先试试 A、S、D",x,y+161,343,28,18,u.SUN)
		"free":
			var trial=g.world.coast.challenge if g.world.coast else null
			if not trial and letters.phase in [Letters.Phase.REST,Letters.Phase.QUIET]:
				nameplate(31,128)
				if g.world.coast:
					var bike=g.world.car.biking
					u.button("摩托绕旗  ▶" if bike else "跑车冲门  ▶",31,195,205,start_challenge,u.SKY if bike else u.SUN,24,66)
					u.button("伙伴追逐赛  ▶",31,276,205,start_challenge.bind(true),u.WHITE,23,66)
			if g.world.zone in ["track","city"]:u.add_child(preload("res://minimap.gd").new(g.world))
			u.button("回车库",32,692,154,g.open_garage,u.WHITE,24,68,"回车库")
			if g.world.coast:
				if not letters.stopped():u.button("回正",204,692,122,reset,u.WHITE,24,68,"回到路中间")
				u.panel(523,28,400,76,u.NAVY,23)
				road_caption=[]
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
			if trial:trial.panel(g)
			else:
				if g.world.coast:
					u.panel(896,576,346,88,"0a2039ed",24,"ffffff47",4)
					skill_hint=u.text("",901,583,336,44,21)
					u.panel(921,635,296,9,"405671",5)
					charge_bar=u.panel(921,635,296,9,u.SKY,5)
					technique_hint()
				letters.panel(g)
				g.typing.invitation(g)
			if drive.level==5:u.text("Shift  加速",839,695,178,66,22)
		"robot":
			var c=g.world.car
			u.panel(36,146,159,66,"0b1f3ddd",19)
			for j in 5:
				u.panel(50+27*j,169,21,18,u.SUN if c.fraction>=c.STOPS[j+1] else "405975",6)
			for i in 6:
				var name=["还原" if c.destination==1. else "变身","下一步","上一步","常速" if c.slow else "慢动作","跳到末尾","再看一次"][i]
				u.button(name,27+i*175,696,164,robot.bind(["auto","step","back","slow","end","again"][i]),u.SUN if i==0 else u.WHITE,23,68,name)
			u.button("回库",1093,696,155,g.open_garage,u.SKY)
		"style":
			var bike=g.world.car.biking
			var color=g.world.car.paint_slot(draft)
			var gear=draft.bike if bike else draft.wardrobe
			u.panel(24,159,100,459,"0c223fe0",30)
			for i in 6:
				var c=g.world.car.swatch(draft,i)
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
			u.button("看车头" if cos(g.world.orbit)>0. else "看车尾",1057,470,177,reverse_view,u.SKY,24,68)
			u.button("看车辆" if preview else "看变形",1057,560,177,preview_form,u.SUN,24,68)
			u.button("默认",32,687,144,alter.bind("default",0),u.WHITE)
			u.button("取消",194,687,144,g.open_garage,u.WHITE)
			if prior:u.button("撤销改装",357,687,181,undo,u.SKY)
			u.text("金币   %d"%g.p.coins,560,689,240,65,28,u.SUN)
			var cost=paint_cost()
			u.button("%d 币装上"%cost if cost else "装上",926,675,299,purchase,u.SUN,29,84)

func technique_hint():
	var bike=g.world.car.biking
	var cue="压弯后往另一边转" if bike else "换道蓄力，满格松方向键"
	var fill=drive.charge
	if drive.burst>0.:
		cue="连弯冲刺！" if bike else "出弯冲刺！"
		fill=drive.burst/(1.25 if bike else 1.)
	elif drive.link:cue="←  向左压弯" if drive.link>0 else "向右压弯  →"
	elif drive.charge>=1.:cue="松开方向键！"
	elif not g.keys.down(KEY_SPACE if drive.level<=3 else KEY_UP) and not (drive.level>=4 and g.keys.down(KEY_W)):
		cue=("按住空格" if drive.level<=3 else "按住 ↑")+("，试试左右连弯" if bike else "，左右换道蓄力")
	if cue!=skill_hint.text:
		skill_hint.text=cue
		skill_hint.add_theme_color_override("font_color",Color(u.SUN if drive.link or drive.burst>0. or drive.charge>=1. else u.WHITE))
	charge_bar.visible=fill>0.
	charge_bar.size.x=296.*fill

func road_info():
	var trip=g.world.coast
	if trip.challenge and trip.challenge.chase:
		var race=trip.challenge.chase
		stretch.text=Coast.TITLES[trip.route_id]+"   ·   "+trip.stop_name()
		mileage.text=("领跑赛" if race.lead else "伙伴追逐赛")+"    ·    全程 %d 米"%race.LENGTH
		score.text="冲线结束" if race.done else "终点   %d 米"%maxi(0,ceili(race.start+race.LENGTH-trip.distance))
		return
	var i=trip.stop_index(trip.sector())
	var key=[i,drive.lap,trip.finish>0,g.p.awards.size()]
	if key!=road_caption:
		road_caption=key
		var stamp="✓" if g.p.awards.has(Coast.mark_id(trip.route_id,i)) else ""
		var index="反向" if trip.backward else "%02d"%(i+1)
		stretch.text="第 %d 圈完成！"%(drive.lap) if trip.finish>0 else "%s   %s %s   ·   邮戳 %d/8"%[index,trip.stop_name(),stamp,Coast.stamps(g.p,trip.route_id)]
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
	g.world.enter(g.world.zone,g.p)
	drive.start(g.world,g.keys,drive.level)
	g.keys.clear()
	g.draw_ui()

func halt():
	drive.clear_technique()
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
		var arrived=prior_form!=car.fraction and car.fraction==car.destination
		if arrived:
			g.prompt="按空格还原" if car.fraction==1. else ("按空格变身" if car.fraction==0. else "试试下一步")
		var refresh=arrived
		for point in car.STOPS:
			if (prior_form>=point)!=(car.fraction>=point):refresh=true
			if (prior_form<point and car.fraction>=point) or (prior_form>point and car.fraction<=point):
				g.voice.clack(point)
		if car.fraction==1. and g.Rewards.earn(g.p,"robot"):
			g.save()
			g.note="变形勋章"
			refresh=true
		if refresh:g.draw_ui()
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
			if g.world.coast.challenge:g.world.coast.challenge.tick(g,dt)
			elif g.mode=="free" and not g.paused and is_instance_valid(skill_hint):technique_hint()
		letters.tick(g,dt)
		letters.follow_car(g)
