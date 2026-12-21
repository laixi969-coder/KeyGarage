extends Node3D
# Companions only have visual meshes. They cannot block a lane or hit the driver.
const Vehicle=preload("res://vehicle.gd")
const LANES=[-4.25,4.25,0.]
const GAPS=[10.,14.,24.]
const BODIES=preload("res://assets/comet/convoy.glb")
const HEADROOM=[2.25,2.02,1.53]
var cars=[]
var travel=0.
var streets=Curve3D.new()
var lead=0.

func build(w):
	var palette=["00c9ed","ff6738","b870ff","fbd735"]
	# Leave the player's colour to the player.
	var paint=w.car.active_paint().albedo_color
	for tint in palette.duplicate():
		if absf(wrapf(paint.h-Color(tint).h,-.5,.5))<.068:
			palette.erase(tint)
			break
	for i in 3:
		var car=Vehicle.new()
		add_child(car)
		cars.append(car)
		car.enter_zone(w.zone)
		car.paint.albedo_color=Color(palette[i])
		car.rims.albedo_color=Color(["cce7ff","444161","ffc75d"][i])
		if i<2:
			# The wheelbase is shared, so the same hubs can spin under either body.
			var shell=BODIES.instantiate()
			car.add_child(shell)
			shell.get_node("Camper").visible=i==0
			shell.get_node("Rover").visible=i==1
			car.trim(shell)
			car.swap(shell,"Glass",car.glazing)
			car.swap(shell,"Paint",car.paint)
			car.swap(shell,"Ruby",car.rear)
			car.body.hide()
		else:
			car.parts.Spoiler.scale.x=1.18
	if w.zone=="city":
		# A rounded loop through the underpass and three adjoining streets.
		for i in 4:
			var a=-i*PI/2.
			var centre=Vector3(-14,.046,-14)+Vector3(10,0,-10).rotated(Vector3.UP,-a)
			for j in 13:
				streets.add_point(centre+Vector3.RIGHT.rotated(Vector3.UP,-a+j*PI/24.)*7.)
		streets.add_point(streets.get_point_position(0))
	move(w,0.)

func move(w,dt):
	travel+=dt
	if w.coast:
		# Stay on the same continuous road as the child. Allow braking and
		# reversing without pulling the other cars backwards along the road.
		lead=maxf(lead,w.coast.distance)
	for i in cars.size():
		var car=cars[i]
		var speed=0.
		var pose=Transform3D.IDENTITY
		if w.coast:
			var phase=lead*.023+i*2.2
			pose=w.coast.frame(lead+GAPS[i]+2.6*sin(phase)).translated_local(Vector3.RIGHT*LANES[i])
			if w.coast.distance>=lead:speed=maxf(0.,w.speed)*(1.+.0598*cos(phase))
		elif w.zone=="track":
			var r=[31.3,24.7,31.3][i]
			speed=[15.,12.8,15.][i]
			var a=travel*speed/r+[.39,.75,3.53][i]
			pose=Transform3D(Basis(Vector3.UP,a),Vector3(r*cos(a)-28,.025,-r*sin(a)))
		else:
			speed=8.
			var length=streets.get_baked_length()
			var m=travel*speed+length*i/3.-14.
			var front=streets.sample_baked(fposmod(m+1.,length))
			var back=streets.sample_baked(fposmod(m-1.,length))
			pose=Transform3D(Basis.looking_at((front-back).normalized()),streets.sample_baked(fposmod(m,length)))
		car.transform=pose.scaled_local(Vector3.ONE*.87)
		car.visible=w.coast!=null or car.position.distance_squared_to(w.driver.position)>16.
		if car.visible:car.animate(dt,speed/.87)
