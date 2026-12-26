extends RefCounted
# Racers run in the same unwrapped road coordinates as the rider. An
# opponent has its own pace even when the player brakes or changes gear.
const LENGTH=480.
const LEAD=[23.,54.,80.]
const PACE=[14.,14.75,15.5]
const CLEAR=5.2
const SEPARATION=3.32
const PASS=1.6
const LINES=[[-1,1,-1],[1,-1,1],[-1,-1,1],[1,1,-1],[-1,1,1],[1,-1,-1]]
var order=[0,1,2]
var sides:Array
var edges=[PASS,PASS,PASS]
var start:float
var elapsed=0.
var passed=0
var lead
var done=false
var won=false
var arrow=Node3D.new()
var finish=Node3D.new()
var distance:Label
var tip:Label
var remaining:Label
var last_gap=-1

func _init(w,marker):
	marker.add_child(arrow)
	marker.add_child(finish)
	for s in [-1,1]:
		var bar=w.make(arrow,Vector3(0,s*.34,0),Vector3(1.18,.35,.21),"ffb516")
		bar.rotation.z=-s*.69
		bar.material_override=w.mat("ffaf05",true)
		w.make(finish,Vector3(s*7.35,2.8,0),Vector3(.47,5.6,.57),"ffbc24")
		w.make(finish,Vector3(s*7.35,.56,0),Vector3(.88,1.12,.92),"152a52")
	w.make(finish,Vector3(0,5.65,0),Vector3(15.1,1.18,.51),"122447")
	for j in 30:
		w.make(finish,Vector3((j-14.5)*.5,5.4+(j%2)*.5,.27),Vector3(.5,.5,.05),"fcf8ef")

func begin(w,k):
	var trip=w.coast
	start=trip.distance
	elapsed=0.
	passed=0
	last_gap=-1
	done=false
	won=false
	sides=LINES[k%LINES.size()].duplicate()
	edges.fill(PASS)
	for i in 3:order[i]=(k+i)%3
	finish.transform=trip.frame(start+LENGTH)
	finish.hide()
	if lead:lead.begin(w,self,k)
	else:arrange(w)

func position(i):
	return start+LEAD[i]+elapsed*PACE[i]

func advance(w,dt):
	var trip=w.coast
	if done:return
	if w.speed>0 or elapsed>0:elapsed+=dt
	if lead:
		if elapsed>0.:lead.advance(w,dt,start)
		return
	for i in 3:
		var gap=position(i)-trip.distance
		if gap<=-CLEAR:continue
		if gap>=CLEAR:
			edges[i]=move_toward(edges[i],PASS,dt*4.)
			continue
		# On a return pass the player may already have switched lanes.
		# Choose the open side before the partner reappears, then keep it
		# until the rear bumpers clear, even if relative speed reverses.
		if i<passed:
			if trip.lane*sides[i]<0:sides[i]*=-1
			edges[i]=minf(PASS,absf(trip.lane))
		var side=sides[i]
		# Brake at the rear bumper until the indicated passing lane is
		# clear. Once alongside, prevent a cut-in until both cars clear.
		if gap>CLEAR-1. and side*trip.lane<PASS and w.speed>PACE[i]:
			trip.distance=position(i)-CLEAR
			w.speed=minf(w.speed,PACE[i])
		elif side*trip.lane<edges[i]:
			trip.lane=side*edges[i]
			trip.lateral=0.

func arrange(w):
	var trip=w.coast
	for i in 3:
		var car=w.traffic.cars[order[i]]
		var gap=position(i)-trip.distance
		var lane=-sides[i]*(SEPARATION-edges[i])
		car.transform=trip.frame(position(i)).translated_local(Vector3.RIGHT*lane).scaled_local(Vector3.ONE*.87)
		car.visible=gap> -CLEAR and gap<155.
		if i==passed:
			arrow.transform=trip.frame(position(i)).translated_local(Vector3(lane,3.45,0))
			if sides[i]<0:arrow.rotate_object_local(Vector3.UP,PI)
			arrow.visible=gap>3. and gap<125.
	if passed==3:arrow.hide()
	finish.visible=start+LENGTH-trip.distance<123.

func tick(g,dt):
	var w=g.world
	var trip=w.coast
	if done:
		if trip.distance>=start+LENGTH+9.:finish.hide()
		return
	if lead:
		lead.tick(g,self,dt)
		return
	var ahead=0
	while ahead<3 and trip.distance>=position(ahead)+CLEAR:ahead+=1
	var refresh=passed!=ahead
	if ahead>passed:g.voice.fx()
	passed=ahead
	arrange(w)
	var progress=trip.distance-start
	if progress>=LENGTH or position(2)>=start+LENGTH:
		done=true
		# At the line, compare the noses, not the rear-bumper clearance
		# used before changing lanes. A photo finish still counts.
		won=progress>=LENGTH and trip.distance>=position(2)
		if won:passed=3
		arrow.hide()
		if not won:finish.hide()
		w.traffic.hide()
		g.prompt="追上啦！" if won else "再试试，或换一组"
		if won:g.voice.fx()
		g.draw_ui()
		return
	if refresh:g.draw_ui()
	else:update(trip)

func update(trip):
	remaining.text="终点还剩 %d 米"%ceili(start+LENGTH-trip.distance)
	if passed==3:return
	var gap=maxi(0,ceili(position(passed)-trip.distance))
	if gap==last_gap:return
	last_gap=gap
	distance.text="%d 米"%gap if gap else "并排"
	tip.text="跟箭头换道超车" if gap>6 else "保持在箭头这一边"

func swap(g):
	if lead:
		lead.pad.queue_free()
		lead=null
	else:lead=preload("res://lead.gd").new()
	g.garage.drive.nitro=0.
	g.world.coast.challenge.start(g)

func panel(g):
	var u=g.ui
	var y=443 if done and lead else (395 if lead else 355)
	u.button("换我追" if lead else "换我领跑",32,y,203,swap.bind(g),u.SKY,23,60)
	if lead:
		lead.panel(g,self)
		return
	u.text("伙伴追逐赛",43,138,158,38,24,u.SUN)
	u.text("超车 %d / 3"%passed,197,138,110,38,20)
	for j in 3:u.panel(52+j*85,184,78,9,"77edbd" if j<passed else "445d7a",4)
	if done:
		u.text("追上啦！" if won else "下次再追",39,199,273,45,26,u.SUN)
		return
	if passed<3:
		u.text("←  左边" if sides[passed]<0 else "右边  →",42,202,154,56,34,u.SUN)
		distance=u.text("",195,202,111,56,24)
	else:u.text("领先啦！",40,202,271,56,32,"77edbd")
	tip=u.text("加速冲线",40,254,271,37,20,u.WHITE)
	remaining=u.text("",40,291,271,36,19,u.SKY)
	last_gap=-1
	update(g.world.coast)
