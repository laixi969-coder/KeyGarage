extends RefCounted
# A closed centreline in metres drives the road, car, chase camera and map.
enum Route { SHORT, ISLAND, SNOW, NIGHT, CANYON }
const TITLES=["","环岛长途","雪山邮路","星夜花城","落日峡谷"]
const STOPS=[[],
	["灯塔海岸","枫叶山谷","彩虹新城","跨海大桥","红岩峡谷","星光隧道","雪松山顶","风车草原"],
	["雪松邮局","冰河吊桥","白桦山谷","极光长廊","雪人小镇","风车牧场","冰晶山顶","温泉山谷"],
	["月光新城","灯笼长街","星河大桥","萤火花园","流星隧道","夜市广场","花灯码头","月下花谷"],
	["丹霞起点","金索大桥","风蚀石门","热气球谷","逐日隧道","仙人掌坡","峡谷飞桥","落日弯道"]]
const DISTRICTS=[[],[0,1,2,3,4,5,6,7],[6,3,1,5,6,7,6,1],[2,1,3,7,5,2,3,1],[4,3,4,7,5,4,3,4]]
const HEIGHTS=[[],[3,8,21,6,6,17,18,42],[18,6,24,61,47,22,78,39],[8,17,5,8,31,12,6,19],[34,60,74,33,22,13,26,47]]
var route_id:int
var map_scale:float
var districts:Array=[]
var start_stop:int
var backward:bool
var origin_m:float

# Stamps identify the actual landmark. Sectors count from the selected start.
func stop_index(i):
	return posmod(start_stop+(-i if backward else i),8)

func stop_name():
	return STOPS[route_id][stop_index(sector())]

static func lead_id(route,bike):
	return "lead.%s.%d"%["bike" if bike else "car",route]

static func mark_id(route,index):
	return "post.%d.%d"%[route,index]

static func stamps(p,route):
	var total=0
	for i in 8:
		if p.awards.has(mark_id(route,i)):total+=1
	return total

func deliver(g):
	if not g.Rewards.earn(g.p,mark_id(route_id,stop_index(sector())),0):return
	if stamps(g.p,route_id)==8:g.Rewards.earn(g.p,"tour."+str(route_id))
	g.schedule_save()

const COLORS=["16dce4","ff9633","ff7caa","50bdff","ff7642","9e89ff","b6efff","99df50"]
const PICKS=40
const LIMIT=5.7
var path=Curve3D.new()
var length:float
var distance=0.
var lane=0.
var lateral=0.
var camera_lane=0.
var rotors=[]
var pickups:Node3D
var stars=[]
var challenge
var round_index=0
var score=0
var jets=[]
var clock=0.
var finish=0.
var map=PackedVector2Array()

func _init(route=Route.ISLAND,station=0,reverse=false):
	route_id=int(route)
	start_stop=station
	backward=reverse
	for i in 8:districts.append(DISTRICTS[route_id][stop_index(i)])
	path.bake_interval=1.5
	var heights=HEIGHTS[route_id]
	var radius=0.
	for i in 513:
		var a=TAU*(i%512)/512.
		var r=440+62*sin(4*a)+24*sin(7*a+.8)
		if route_id==Route.SNOW:r=593+118*sin(3*a)+44*sin(6*a+.7)
		if route_id==Route.NIGHT:r=685+125*cos(2*a)+48*sin(5*a+.25)
		radius=maxf(radius,r)
		var j=(i/64)%8
		var h=lerpf(heights[j],heights[(j+1)%8],smoothstep(0.,1.,(i%64)/64.))
		if route_id==Route.CANYON:
			# A high bridge and a low pass cross without sharing the same elevation.
			var t=a-3.*PI/8.
			var v=Vector3(560.*sin(t),h,-310.*sin(2.*t))
			radius=maxf(radius,v.length())
			path.add_point(v)
		else:path.add_point(Vector3(r*cos(a),h,-r*sin(a)))
	map_scale=70./radius
	length=path.get_baked_length()
	origin_m=(start_stop+int(backward))*length/8.
	for i in 161:map.append(point(position_at(i*length/160.)))

func point(p):
	return Vector2(85,85)+Vector2(p.x,p.z)*map_scale

func position_at(m):
	return path.sample_baked(fposmod(origin_m+(-m if backward else m),length))

func frame(m):
	var fwd=position_at(m+4)-position_at(m-4)
	return Transform3D(Basis.looking_at(fwd.normalized()),position_at(m))

func sector():
	return floori(fposmod(distance,length)*districts.size()/length)

func build(w):
	pickups=Node3D.new()
	w.scenery.add_child(pickups)
	preload("res://island.gd").new().build(w,self)
	w.driver.transform=frame(0)
	if not w.low:
		var flame=ShaderMaterial.new()
		flame.shader=preload("res://exhaust.gdshader")
		for i in 2:
			var jet=w.make(w.scenery,Vector3.ZERO,Vector3.ONE,"39dff4","ball")
			jet.material_override=flame
			jet.hide()
			jets.append(jet)

