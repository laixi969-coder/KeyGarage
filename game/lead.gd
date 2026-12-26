extends RefCounted
# The returning leg of a chase. The player changes lanes to collect boosts.
# The pursuer keeps an outside lane. Its clock never depends on player input.
const STRIPS=6
const REQUIRED=4
const PATTERNS=[
	[1,-1,1,-1,-1,1],[-1,1,-1,1,1,-1],
	[1,1,-1,-1,1,-1],[-1,-1,1,1,-1,1],
	[1,-1,-1,1,-1,1],[-1,1,1,-1,1,-1]]
# Distances along the original road, independent of lap boundaries.
const MARKS=[[],[60,130,200,270,340,410],[60,139,201,277,339,410],[60,122,202,271,350,410],[60,135,197,265,346,410]]
const TINT=["","ffb921","ff6471","3cead4","56edff"]
var pad=Node3D.new()
var lanes:Array
var metres:Array
var pace=0.
var rival=0.
var rail:float
var results:Array[bool]=[]
var delta:Label
var prompt:Label
var tip:Label
var player:Control
var buddy:Control
var feedback=0.
var earned=false

func begin(w,race,k):
	var trip=w.coast
	lanes=PATTERNS[k%PATTERNS.size()]
	metres=MARKS[trip.route_id]
	pace=clampf(w.speed,0.,24.5)
	rival=trip.distance-3.5
	rail=-6.15 if trip.lane>0 else 6.15
	results.clear()
	feedback=0.
	earned=false
	if not pad.get_parent():
		race.finish.get_parent().add_child(pad)
		build(w,TINT[trip.route_id])
	race.arrow.hide()
	place(trip,race)
	arrange(w,race)

func build(w,color):
	var ink="0a344e"
	for side in [-1,1]:
		# Edge beacons keep the strip legible at shallow camera angles.
		for z in [-2.5,2.5]:
			var x=side*2.02
			w.make(pad,Vector3(x,.26,z),Vector3(.34,.55,.38),ink)
			w.make(pad,Vector3(x,.55,z),Vector3(.37,.22,.41),color).material_override=w.mat(color,true)
		w.make(pad,Vector3(side*2,.079,0),Vector3(.13,.06,5.7),color)
		for z in [-1.8,0.,1.8]:
			var stripe=w.make(pad,Vector3(side*.86,.10,z),Vector3(1.92,.055,.53),color)
			stripe.rotation.y=-side*.46
			stripe.material_override=w.mat(color,true)

func place(trip,race):
	var i=results.size()
	if i==STRIPS:
		pad.hide()
		return
	pad.transform=trip.frame(race.start+metres[i]).translated_local(Vector3.RIGHT*3.42*lanes[i])
	pad.show()

func advance(w,dt,start):
	var trip=w.coast
	# A short opening sprint puts the partner alongside. Four boosts
	# can catch them in the slower unassisted gear on the final straight.
	var target=24.5 if rival-start<150. else 23.
	pace=move_toward(pace,target,dt*(13.5-pace*.187))
	rival+=pace*dt
	# Reserve the passing lane smoothly before drawing level. The strip
	# on that side remains reachable even with the widest car.
	var near=1.-smoothstep(7.,18.,absf(rival-trip.distance))
	var limit=lerpf(trip.LIMIT,3.25,near)
	if trip.lane*signf(rail)>limit:
		trip.lane=signf(rail)*limit
		trip.lateral=0.

func arrange(w,race):
	var trip=w.coast
	for i in 2:w.traffic.cars[race.order[i]].hide()
	var car=w.traffic.cars[race.order.back()]
	car.visible=rival-trip.distance> -7. and rival-trip.distance<145.
	car.transform=trip.frame(rival).translated_local(Vector3.RIGHT*rail).scaled_local(Vector3.ONE*.82)
	race.finish.visible=race.start+race.LENGTH-trip.distance<123.

