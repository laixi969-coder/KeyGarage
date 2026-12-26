extends RefCounted
# One temporary course per outing. Signed offsets, in metres from the centre,
# come from the same unwrapped road distance as the driver and chase camera.
const CARS=[[1,-1,-1,1,-1],[-1,1,-1,-1,1],[1,1,-1,1,-1],[-1,1,1,-1,1],[1,-1,1,1,-1],[-1,-1,1,-1,1]]
const GAPS=[[0,6,0,6,0],[0,12,6,0,12],[0,0,12,0,6],[0,9,15,3,12]]
const COUNT=5
var chase
var pattern=0
var bike:bool
var previous:int
var sides:Array[int]=[]
var gaps:Array[int]=[]
var results:Array[int]=[]
var best=0
var streak=0
var line:float
var marker=Node3D.new()
var previous_marker:Node3D
var crossed_at=0.
var cue:Label
var last_gap=-1

func _init(g,race):
	var w=g.world
	bike=w.car.biking
	previous=g.garage.letters.phase
	g.garage.letters.phase=g.garage.Letters.Phase.QUIET
	# Clear the course. In particular, an overtaking companion must never
	# reserve the requested lane. Leave earned stars and the convoy intact.
	w.traffic.hide()
	w.coast.pickups.hide()
	w.scenery.add_child(marker)
	if race:chase=preload("res://chase.gd").new(w,marker)
	elif bike:build_flag(w)
	else:build_gate(w)
	if not chase:
		previous_marker=marker.duplicate()
		previous_marker.hide()
		w.scenery.add_child(previous_marker)

func leave(g):
	var w=g.world
	w.traffic.show()
	w.coast.pickups.show()
	if previous_marker:previous_marker.queue_free()
	marker.queue_free()
	w.coast.challenge=null
	var letters=g.garage.letters
	letters.phase=previous
	letters.remaining=maxf(letters.remaining,3.)
	g.prompt=g.garage.guide()
	g.draw_ui()

func start(g,remix=true):
	var trip=g.world.coast
	if remix:
		pattern=trip.round_index
		trip.round_index+=1
	if remix and not chase:
		var k=pattern
		sides.clear()
		gaps.clear()
		for i in COUNT:
			# The bike weaves continuously. Car gates sometimes stay on
			# the same side to reward holding a line instead of zigzagging.
			sides.append((1 if (k+i)%2 else -1) if bike else CARS[k%CARS.size()][i])
			var rhythm=GAPS[trip.route_id-1][(i+k/2)%COUNT]
			gaps.append((54 if bike else 62)+rhythm)
	results.clear()
	streak=0
	best=0
	if chase:
		g.world.traffic.show()
		chase.begin(g.world,pattern)
	else:
		previous_marker.hide()
		place(trip)
	g.prompt=g.garage.guide()
	g.draw_ui()
	if not g.reminder:g.voice.say(g.prompt)

func place(trip):
	var i=results.size()
	line=trip.distance+gaps[i]
	last_gap=-1
	var side=sides[i]
	var offset=side*(.6 if bike else 3.6)
	marker.transform=trip.frame(line).translated_local(Vector3.RIGHT*offset)
	if bike and side<0:marker.rotate_object_local(Vector3.UP,PI)
	marker.show()

func tick(g,dt):
	if chase:
		chase.tick(g,dt)
		return
	if previous_marker.visible and g.world.coast.distance-crossed_at>=6.:previous_marker.hide()
	if results.size()==COUNT:return
	var w=g.world
	var trip=w.coast
	var i=results.size()
	var gap=line-trip.distance
	if gap>0:
		marker.visible=gap<125.
		var metres=ceili(gap)
		if metres!=last_gap:
			last_gap=metres
			cue.text="%d 米"%metres
		return
	# Advancing to a fresh line on the first crossing makes reverse/re-cross
	# and recentering incapable of scoring the same target twice.
	var x=trip.lane*sides[i]
	var hit=x>=1.6 if bike else absf(x-3.6)<=2.2
	streak=streak+1 if hit else 0
	best=maxi(best,streak)
	var bonus=streak>=2 if bike else (absf(x-3.6)<=1.25 and w.speed>=19.)
	results.append((2 if bonus else 1) if hit else 0)
	if hit:
		# Let the rear of the car clear the posts before they leave view.
		previous_marker.transform=marker.transform
		crossed_at=line
		previous_marker.show()
		g.voice.fx()
		if not bike:g.garage.drive.nitro=.8
	if results.size()==COUNT:
		marker.hide()
		g.prompt="再试试，或换一组"
	else:place(trip)
	g.draw_ui()

