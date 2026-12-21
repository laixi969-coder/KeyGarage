extends Node3D

const COLORS = ["ff5b12","02bfe3","ffba07","9857ed","f73349","74d722"]
var paint = StandardMaterial3D.new()
var rims = StandardMaterial3D.new()
var reflection=ShaderMaterial.new()
var glazing=StandardMaterial3D.new()
var headlights = StandardMaterial3D.new()
var shadow
var wheels = []
var rear=StandardMaterial3D.new()
var parts = {}
var doors := false
var spin := 0.0
var lift := false
var body = preload("res://assets/comet/comet.glb").instantiate()

func _init():
	add_child(body)
	reflection.shader=preload("res://studio.gdshader")
	glazing.albedo_color=Color("102238")
	glazing.metallic=.65
	glazing.roughness=.14
	swap(body,"Glass",glazing)
	for m in body.find_children("*","MeshInstance3D",true,false):
		parts[str(m.name)]=m
	paint.albedo_color=Color(COLORS[0])
	paint.metallic=.28
	paint.clearcoat_enabled=true
	paint.clearcoat=.85
	paint.clearcoat_roughness=.12
	rear.albedo_color=Color("ff183a")
	rear.emission_enabled=true
	rear.emission=Color("ff1521")
	rear.emission_energy_multiplier=.7
	swap(body,"Ruby",rear)
	paint.roughness=.18
	rims.albedo_color=Color("bedbf5")
	rims.metallic=.77
	rims.roughness=.2
	headlights.albedo_color=Color("d6fbff")
	headlights.emission=Color("bbfaff")
	for z in [-1.36,1.36]:
		for side in [-1,1]:
			var w = preload("res://assets/comet/wheel.glb").instantiate()
			add_child(w)
			w.position=Vector3(side*.991,.435,z)
			w.rotation.y=PI if side<0 else 0
			wheels.append(w)
			swap(w,"Alloy",rims)
	swap(body,"Paint",paint)
	swap(body,"Glint",headlights)
	shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2(3.55,6.38)
	shadow.position.y=.016
	var mat=StandardMaterial3D.new()
	var tex=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(.5,1)
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color("021126ed"),Color("03132700")])
	tex.gradient.offsets=PackedFloat32Array([.44,1])
	mat.albedo_texture=tex
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.material_override=mat
	add_child(shadow)

func swap(root,source,mat):
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var material=mesh.mesh.surface_get_material(i)
			if material and material.resource_name==source:
				mesh.set_surface_override_material(i,mat)

var kit
var wide=1.
var bike
var biking=false

func active_paint():
	return bike.paint if biking else paint

func enter_zone(zone):
	var studio=reflection if zone in ["base","garage"] else null
	paint.next_pass=studio
	glazing.next_pass=studio
	if bike:bike.paint.next_pass=studio
	if bike:
		bike.visible=biking
		bike.rider.visible=zone not in ["garage","base"]
		bike.rotation=Vector3.ZERO
	body.visible=not biking
	for wheel in wheels:wheel.visible=not biking
	if kit:kit.visible=not biking and body.scale.y>1.
	shadow.scale=Vector3(.52,1.,.73) if biking else Vector3.ONE

func style(p):
	if not kit:
		kit=preload("res://assets/comet/rally.glb").instantiate()
		add_child(kit)
		swap(kit,"Lens",headlights)
	var rally=p.wardrobe.get("rally",false)
	kit.visible=rally
	body.scale.y=1.015 if rally else 1.
	for w in wheels:w.scale=Vector3(1.11,1.,1.) if rally else Vector3.ONE
	paint.albedo_color=Color(COLORS[int(p.paint)%COLORS.size()])
	rims.albedo_color=Color(["c5e1ff","ffad2a","252a33","34e3dd"][int(p.wardrobe.get("rim",0))])
	parts.Spoiler.visible=p.wardrobe.get("fin",1)!=0
	parts.Spoiler.scale.x=1.24 if p.wardrobe.get("fin",1)==2 else (1.18 if rally else 1.0)
	wide=parts.Spoiler.scale.x
	if rally and p.paint==0:paint.albedo_color=Color("0badcf")
	var spec=p.get("bike",{})
	if fraction>0 and biking!=spec.get("selected",false):pose(0.)
	biking=spec.get("selected",false)
	if biking:
		if not bike:
			bike=preload("res://motorcycle.gd").new()
			add_child(bike)
			swap(bike,"Paint",bike.paint)
			swap(bike,"MotoRim",bike.rims)
			swap(bike,"Glint",headlights)
			swap(bike,"Visor",glazing)
			swap(bike,"Ruby",rear)
			swap(bike,"Eyes",eyes)
		bike.style(spec,Color(COLORS[int(spec.get("paint",1))]))

