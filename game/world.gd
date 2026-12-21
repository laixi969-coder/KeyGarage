extends Node3D

var car = preload("res://vehicle.gd").new()
var driver = CharacterBody3D.new()
var hull
var cam = Camera3D.new()
var scenery = Node3D.new()
var props = []
var bricks: Array[MeshInstance3D] = []
var spawn_points: Array[Vector3] = []
var sparks: CPUParticles3D
var zone := ""
var orbit := 2.42
var zoom := 7.95
var mats = {}
var geometry={}
var target = Label3D.new()
var speed := 0.0
var impact := false
var auto_run := false
var low := false
var road
var coast
var traffic
var elapsed := 0.0
var sky=ProceduralSkyMaterial.new()
var daylight=Sky.new()
var seaside=Sky.new()
var bay=Sky.new()
var sun=DirectionalLight3D.new()
var yaw=0.
var rigs=[]
var backdrop=preload("res://landmarks.gd").new()
signal hit

func _ready():
	add_child(scenery)
	add_child(driver)
	driver.add_child(car)
	driver.collision_layer=4
	driver.collision_mask=1
	hull=shape(driver,Vector3(2.03,1.19,4.29),Vector3(0,.63,0))
	add_child(cam)
	cam.fov=33
	var env = Environment.new()
	sky.sky_top_color=Color("2378dd")
	sky.sky_horizon_color=Color("86caf6")
	sky.ground_horizon_color=Color("a5d9f6")
	sky.ground_bottom_color=Color("526884")
	sky.sky_curve=.23
	daylight.sky_material=sky
	var panorama=ShaderMaterial.new()
	panorama.shader=preload("res://riviera.gdshader")
	panorama.set_shader_parameter("vista",preload("res://assets/comet/riviera.png"))
	seaside.sky_material=panorama
	bay.sky_material=panorama.duplicate()
	bay.sky_material.set_shader_parameter("horizon",.41)
	bay.sky_material.set_shader_parameter("vertical",.63)
	env.sky=daylight
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.85
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.88
	cam.environment=env
	add_child(sun)
	sun.shadow_blur=1.
	sun.rotation_degrees=Vector3(-48,34,0)
	sun.shadow_enabled=not low
	sun.light_color=Color("ffe4c2")
	sun.light_energy=1.57
	sun.light_angular_distance=1.25
	sun.directional_shadow_max_distance=65
	var rim=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees=Vector3(-31,-147,0)
	rim.light_color=Color("acdcff")
	rim.light_energy=.86
	add_child(target)
	target.font_size=176
	target.outline_size=36
	target.modulate=Color("ffe137")
	target.outline_modulate=Color("122845")
	target.pixel_size=.012
	target.position=Vector3(0,2.14,-11.32)
	target.visible=false

func mat(hex,shine=false):
	var key=hex+("+" if shine else "")
	if not mats.has(key):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.roughness=.63
		mats[key]=m
	if shine:
		mats[key].emission_enabled=true
		mats[key].emission=Color(hex)
		mats[key].emission_energy_multiplier=1.6
	return mats[key]

func shape(parent,dims,at=Vector3.ZERO,ball=false):
	var c=CollisionShape3D.new()
	c.shape=SphereShape3D.new() if ball else BoxShape3D.new()
	if ball: c.shape.radius=dims.x/2
	else: c.shape.size=dims
	c.position=at
	parent.add_child(c)
	return c

func make(parent,pos,dims,hex,kind="box"):
	var m=MeshInstance3D.new()
	# Geometry is immutable. Reuse one sphere and one unit box across all districts.
	var key=Vector3(dims.x,1,dims.z) if kind=="disc" else kind
	if not geometry.has(key):
		match kind:
			"ball":
				var sphere=SphereMesh.new()
				sphere.radial_segments=20
				sphere.rings=10
				geometry[key]=sphere
			"disc":
				var disc=CylinderMesh.new()
				disc.height=1.
				disc.top_radius=dims.x*.5
				disc.bottom_radius=dims.z*.5
				geometry[key]=disc
			_:geometry[key]=BoxMesh.new()
	m.mesh=geometry[key]
	m.scale=Vector3(1,dims.y,1) if kind=="disc" else dims
	m.material_override=mat(hex)
	m.position=pos
	parent.add_child(m)
	return m

