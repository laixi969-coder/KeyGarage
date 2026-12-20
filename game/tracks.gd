extends RefCounted
const GOLD="ffbf29"
const TAR="364564"
const MILK="eaf9ff"
const NAVY="172b49"
var w
var root
var ghost
var star
var ramps=[]
var finish=false
var drift=[]
var boost=[]
var vfx=[]
var ring_clock=0.
var loop_view=0.
const LOOP_Z=-36.
const RADIUS=8.1

static func loop_point(angle):
	return Vector3(0,.08+RADIUS*(1.-cos(angle)),LOOP_Z-RADIUS*sin(angle))

static func bridge(z):
	return 3.6*(1.-smoothstep(3.,15.,abs(z-28.)))


func build(world):
	w=world
	root=w.scenery
	w.solid(Vector3(0,-.3,0),Vector3(166,.6,166),"54b584")
	match w.zone:
		"track":circuit()
		"city":city()
		"stunt":stunt()
	for i in 32:
		var a=TAU*i/32
		var b=Vector3(63*sin(a),0,63*cos(a))
		w.make(root,b+Vector3.UP,Vector3(1.3,3.84,1.3),"6a4332")
		w.make(root,b+Vector3.UP*3,Vector3(3.9,4+i%3,3.9),"0d997c","ball")
	star=Node3D.new()
	root.add_child(star)
	star.position={"track":Vector3(-56,1.78,0),"city":Vector3(28,1.78,-30),"stunt":Vector3(0,3.7,-18)}[w.zone]
	for i in 5:
		var b=w.make(star,Vector3.ZERO,Vector3(.49,2.4,.48),GOLD)
		b.rotation.z=TAU*i/5
	w.make(star,Vector3.ZERO,Vector3(1.66,1.66,.8),GOLD,"ball")
	for i in 2:
		var jet=w.make(root,Vector3.ZERO,Vector3(.156,.156,1.77),"51e9ff","ball")
		jet.material_override=w.mat("37ddff",true)
		jet.hide()
		boost.append(jet)

func piece(angle,r,height,size,tint):
	var obj=w.make(root,Vector3(cos(angle)*r-28,height,-sin(angle)*r),size,tint)
	obj.rotation.y=angle
	return obj

func circuit():
	for i in 80:
		var a=TAU*i/80.
		piece(a,28,.008,Vector3(15,.015,2.86),TAR)
		for r in [21,35]:
			piece(a,r,.041,Vector3(.692,.067,r*.08),"ff6143" if i%2 else MILK)
		if i%2==0:piece(a,28,.028,Vector3(.15,.02,1.32),MILK)
		if i%5==0:
			piece(a,37,1.9,Vector3(.27,3.8,.25),NAVY)
			piece(a,37,3.41,Vector3(.29,1.14,1.89),GOLD)
		if i%20 in [14,15]:
			piece(a,28,.046,Vector3(12,.05,1.79),"0adcd3")
			for s in [-1,1]:piece(a,28+s*1.48,.09,Vector3(3.34,.05,.45),MILK).rotate_y(s*-.38)
	for j in range(24):
		for row in 2:
			w.make(root,Vector3((j-11.5)*.546,.05,-4-row*.55),Vector3(.55,.04,.55),NAVY if (j+row)%2 else MILK)
	for x in [-10.5,4.9]:
		w.solid(Vector3(x,2.5,-13),Vector3(.83,5,.88),GOLD)
	w.make(root,Vector3(-2.8,5,-13),Vector3(16.6,1.36,.85),NAVY)
	var flag=Label3D.new()
	flag.position=Vector3(-2.8,5,-12.53)
	flag.text="K 7    •    S P R I N T"
	flag.font_size=80
	flag.pixel_size=.014
	root.add_child(flag)
	ghost=preload("res://vehicle.gd").new()
	ghost.paint.albedo_color=Color("02bad8")
	root.add_child(ghost)
	w.make(root,Vector3(-28,0,0),Vector3(36,.18,36),"37becb","disc")
	w.make(root,Vector3(-28,2,0),Vector3(9,4,15),MILK,"disc")
	w.make(root,Vector3(-28,6,0),Vector3(4,6,4),GOLD,"disc")
	w.make(root,Vector3(-28,10,0),Vector3(7,7,7),GOLD,"ball")