func recenter(w):
	lane=0.
	lateral=0.
	camera_lane=0.
	w.car.rotation.z=0.
	if w.car.biking:w.car.bike.rotation.z=0.
	w.driver.transform=frame(distance)
	w.traffic.move(w,0.)
	for jet in jets:jet.hide()
	camera(w,0.)

func advance(w,sim,dt,axis):
	var speed=w.speed
	var before=distance
	distance=maxf(0.,distance+speed*dt)
	if speed<0 and distance==0:w.speed=0.
	clock+=dt
	finish=maxf(0,finish-dt)
	var slip=sim.level==5 and sim.keys.down(KEY_SPACE) and speed>6
	var bike=w.car.biking
	# The tyres straighten faster than they turn in. Releasing the key near
	# a star should leave less than a metre of lateral travel, except in a drift.
	var response=11. if bike else 8.
	var grip=17. if bike else 12.
	if not axis:
		response=18. if bike else 14.
		grip=24. if bike else 18.
	sim.steer=move_toward(sim.steer,axis,dt*response)
	var sideways=-sim.steer*minf(9.6 if bike else 8.5,absf(speed)*.46)*signf(speed)
	lateral=lerpf(lateral,sideways,1.-exp(-dt*(4. if slip else grip)))
	var wanted=lane+lateral*dt
	# The convoy needs our previous lane to tell which side is occupied.
	var bounded=clampf(wanted,-LIMIT,LIMIT)
	lane=bounded if challenge else w.traffic.steer(self,bounded,speed)
	if lane!=wanted:lateral=0.
	if challenge and challenge.chase:challenge.chase.advance(w,dt)
	var transform=frame(distance).translated_local(Vector3.RIGHT*lane)
	var turn=-atan2(lateral,maxf(12.,absf(speed)))*signf(speed)
	var slide=sim.charge if not bike and not w.low else 0.
	w.driver.transform=transform.rotated_local(Vector3.UP,turn*(1.42 if slip else .74+.35*slide))
	w.car.rotation.z=0. if w.car.biking else lerpf(w.car.rotation.z,-turn*.19,1.-exp(-dt*7))
	w.car.rotation.x=sim.pitch
	var wheel=sim.steer*(.65-.47*slide)
	if bike:wheel*=smoothstep(0.,3.,absf(lateral))
	w.car.animate(dt,w.speed,wheel)
	w.traffic.move(w,dt)
	if not w.low:
		if districts[sector()] in [0,6,7]:
			for rotor in rotors:rotor.rotate_object_local(Vector3.BACK,dt*.63)
		for i in jets.size():
			jets[i].visible=speed>21 and (sim.nitro>0 or sim.burst>0 or (sim.level==5 and sim.keys.down(KEY_SHIFT)))
			if jets[i].visible:
				var plume=1.48+.12*sin(clock*20)+.56*smoothstep(0.,.25,sim.burst)
				jets[i].global_transform=w.car.exhaust(i,Vector3(.25,.25,plume))
	var lap=floori(distance/length)
	# Reversing across the line cannot refill stars or win another lap.
	if lap>sim.lap:
		sim.lap=lap
		finish=3.
		for i in stars.size():
			var mark=frame((i+.5)*length/PICKS)
			var offset=mark.affine_inverse()*stars[i].position
			stars[i].position=mark*Vector3(-offset.x,1.65,0)
			stars[i].show()
		sim.event.emit("coast")
	if challenge:
		camera(w,dt)
		return
	var stride=length/PICKS
	var index=floori(fposmod(distance,length)/stride)
	for i in [index,(index+1)%PICKS]:
		var star=stars[i]
		if not star.visible:continue
		# A missed star must never fill the chase camera on a bend.
		var gap=(i+.5)*stride-fposmod(distance,length)
		if gap< -stride:gap+=length
		star.scale=Vector3.ONE*lerpf(.001,.69,smoothstep(-.8,9.,gap))
		star.rotation.y=atan2(w.driver.basis.z.x,w.driver.basis.z.z)+.45*sin(clock*3.)
		if i==index and star.position.distance_to(w.driver.position+Vector3.UP*1.3)<2.55:
			star.hide()
			score+=1
			sim.nitro=.92
			sim.event.emit("pickup")
	var spacing=length/16.
	if speed>0 and fposmod(distance-spacing*.65,spacing)<distance-before:sim.nitro=1.25
	camera(w,dt)

func camera(w,dt):
	camera_lane=lerpf(camera_lane,lane,1.-exp(-dt*9)) if dt else lane
	var pose=frame(distance)
	var back=pose*Vector3(camera_lane,3.77 if w.car.biking else 3.14,8.32)
	w.cam.position=back
	w.cam.look_at(frame(distance+8)*Vector3(lane*.78,1.26 if w.car.biking else 1.04,0))
	w.cam.fov=51. if w.low else 50.+absf(w.speed)*.34