func solid(pos,dims,color):
	var block=StaticBody3D.new()
	block.position=pos
	make(block,Vector3.ZERO,dims,color)
	shape(block,dims)
	scenery.add_child(block)
	return block

func horizon():
	var rng=RandomNumberGenerator.new()
	rng.seed=918
	for i in 40:
		var a=i*TAU/40
		var h=rng.randf_range(20,47)
		var loc=Vector3(85*sin(a),-5,85*cos(a))
		make(scenery,loc,Vector3(34,h,34),["5bc8ce","58a8cb","80d6be"][i%3],"ball")
		if i%3==0:
			for k in range(3):
				make(scenery,loc+Vector3(k*5,24+k%2*2,0),Vector3(16,5+k%2*3,10),"e5f7ff","ball")

func style(p):
	car.style(p)
	fit_vehicle(zone)
	if zone=="garage":camera_step()

func fit_vehicle(destination):
	car.enter_zone(destination)
	hull.shape.size=Vector3(1.04,1.75,3.4) if car.biking else Vector3(2.03,1.19,4.29)
	hull.position.y=hull.shape.size.y*.5+.035

func enter(which,long_route=false):
	road=null
	coast=null
	traffic=null
	if car.fraction>0:car.pose(0)
	car.destination=0
	fit_vehicle(which)
	car.rotation=Vector3.ZERO
	car.position.y=0.
	speed=0
	yaw=0.
	car.shadow.visible=true
	car.rear.emission_energy_multiplier=.7
	elapsed=0
	auto_run=false
	impact=false
	driver.transform=Transform3D.IDENTITY
	driver.velocity=Vector3.ZERO
	car.doors=false
	target.hide()
	if which=="blocks" and zone==which and props:
		wall_colors(0)
		# Move the player out of the wall before restoring its dormant rigid bodies.
		if is_instance_valid(sparks):sparks.free()
		for i in props.size():
			var body=props[i]
			body.freeze=true
			body.linear_velocity=Vector3.ZERO
			body.angular_velocity=Vector3.ZERO
			body.transform=Transform3D(Basis.IDENTITY,spawn_points[i])
			body.reset_physics_interpolation()
			body.show()
		camera_step()
		return
	scenery.free()
	scenery=Node3D.new()
	add_child(scenery)
	bricks.clear()
	props.clear()
	spawn_points.clear()
	zone=which
	rigs.clear()
	var indoor=zone in ["garage","base"] and not low
	if zone=="castle":return
	driver.show()
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	sun.shadow_blur=1.
	sun.rotation_degrees=Vector3(-48,34,0)
	sun.shadow_enabled=not low
	var palette={
		"garage":["317adc","95dbff","fff1db"],
		"base":["343079","775baf","ffdad0"],
		"city":["6655b2","ffb893","ffc594"],
		"blocks":["3497d7","b2eeec","ffebc6"],
		"stunt":["4939a3","e489ab","ffcbab"],
		"track":["166ecc","b8e3ff","ffe9c9"]}[zone]
	sky.sky_top_color=Color(palette[0])
	sky.sky_horizon_color=Color(palette[1])
	sky.ground_horizon_color=Color(palette[1])
	sky.sky_curve=.46
	sun.light_color=Color("fff2e3" if indoor else palette[2])
	sun.light_energy=1.21 if indoor else 1.39
	var env=cam.environment
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.88
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.43 if indoor else .68
	env.fog_enabled=zone not in ["base","garage"] and not low
	env.fog_light_color=Color(palette[1])
	env.fog_density=.0017 if long_route else .0021
	var on_coast=long_route or zone in ["garage","track","blocks"]
	env.sky=bay if zone=="garage" else (seaside if on_coast else daylight)
	env.fog_sky_affect=0. if on_coast else .11
	if long_route:
		env.ambient_light_energy=.42
		sun.light_energy=1.14
	if zone in ["track","city"]:
		traffic=preload("res://traffic.gd").new()
		scenery.add_child(traffic)
	if long_route:
		coast=preload("res://coast.gd").new()
		coast.build(self)
		traffic.build(self)
		coast.camera(self,0.)
		return
	if not on_coast and zone!="base":horizon()
	if zone in ["garage","base"]:
		var hangar=(preload("res://assets/comet/launch.glb") if zone=="base" else preload("res://assets/comet/hangar.glb")).instantiate()
		scenery.add_child(hangar)
		for obj in hangar.find_children("*","MeshInstance3D",true,false):
			for i in obj.mesh.get_surface_count():
				var name_id=obj.mesh.surface_get_material(i).resource_name
				if name_id in ["Rim","Accent"]:
					var accent="ffb64c" if zone=="garage" else "03daf7"
					obj.set_surface_override_material(i,mat("fffbf2" if name_id=="Rim" else accent,true))
		for side in ([-1,1] if zone=="base" else []):
			var rig=preload("res://assets/comet/service.glb").instantiate()
			scenery.add_child(rig)
			rig.position=Vector3(side*4.43,-.04,2.31)
			rig.rotation.y=-side*2.04
			rigs.append(rig)
		if not low and DisplayServer.get_name()!="headless":
			for mesh in car.find_children("*","GeometryInstance3D",true,false):mesh.layers=2
			var probe=ReflectionProbe.new()
			probe.cull_mask=1
			probe.size=Vector3(17,10,17)
			probe.position.y=1.55
			probe.box_projection=true
			probe.intensity=.54
			scenery.add_child(probe)
		for x in [-3,3]:
			var l=OmniLight3D.new()
			l.position=Vector3(x,3,1)
			l.light_color=Color("9acfff")
			l.omni_range=8
			l.light_energy=2.45 if zone=="base" else 1.12
			scenery.add_child(l)
		if zone=="base":
			make(scenery,Vector3(0,-.9,0),Vector3(200,.25,200),"227fae")
			car.reset_parts()
		orbit=2.85 if zone=="base" else 2.42
		zoom=7.95
	elif zone=="blocks":
		arena()
	else:
		road=preload("res://tracks.gd").new()
		road.build(self)
		if traffic:traffic.build(self)
	preload("res://detail.gd").new().dress(self)
	backdrop.build(self)
	camera_step()