func tick(g,race,dt):
	var w=g.world
	var trip=w.coast
	var progress=trip.distance-race.start
	arrange(w,race)
	feedback=maxf(0.,feedback-dt)
	var i=results.size()
	if i<STRIPS:
		var gap=metres[i]-progress
		pad.visible=gap<132.
		if gap<=0.:
			var hit=trip.lane*lanes[i]>=1.6
			results.append(hit)
			if hit:
				g.garage.drive.nitro=1.88
				g.voice.fx()
			feedback=.94
			place(trip,race)
			g.draw_ui()
	if progress>=race.LENGTH or rival>=race.start+race.LENGTH:
		race.done=true
		race.won=trip.distance>=rival and results.count(true)>=REQUIRED
		pad.hide()
		w.traffic.hide()
		if progress<race.LENGTH:race.finish.hide()
		if race.won:
			g.voice.chime()
			if results.count(true)==STRIPS:
				earned=g.Rewards.earn(g.p,trip.lead_id(trip.route_id,w.car.biking),0)
				if earned:g.schedule_save()
		g.prompt=("满星领跑！" if results.count(true)==STRIPS else "领跑成功！") if race.won else "再试试，或换一组"
		g.draw_ui()
		return
	update(g,race)

func update(g,race):
	var trip=g.world.coast
	var diff=trip.distance-rival
	var i=results.size()
	var gap=metres[i]-(trip.distance-race.start) if i<STRIPS else race.start+race.LENGTH-trip.distance
	var metres_apart=roundi(absf(diff))
	delta.text="并排" if not metres_apart else ("领先 " if diff>0 else "落后 ")+str(metres_apart)+" 米"
	delta.add_theme_color_override("font_color",Color(g.ui.SUN if not metres_apart else ("79f2bd" if diff>0 else "ffab93")))
	prompt.text="%d 米"%maxi(0,ceili(gap))
	if feedback>0 and i:
		tip.text="加速啦！" if results.back() else "瞄准下一块" if i<STRIPS else "加油，冲线！"
	else:tip.text="踩中 4 块，先到终点" if i<STRIPS else "冲向终点！"
	player.position.x=49.+clampf((trip.distance-race.start)/race.LENGTH,0.,1.)*234.
	buddy.position.x=49.+clampf((rival-race.start)/race.LENGTH,0.,1.)*234.

func panel(g,race):
	var u=g.ui
	var hits=results.count(true)
	u.text("领跑赛",43,137,107,39,24,u.SUN)
	u.text("加速带 %d / 6"%hits,149,137,161,39,21)
	for j in STRIPS:
		var shade=("76e9bc" if results[j] else "808c9f") if j<results.size() else ("ffffff" if j==results.size() else "405674")
		u.panel(50+j*43,184,37,8,shade,4)
	if race.done:
		u.text("领跑成功！" if race.won else "再试一趟",39,197,273,47,26,u.SUN)
		var total=0
		for route in range(1,g.world.coast.TITLES.size()):
			if g.p.awards.has(g.world.coast.lead_id(route,g.world.car.biking)):total+=1
		u.panel(31,334,289,88,"0a203af5",22)
		u.text("满星  %d / %d"%[total,g.world.coast.TITLES.size()-1],40,340,271,36,23,"78ecca")
		var line="试试六块全中拿满星"
		if not race.won:line="踩中四块才能赢哦" if hits<REQUIRED else "再快一点，抢先冲线"
		elif hits==STRIPS:line="点亮了这条路！" if earned else "六块全中，守住满星！"
		u.text(line,39,373,273,38,19,u.WHITE)
		return
	var i=results.size()
	var direction="终点" if i==STRIPS else ("←  左边" if lanes[i]<0 else "右边  →")
	u.text(direction,40,197,160,58,33,u.SKY)
	prompt=u.text("",195,198,114,55,24)
	tip=u.text("",39,250,273,36,21)
	u.panel(55,301,235,5,"5b7286",3)
	u.panel(55,315,235,5,"5b7286",3)
	player=u.panel(49,295,16,16,u.SUN,8)
	buddy=u.panel(49,309,16,16,u.SKY,8)
	delta=u.text("",39,329,273,38,22)
	update(g,race)