func exhaust(i):
	var local=transform
	if biking:
		local=local*bike.transform
		return local.translated_local(Vector3(-.47+i*.94,.887,2.21))
	return local.translated_local(Vector3(-.77+i*1.54,.38,2.97))

func lamp(on):
	headlights.emission_enabled=on
	headlights.emission_energy_multiplier=4.0 if on else 0.0

func animate(dt,speed=0.0,turn=0.0):
	if biking:
		bike.animate(dt,speed,turn,spin,lift)
		spin=move_toward(spin,0,dt*6)
		return
	for i in 4:
		var w=wheels[i]
		w.get_child(0).rotate_x(-dt*(speed/.435+spin)*sign(w.position.x))
		if i<2: w.rotation.y=(PI if i==0 else 0.0)+turn*.36
	spin=move_toward(spin,0,dt*6)
	for n in ["DoorL","DoorR"]:
		parts[n].rotation.z=move_toward(parts[n].rotation.z,sign(parts[n].position.x)*1.76 if doors else 0.,dt*3)
	parts.Spoiler.position.y=move_toward(parts.Spoiler.position.y,1.19 if lift else .93,dt*.76)

var mech
var joints={}
var axles=[]
var car_lights=false
var eyes=StandardMaterial3D.new()
var fraction=0.
var destination=0.
var slow=false
var fixed_pose={}

func reset_parts():
	if fraction>0:pose(0.)
	doors=false
	lift=false
	spin=0.
	parts.Spoiler.position.y=.93
	for n in ["DoorL","DoorR"]:parts[n].rotation=Vector3.ZERO
	for i in 4:wheels[i].rotation=Vector3(0,PI if i%2==0 else 0,0)
	if not mech:rig()
	swap(mech,"Paint",active_paint())
	joints.Head.visible=not biking
	for i in axles.size():axles[i].visible=false
	if biking:bike.park()
	for node in parts.values()+wheels:fixed_pose[node]=node.transform

const STOPS=[0.,.15,.375,.65,.9,1.]

func rig():
	mech=preload("res://assets/comet/mecha.glb").instantiate()
	add_child(mech)
	eyes.albedo_color=Color("14384c")
	eyes.emission=Color("23edff")
	eyes.emission_energy_multiplier=3.
	swap(mech,"Eyes",eyes)
	for b in mech.find_children("*","MeshInstance3D",true,false):
		joints[str(b.name)]=b
	for i in 4:
		var axle=MeshInstance3D.new()
		axle.mesh=CylinderMesh.new()
		axle.mesh.top_radius=.118
		axle.mesh.bottom_radius=.118
		axle.material_override=rims
		mech.add_child(axle)
		axles.append(axle)
	for item in joints.values()+parts.values()+wheels:
		fixed_pose[item]=item.transform
	mech.hide()

func morph(dt):
	if fraction!=destination:pose(move_toward(fraction,destination,dt/(10. if slow else 4.)))