func arena():
	solid(Vector3(0,-.3,-18),Vector3(132,.6,138),"3db87e")
	make(scenery,Vector3(0,-.025,-18),Vector3(21,.07,137),"405879")
	for i in range(-4,9):
		for side in [-1,1]:
			make(scenery,Vector3(side*3,.018,-i*10),Vector3(.14,.017,4),"e3fcff")
			make(scenery,Vector3(side*9,.015,-i*10),Vector3(.22,.03,10),"f7d64b")
			make(scenery,Vector3(side*11,.37,-i*10),Vector3(1,.75,9.99),"edf5fc" if i%2 else "ed5736")
			make(scenery,Vector3(side*12,1.96,-i*10),Vector3(.19,4,.19),"263a5c")
			make(scenery,Vector3(side*12,4,-i*10),Vector3(.39,.92,.39),"fff879")
			var x=side*(17+abs(i*3)%8)
			make(scenery,Vector3(x,1,-i*10),Vector3(.7,2.6,.7),"854939","disc")
			make(scenery,Vector3(x,3,-i*10),Vector3(3,4.7,3),"19ac83","ball")
	for side in [-1,1]:
		solid(Vector3(side*11,.31,-18),Vector3(1,.61,136),"c6e7ee")
		make(scenery,Vector3(side*7,3,-14),Vector3(.58,6,.58),"15365a")
		make(scenery,Vector3(side*7,5,-14),Vector3(.6,2,.6),"ffad16")
	make(scenery,Vector3(0,6,-14),Vector3(14.5,.65,.7),"123360")
	for j in 24:
		make(scenery,Vector3((j-11.5)*.56,6,-13.635),Vector3(.51,.43,.04),"ffcc2a" if j%2 else "fdffff")
	for i in 24:
		prop(Vector3((i%6-2.5)*1.36,.52+floori(i/6.)*1.05,-12),i)
	for i in 14:
		prop(Vector3((i%5-2)*1.94,.7,-23-floori(i/5.)*3),i+24)