func city():
	for i in [-56,-28,0,28,56]:
		w.make(root,Vector3(i,.01,0),Vector3(15,.016,142),TAR)
		w.make(root,Vector3(0,.025,i),Vector3(142,.014,15),TAR)
		for j in range(-66,67,6):
			if abs(j)%28 in range(7,22):
				w.make(root,Vector3(i,.028,j),Vector3(.17,.016,3),MILK)
				w.make(root,Vector3(j,.043,i),Vector3(3,.015,.17),MILK)
	for x in [-42,-14,14,42]:
		for z in [-42,-14,14,42]:
			var n=int(abs(x*3+z*7+3*x*z))%13
			var h=6+n
			var color=["ffa842","0db9c8","ed655b","5f7bef","a886dd"][n%5]
			w.solid(Vector3(x,h/2.,z),Vector3(11,h,11),color)
			for k in range(3,h,3):
				w.make(root,Vector3(x,k,z),Vector3(11.23,1.57,11.23),"26466c")
				w.make(root,Vector3(x,k-.84,z),Vector3(11.5,.17,11.5),MILK)
			w.make(root,Vector3(x,h+.24,z),Vector3(11.74,.48,11.74),MILK)
			w.make(root,Vector3(x,h+1,z),Vector3(3,1.65,2),"809ab1")
	for s in [-1,1]:
		w.solid(Vector3(s*6.4,2.8,-14),Vector3(1.2,5.6,13),NAVY)
		for z in range(-20,-7,3):
			w.make(root,Vector3(s*5.74,3,z),Vector3(.127,4,.14),"57f4fc")
	w.make(root,Vector3(0,5.44,-14),Vector3(14,1,13),GOLD)
	for s in [-1,1]:
		w.make(root,Vector3(s*2.96,.052,-42),Vector3(.24,.018,9),MILK)
		for z in [23,33]:
			w.solid(Vector3(s*6.48,6.,z),Vector3(.78,12.,.83),"ce4945")
			w.make(root,Vector3(s*6.48,12,z),Vector3(.96,.29,1.1),MILK)
			for j in range(4):
				var cable=w.make(root,Vector3(s*6.48,7.9-j*.48,z+sign(z-28)*(1.8+j*1.01)),Vector3(.119,8.48+j*1.82,.131),MILK)
				cable.rotation.x=-sign(z-28)*(.44+.132*j)
	for j in 40:
		var z=13+j*.75
		var next=bridge(z+.75)
		var y=bridge(z)
		var step=Node3D.new()
		root.add_child(step)
		step.position=Vector3(0,.075+(y+next)*.5,z+.375)
		step.rotation.x=-atan2(next-y,.75)
		w.make(step,Vector3(0,-.127,0),Vector3(12.7,.255,.96),TAR)
		for side in [-1,1]:
			w.make(step,Vector3(side*6,.321,0),Vector3(.29,.71,.87),"e75542" if j%6<3 else MILK)
			w.make(step,Vector3(side*4.91,.013,0),Vector3(.15,.027,.85),GOLD)
	w.make(root,Vector3(0,.05,-42),Vector3(5.9,.018,9),"16adcb")
	w.make(root,Vector3(0,.071,-42),Vector3(3,.033,3),GOLD,"disc")
	

func stunt():
	w.make(root,Vector3.ZERO,Vector3(92,.018,126),TAR)
	for i in range(-4,5):
		w.make(root,Vector3(i*10,.016,0),Vector3(.12,.012,120),"6d84ac")
		w.make(root,Vector3(0,.016,i*10),Vector3(90,.013,.13),"6d84ac")
	for x in [-23,0,23]:
		var z=-13 if x==0 else -23
		var height=3.4 if x==0 else 6.8
		ramps.append([x,z,height])
		for j in 22:
			var u=j/21.
			var h=height*u*u
			w.make(root,Vector3(x,h-.096,z+10-j*.5),Vector3(11,.27,.635),GOLD if j%5==0 else "e34d2d").rotation.x=atan(2*height*u/10.5)
			for side in [-1,1]:w.make(root,Vector3(x+side*5.43,h/2,z+10-j*.5),Vector3(.24,h+.32,.51),MILK if j%6<3 else "23cfea")
		if x==0:continue
		for j in 28:
			var a=TAU*j/28.
			w.make(root,Vector3(x+cos(a)*6,height+2+sin(a)*6,z-9),Vector3(1.42,.65,1.5),GOLD if j%2 else MILK).rotation.z=a+PI/2

	for j in 80:
		var a=(j+.5)*TAU/80.
		var pivot=Node3D.new()
		root.add_child(pivot)
		pivot.position=loop_point(a)
		pivot.rotation.x=a
		w.make(pivot,Vector3(0,-.174,0),Vector3(9.8,.344,.684),NAVY if j%10 else "da4430")
		if j%5==0:
			for s in [-1,1]:
				w.make(pivot,Vector3(s*.964,-.362,0),Vector3(2.34,.055,.284),GOLD).rotation.y=s*.35
		for side in [-1,1]:
			w.make(pivot,Vector3(side*4.65,.113,0),Vector3(.39,.597,.691),GOLD if j%8<4 else MILK)
			w.make(pivot,Vector3(side*3.96,.019,0),Vector3(.148,.038,.682),"50fff6")

func animate(dt,jet,slip):
	ring_clock+=dt
	if ghost:
		var a=ring_clock*.476+.394
		ghost.position=Vector3(31*cos(a)-28,0,-31*sin(a))
		ghost.rotation.y=a
		ghost.animate(dt,15)
	star.rotate_y(dt*1.6)
	for i in 2:
		boost[i].visible=jet and not w.low
		boost[i].transform=w.driver.transform.translated_local(Vector3(-.77+i*1.54,.38,2.96)).scaled_local(Vector3(.156,.156,1.77))
		if slip and not w.low and Engine.get_physics_frames()%2==0:
			var mark=drift.pop_front() if drift.size()>=64 else w.make(root,Vector3.ZERO,Vector3(.23,.014,1.39),"182d47")
			mark.transform=w.driver.transform.translated_local(Vector3(-.99+i*1.98,.118,1.35)).scaled_local(Vector3(.23,.014,1.39))
			drift.append(mark)