func pose(t):
	if not mech:rig()
	if fraction==0:car_lights=headlights.emission_enabled
	fraction=clampf(t,0,1)
	for item in fixed_pose:item.transform=fixed_pose[item]
	parts.Spoiler.scale.x=wide
	if kit:kit.visible=not biking and body.scale.y>1. and t<=0
	mech.visible=t>0
	eyes.emission_enabled=t>.88
	eyes.emission_energy_multiplier=3*smoothstep(.88,.985,t)
	lamp(car_lights if t<=0 else t>.93)
	var stance=smoothstep(.12,.79,t)
	var parked=Vector3(.52,1.,.73) if biking else Vector3.ONE
	shadow.scale=parked.lerp(Vector3(1.,1.,.51),stance)
	if t<=0:
		if biking:bike.park()
		return
	var lift_up=smoothstep(0.,.19,t)
	var tuck=smoothstep(.11,.419,t)
	var arms=smoothstep(.294,.66,t)
	var rise=smoothstep(.48,.89,t)
	var look=smoothstep(.782,.972,t)
	var lock=sin(smoothstep(.86,1.,t)*PI)
	# Clear the folded shin guards before planting the feet.
	var clearance=.16*lift_up*(1.-rise)
	var h=clearance+.59*lift_up+.48*tuck+1.32*rise-.088*lock
	if not biking:
		for n in parts:parts[n].position.y+=h
		parts.Nose.position.z+=.73*arms
		parts.Nose.position.y+=.35*rise
		parts.Nose.scale.z=1.-.53*arms
		parts.Cabin.position.z+=.59*arms
		parts.Cabin.rotation.x=rise*1.12
		parts.Cabin.scale*=1.-.23*rise
		parts.Tail.rotation.x=-1.32*rise
		parts.Tail.position.z-=.33*rise
		parts.Spoiler.position.z-=1.11*rise
		parts.Spoiler.position.y+=.65*rise
		parts.Spoiler.scale.x+=.45*arms
	var hip_h=clearance+.37+.367*lift_up+.44*tuck+.923*rise-.088*lock
	var unfold=.26+.41*lift_up+.33*tuck
	joints.Frame.position.y=hip_h+.13-.166*sin(PI*tuck)
	joints.Frame.scale=Vector3(.63+.37*arms,.21+.35*tuck+.44*rise,.72+.28*tuck)
	joints.Head.position=Vector3(0,h+.46+.926*look,.11*(1-look))
	joints.Head.rotation=Vector3(-.6*(1.-look)+.14*lock,-.23*lock,0)
	joints.Head.scale=Vector3.ONE*(.31+.69*look)
	for j in 2:
		var n=["L","R"][j]
		var side=j*2-1
		if not biking:
			var door=parts["Door"+n]
			door.rotation.x=arms*.95
			door.rotation.z=side*(1.02*tuck+.51*sin(tuck*PI))
			door.position.x+=side*(.32*arms+.28*sin(tuck*PI))
			door.position.z+=1.4*arms
		var thigh=joints["Leg"+n]
		var shin=joints["Shin"+n]
		var foot=joints["Foot"+n]
		# Two rigid links from hip to ankle, flexing under the chassis as it locks.
		var leg_scale=unfold
		var knee_angle=acos(clampf((hip_h-clearance-.313*leg_scale)/(1.787*leg_scale),0.,1.))
		thigh.position.y=hip_h
		thigh.rotation.x=knee_angle
		thigh.scale=Vector3.ONE*leg_scale
		shin.position=thigh.transform*Vector3(0,-.699,0)
		shin.rotation.x=-knee_angle
		shin.scale=Vector3.ONE*leg_scale
		foot.position=shin.transform*Vector3(0,-1.088,0)
		foot.scale=Vector3.ONE*leg_scale
		var upper=joints["Arm"+n]
		var lower=joints["Elbow"+n]
		var palm=joints["Hand"+n]
		var extend=.23+.77*arms
		upper.position=Vector3(side*(.585+.825*arms),h+.555+.415*arms,0)
		upper.rotation=Vector3(-1.18*(1.-arms),0,side*(.13*arms+.73*sin(PI*arms)))
		upper.scale=Vector3.ONE*extend
		lower.position=upper.transform*Vector3(side*.044,-.713,0)
		lower.rotation=Vector3(.14+1.21*(1.-rise)+.31*lock,0,side*.125)
		lower.scale=Vector3.ONE*extend
		palm.position=lower.transform*Vector3(side*.028,-.84,-.068)
		palm.rotation=lower.rotation+Vector3(0,side*.72*(1.-rise),0)
		palm.scale=Vector3.ONE*extend
		if biking:continue
		# Wheels stay bolted to their telescopic axle throughout the sweep.
		for i in [j,j+2]:
			var w=wheels[i]
			var pivot=upper.position if i<2 else shin.transform*Vector3(0,-.57,0)
			var base=fixed_pose[w].origin
			var mount=pivot+Vector3(side*(.45 if i<2 else .389),0,.041)
			w.position=base.lerp(mount,tuck if i>=2 else arms)
			w.position.y+=lift_up*(1.-tuck)*.45
			w.position.x+=side*.358*sin((arms if i<2 else tuck)*PI)
			var anchor=base.lerp(pivot,clampf(tuck+lift_up,0,1))
			link(axles[i],anchor,w.position)
	if biking:
		# Fold the narrow frame inside the engine before the two legs separate.
		var open=smoothstep(0.,.16,t)
		if open<1.:
			for joint in joints.values():
				joint.position=Vector3(0,.83,0).lerp(joint.position,open)
				joint.scale*=maxf(.001,open)
		bike.unfold(joints,h,tuck,arms,rise)
		link(axles[0],joints.ArmL.position,bike.front.position)
		link(axles[1],joints.ArmR.position,bike.rear.position)

func link(axle,anchor,hub):
	var axis=hub-anchor
	axle.position=(hub+anchor)*.5
	axle.visible=axis.length()>.15
	if axle.visible:
		axle.basis=Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1,axis.length()*.5,1))