func prop(pos,i):
	var obj=RigidBody3D.new()
	var ball=i>=31
	var size=Vector3.ONE*1.26 if ball else Vector3(1.345,1.035,1.01)
	obj.position=pos
	obj.collision_layer=2
	obj.collision_mask=7
	obj.continuous_cd=true
	obj.mass=.78
	obj.freeze=true
	obj.physics_material_override=PhysicsMaterial.new()
	obj.physics_material_override.bounce=.66 if ball else .21
	shape(obj,size,Vector3.ZERO,ball)
	var color=["ff5846","ffc329","0bbbe4","8e68ed","24dea6"][(i+floori(i/6.0)*2)%5]
	if i>=24 and not ball:
		make(obj,Vector3.ZERO,size,"c98b48")
		make(obj,Vector3.ZERO,Vector3(.26,1.05,1.024),"ffd9a6")
	else:
		if ball:make(obj,Vector3.ZERO,size,color,"ball")
		else:
			var toy=preload("res://assets/comet/snap.glb").instantiate()
			obj.add_child(toy)
			var brick=toy.get_child(0)
			brick.material_override=mat(color)
			bricks.append(brick)
	scenery.add_child(obj)
	props.append(obj)
	spawn_points.append(pos)

# Vary the wall without rebuilding any rigid bodies.
const PALETTES=[
	["ff5846","ffc329","0bbbe4","8e68ed","24dea6"],["155cc1","00b8cb","acfff0"],
	["ff7635","ffe051","e63758"],["50caff","f3ffff","436be0"],["cb3875","ff9eac","8545d4"],
	["ffad39","fe5946","563ea1"],["9d6dff","503fbd","4decca"],["ffc329","152f57","fff7da"]]
func wall_colors(stage):
	var palette=PALETTES[stage]
	for i in bricks.size():
		var row=int(i/6)
		var col=i%6
		var pattern=[i+row*2,col+row,abs(5-col*2)+row,row,col,abs(5-col*2)-row,col-row,(col+row)%2+int(row==3)]
		bricks[i].material_override=mat(palette[posmod(pattern[stage],palette.size())])

func drive(dt,axis=0.0):
	elapsed+=dt
	if auto_run:
		speed=move_toward(speed,22.0 if driver.position.z> -26 else 0.0,dt*19)
	driver.velocity=-driver.basis.z*speed+Vector3.DOWN*2
	driver.move_and_slide()
	props_step()
	car.animate(dt,speed,axis)
	camera_step()

func props_step():
	for i in props.size():
		var obj=props[i]
		if obj.freeze and abs(obj.position.z-driver.position.z)<2.95 and abs(obj.position.x-driver.position.x)<4.13 and abs(speed)>1:
			obj.freeze=false
			obj.apply_central_impulse(Vector3(obj.position.x*1.55,randf_range(2,4.7),-abs(speed)*randf_range(.24,.57)))
			obj.apply_torque_impulse(Vector3(randf_range(-2,2),.8,.42))
		if not obj.freeze:
			var offset=driver.to_local(obj.position)
			obj.visible=not (offset.z>1.7 and offset.z<9. and abs(offset.x)<3.3 and offset.y>1.15)
		if not impact and i<24 and not obj.freeze and obj.linear_velocity.length()>2:
			impact=true
			confetti()
			hit.emit()