func panel(g):
	var u=g.ui
	var i=results.size()
	var done=chase.done if chase else i==COUNT
	var tint=u.SKY if bike and not chase else u.SUN
	var height=(250 if chase.lead else 210) if chase else 175
	u.panel(31,128,289,193 if done else height,"0a203af5",23,"ffffff55",4)
	if chase:chase.panel(g)
	else:targets(g,done)
	if done:
		u.button("再来一次",43,251,128,start.bind(g,false),u.WHITE,21,58)
		u.button("换一组",180,251,128,start.bind(g,true),tint,21,58)
	u.button("回到驾驶",1061,692,182,leave.bind(g),u.WHITE,24,68)

func targets(g,done):
	var u=g.ui
	var i=results.size()
	var title="摩托绕旗" if bike else "跑车冲门"
	var tint=u.SKY if bike else u.SUN
	var hits=i-results.count(0)
	u.text(title,47,138,119,38,24,tint)
	u.text("通过 %d / %d"%[hits,COUNT],173,138,129,38,21)
	for j in COUNT:
		var color="394f69"
		if j<i:color=[ "79879e","77edbd",tint ][results[j]]
		elif j==i:color=u.WHITE
		u.panel(52+j*51,184,44,9,color,4)
	if done:
		var result="最多连过 %d 面旗"%best if bike else "正中冲刺  %d 次"%results.count(2)
		u.text(result if hits else "用左右键试一试",39,199,273,45,24,tint)
	else:
		var side="←  左边" if sides[i]<0 else "右边  →"
		u.text(side,42,202,154,56,34,tint)
		cue=u.text("%d 米"%ceili(line-g.world.coast.distance),195,202,111,56,25)
		var tip="连续换边，绕过小旗" if bike else "对准门心，加速穿过"
		if i and results.back():
			if bike:tip="连过 %d 面旗！"%streak if streak>1 else "绕过啦，换一边"
			else:tip="正中冲刺！" if results.back()==2 else "穿过啦，获得加速"
		u.text(tip,40,254,271,37,20,u.WHITE)

# Enamel pylons with light strips and a raised chevron. Only one 3D
# landmark is needed at a time, even across laps and rematches.
func build_gate(w):
	var ink="192f54"
	for side in [-1,1]:
		var x=side*2.8
		w.make(marker,Vector3(x,.29,0),Vector3(.86,.6,1.1),ink)
		w.make(marker,Vector3(x,2.,0),Vector3(.55,3.5,.62),"ff6e20")
		w.make(marker,Vector3(x,2.,.32),Vector3(.23,3.2,.05),"ffed97").material_override=w.mat("ffc840",true)
		w.make(marker,Vector3(x,3.9,0),Vector3(.58,1.22,.62),"ffbc0e").rotation.z=side*.72
		for i in 2:
			w.make(marker,Vector3(side*(1.45+i*.51),4.35,.33),Vector3(.25,.5,.07),"fffbe6").rotation.z=-side*.44
	w.make(marker,Vector3(0,4.33,0),Vector3(5.1,.72,.62),ink)
	w.make(marker,Vector3(0,4.69,0),Vector3(5.12,.12,.65),"ffb11c")
	for side in [-1,1]:
		w.make(marker,Vector3(side*.34,4.33,.37),Vector3(.83,.24,.1),"fff2a1").rotation.z=-side*.55
		w.make(marker,Vector3(side*.82,.07,1.),Vector3(1.88,.05,.47),"ffc429").rotation.y=-side*.46

func build_flag(w):
	w.make(marker,Vector3(0,.14,0),Vector3(1.2,.32,1.6),"142946","disc")
	w.make(marker,Vector3(0,.72,0),Vector3(.41,1.12,1.04),"05cddd","disc")
	w.make(marker,Vector3(0,.78,0),Vector3(.6,.19,.76),"fafff3","disc")
	w.make(marker,Vector3(0,2.27,0),Vector3(.15,2.6,.15),"0d4165","disc")
	w.make(marker,Vector3(0,3.62,0),Vector3.ONE*.31,"ffbe26","ball")
	w.make(marker,Vector3(.79,2.75,0),Vector3(1.64,1.23,.14),"00c3d6")
	w.make(marker,Vector3(1.61,2.75,0),Vector3(.87,.87,.14),"00c3d6").rotation.z=PI/4.
	for sign_y in [-1,1]:
		w.make(marker,Vector3(1.01,2.75+sign_y*.21,0),Vector3(.64,.25,.18),"ffffff").rotation.z=-sign_y*.69
		w.make(marker,Vector3(2.4,.07,sign_y*.73),Vector3(1.78,.05,.43),"47eeee").rotation.y=sign_y*.93