func camera_step(dt=0.):
	if coast:
		coast.camera(self,dt)
		return
	var center=driver.position
	if zone in ["garage","base"]:
		var t=car.fraction
		var angle=orbit
		if zone=="base" and car.biking:
			angle-=.65*(1.-smoothstep(.16,.88,t))
		for i in rigs.size():
			rigs[i].rotation.y=(1 if i==0 else -1)*(2.04-.45*sin(t*PI))
			# Retract into the service pit as the line of sight approaches the arm.
			var mount=Vector2(rigs[i].position.x,rigs[i].position.z).normalized()
			var retract=smoothstep(.64,.89,mount.dot(Vector2(sin(angle),cos(angle))))
			rigs[i].position.y=-.04+.71*sin(t*PI)-4.1*retract
		var framing=lerpf(zoom,maxf(zoom,6.95),t)
		# Inner edge of the projecting clamps is at 7.68 m. Leave room for the near plane.
		var dist=minf(framing,7.22) if zone=="base" else framing
		cam.position=Vector3(sin(angle)*dist,dist*.348+t*.74,cos(angle)*dist)
		var height=.54+t*1.65
		var half_fov=16.+7*t
		if car.biking:
			height=.85+1.41*smoothstep(.0,.94,t)+.24*sin(PI*smoothstep(0.,.45,t))
			half_fov=12.6+10.4*smoothstep(.0,.83,t)
		cam.look_at(Vector3(0,height,0))
		cam.fov=rad_to_deg(2*atan(tan(deg_to_rad(half_fov))*framing/dist))
	else:
		var side=road.loop_view if road else 0.
		var wanted=driver.rotation.y
		yaw=lerp_angle(yaw,wanted,1.-exp(-dt*8.2)) if dt>0 else wanted
		var forward=Basis(Vector3.UP,yaw)
		var goal=center+forward*Vector3(0,4.3 if car.biking else 3.81,8.47)
		if zone=="city" and abs(goal.x)<6.7 and abs(goal.z-28)<15:
			goal.y=maxf(goal.y,road.bridge(goal.z)+2.1)
		if side>0:goal=goal.lerp(Vector3(18.25,9.3,-40),side)
		var ray=PhysicsRayQueryParameters3D.create(center+Vector3.UP*1.25,goal,1)
		var obstruction=get_world_3d().direct_space_state.intersect_ray(ray)
		cam.position=goal if not obstruction else obstruction.position.lerp(center+Vector3.UP*1.25,.09)+Vector3.UP*.42
		cam.look_at((center+forward*Vector3(0,1.42 if car.biking else 1.09,-3.62)).lerp(center.lerp(Vector3(0,8,-36),.46),side))
		cam.fov=49.+(.0 if low else abs(speed)*.28)+side*5

func confetti():
	if low or DisplayServer.get_name()=="headless":return
	sparks=CPUParticles3D.new()
	var pieces=sparks
	pieces.one_shot=true
	pieces.amount=34
	pieces.explosiveness=.98
	pieces.lifetime=1.28
	pieces.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	pieces.emission_box_extents=Vector3(3.37,.39,.24)
	pieces.direction=Vector3(0,1,-.45)
	pieces.spread=62.
	pieces.initial_velocity_min=4.6
	pieces.initial_velocity_max=8.3
	pieces.angular_velocity_min=-269.
	pieces.angular_velocity_max=257.
	pieces.gravity=Vector3(0,-14,0)
	pieces.mesh=BoxMesh.new()
	pieces.mesh.size=Vector3(.13,.212,.053)
	pieces.mesh.material=mat("ffe474",true)
	pieces.position=Vector3(0,1.83,-12.8)
	scenery.add_child(pieces)
	pieces.emitting=true

func pick(at):
	for wheel in car.wheels:
		var center=wheel.global_position
		if cam.global_position.distance_to(center)<cam.global_position.length() and cam.unproject_position(center).distance_to(at)<63:
			return "rim"
	if car.parts.Spoiler.visible and cam.unproject_position(car.parts.Spoiler.global_position+Vector3.UP*.32).distance_to(at)<71:
		return "fin"
	return "door"
