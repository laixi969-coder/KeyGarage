extends Node3D

const COLORS = ["ff5b12","02bfe3","ffad02","9857ed","f73349","88d50f"]
const Finish=preload("res://finish.gd")
var paint=Finish.new()
var rims=Finish.new(Finish.Surface.ALLOY)
var glazing=Finish.new(Finish.Surface.GLASS,Color("122338"))
var carbon=Finish.new(Finish.Surface.CARBON,Color("141824"))
var rubber=Finish.new(Finish.Surface.RUBBER,Color("22232b"))
var titanium=StandardMaterial3D.new()
var steel=Finish.new(Finish.Surface.ALLOY,Color("b6c3d4"))
const RUNNING_LIGHT=.54
const HIGH_BEAM=4.
var headlights = StandardMaterial3D.new()
var lights_on:bool:
	get:return is_equal_approx(headlights.emission_energy_multiplier,HIGH_BEAM)
var shadow
var wheels = []
var outlets=[]
var rear=StandardMaterial3D.new()
var parts = {}
var doors := false
var spin := 0.0
var lift := false
var body = preload("res://assets/comet/comet.glb").instantiate()

func _init():
	titanium.albedo_color=Color("adbdc8")
	titanium.metallic=.54
	titanium.roughness=.315
	titanium.emission_enabled=true
	titanium.emission=Color("414b5a")
	add_child(body)
	trim(body)
	swap(body,"Glass",glazing)
	for m in body.find_children("*","MeshInstance3D",true,false):
		parts[str(m.name)]=m
	outlets=[parts.Tail.get_node("OutletL"),parts.Tail.get_node("OutletR")]
	paint.albedo_color=Color(COLORS[0])
	rear.albedo_color=Color("ff183a")
	rear.emission_enabled=true
	rear.emission=Color("ff1521")
	rear.emission_energy_multiplier=.7
	swap(body,"Ruby",rear)
	rims.albedo_color=Color("bedbf5")
	headlights.albedo_color=Color("e8fcff")
	headlights.roughness=.21
	# Keep the same material variant through the entire transformation.
	# Illuminating a lens only changes a uniform, including on the first use.
	headlights.emission=Color("bbfaff")
	headlights.emission_enabled=true
	headlights.emission_energy_multiplier=RUNNING_LIGHT
	for z in [-1.36,1.36]:
		for side in [-1,1]:
			var w = preload("res://assets/comet/wheel.glb").instantiate()
			add_child(w)
			w.position=Vector3(side*.991,.435,z)
			w.rotation.y=PI if side<0 else 0
			wheels.append(w)
			trim(w)
			swap(w,"Alloy",rims)
			swap(w,"Pinstripe",paint)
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

func trim(root):
	for name in ["Carbon","Graphite"]:swap(root,name,carbon)
	swap(root,"Rubber",rubber)
	swap(root,"Alloy",steel)
	swap(root,"Titanium",titanium)

func swap(root,source,mat):
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var material=mesh.mesh.surface_get_material(i)
			if material and material.resource_name==source:
				mesh.set_surface_override_material(i,mat)

var kit
var rally=false
var wide=1.
var bike
var biking=false

func active_paint():
	return bike.paint if biking else paint

func model_name():
	if biking:return "疾风摩托"
	return "闪电跑车" if rally else "彗星跑车"

func paint_slot(p):
	var spec=p.get("bike",{})
	return int(spec.get("paint",1)) if spec.get("selected",false) else int(p.paint)

func swatch(p,index):
	# The rally kit has always had its own factory blue.
	if index==0 and p.wardrobe.get("rally",false) and not p.get("bike",{}).get("selected",false):return "0badcf"
	return COLORS[index]

func enter_zone(zone):
	var outside=zone not in ["base","garage"]
	for finish in [paint,rims,glazing,carbon,steel]:
		finish.set_shader_parameter("outdoors",outside)
	if bike:
		bike.paint.set_shader_parameter("outdoors",outside)
		bike.rims.set_shader_parameter("outdoors",outside)
		bike.visible=biking
		bike.rider.visible=zone not in ["garage","base"]
		bike.rotation=Vector3.ZERO
	body.visible=not biking
	for wheel in wheels:wheel.visible=not biking
	if kit:kit.visible=not biking and rally
	shadow.scale=Vector3(.52,1.,.73) if biking else Vector3.ONE

func style(p):
	if not kit:
		kit=preload("res://assets/comet/rally.glb").instantiate()
		add_child(kit)
		trim(kit)
		swap(kit,"Team",paint)
		swap(kit,"Lens",headlights)
	rally=p.wardrobe.get("rally",false)
	kit.visible=rally
	body.scale.y=1.015 if rally else 1.
	for w in wheels:w.scale=Vector3(1.11,1.,1.) if rally else Vector3.ONE
	rims.albedo_color=Color(["c5e1ff","ffad2a","252a33","34e3dd"][int(p.wardrobe.get("rim",0))])
	parts.Spoiler.visible=p.wardrobe.get("fin",1)!=0
	parts.Spoiler.scale.x=1.24 if p.wardrobe.get("fin",1)==2 else (1.18 if rally else 1.0)
	wide=parts.Spoiler.scale.x
	var spec=p.get("bike",{})
	if fraction>0 and biking!=spec.get("selected",false):pose(0.)
	biking=spec.get("selected",false)
	if biking:
		if not bike:
			bike=preload("res://motorcycle.gd").new()
			add_child(bike)
			trim(bike)
			swap(bike,"Paint",bike.paint)
			swap(bike,"MotoRim",bike.rims)
			swap(bike,"Glint",headlights)
			swap(bike,"Visor",glazing)
			swap(bike,"Ruby",rear)
			swap(bike,"Eyes",eyes)
		bike.style(spec)
	active_paint().albedo_color=Color(swatch(p,paint_slot(p)))

# The front of each unit sphere stays fixed on the exported socket,
# including while the bike leans or the boost flame pulses in length.
func exhaust(i,dimensions):
	var source=bike if biking else self
	var tip=source.outlets[i]
	var jet=Transform3D(source.global_basis.orthonormalized(),tip.global_position)
	return jet.scaled_local(dimensions).translated_local(Vector3.BACK*.5)

func lamp(on):
	if lights_on==on:return
	headlights.emission_energy_multiplier=HIGH_BEAM if on else RUNNING_LIGHT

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

func park():
	if fraction>0:pose(0.)
	destination=0.
	if bike:bike.park()
	doors=false
	lift=false
	spin=0.
	parts.Spoiler.position.y=.93
	for n in ["DoorL","DoorR"]:parts[n].rotation=Vector3.ZERO
	for i in 4:wheels[i].rotation=Vector3(0,PI if i%2==0 else 0,0)

func reset_parts():
	if not mech:rig()
	swap(mech,"Paint",active_paint())
	joints.Head.visible=not biking
	for axle in axles:
		axle.material_override=bike.rims if biking else rims
		axle.visible=false
	for node in parts.values()+wheels:fixed_pose[node]=node.transform

const SHOULDER_TURN=1.018
const STOPS=[0.,.15,.375,.65,.9,1.]

func rig():
	mech=preload("res://assets/comet/mecha.glb").instantiate()
	add_child(mech)
	eyes.albedo_color=Color("14384c")
	eyes.emission=Color("16c5ef")
	eyes.emission_enabled=true
	eyes.emission_energy_multiplier=0.
	trim(mech)
	swap(mech,"Eyes",eyes)
	for b in mech.find_children("*","MeshInstance3D",true,false):
		joints[str(b.name)]=b
		# Each local pivot starts packed inside the chassis.
		b.position=Vector3(0,.65,0)
		b.scale=Vector3.ONE*.16
		b.layers=2
	for i in 4:
		var axle=MeshInstance3D.new()
		axle.mesh=CylinderMesh.new()
		axle.mesh.top_radius=.118
		axle.mesh.bottom_radius=.118
		axle.material_override=rims
		axle.layers=2
		mech.add_child(axle)
		axles.append(axle)
	for item in joints.values()+parts.values()+wheels:
		fixed_pose[item]=item.transform
	mech.hide()

func morph(dt):
	if fraction!=destination:pose(move_toward(fraction,destination,dt/(10. if slow else 4.)))

func pose(t):
	if not mech:rig()
	if fraction==0:car_lights=lights_on
	fraction=clampf(t,0,1)
	for item in fixed_pose:item.transform=fixed_pose[item]
	parts.Spoiler.scale.x=wide
	if kit:
		kit.visible=not biking and rally
		for item in kit.get_children():item.transform=Transform3D.IDENTITY
	mech.visible=t>0
	eyes.emission_energy_multiplier=1.55*smoothstep(.88,.985,t)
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
	# Raise the helmet with the shoulders. At the fourth detent both
	# visors clear the chest, leaving the final step for lock and ignition.
	var look=smoothstep(.631,.866,t)
	var lock=sin(smoothstep(.86,1.,t)*PI)
	# Clear the folded shin guards before planting the feet.
	var clearance=.16*lift_up*(1.-rise)
	var h=clearance+.59*lift_up+.48*tuck+1.32*rise-.088*lock
	if not biking:
		for n in parts:parts[n].position.y+=h
		if kit and rally:
			# Keep the rally light pod and both trim assemblies on this chassis.
			kit.get_node("Pod").transform=Transform3D.IDENTITY.interpolate_with(
				Transform3D(Basis.IDENTITY.scaled(.62*Vector3.ONE),Vector3(0,2.245,-.572)),rise)
			for name in ["Aero","Flare"]:
				var dock=Transform3D(Basis(Vector3.RIGHT,-PI*.5).scaled(.36*Vector3.ONE),Vector3(0,3.093,.785))
				kit.get_node(name).transform=Transform3D.IDENTITY.interpolate_with(dock,arms)
		parts.Nose.position.z+=.666*arms
		parts.Nose.position.y+=.821*rise
		parts.Nose.scale=Vector3.ONE.lerp(Vector3(.78,.717,.427),arms)
		parts.Nose.rotation.x=-.68*rise
		parts.Cabin.position.z+=.253*arms
		parts.Cabin.position.y+=.357*rise
		parts.Cabin.rotation.x=-rise*1.39
		parts.Cabin.scale*=1.-.659*rise
		parts.Tail.rotation.x=-.46*rise
		parts.Tail.position.z-=.624*rise
		parts.Tail.position.y+=.128*rise
		parts.Tail.scale=Vector3.ONE.lerp(Vector3(.551,.648,.336),rise)
		parts.Spoiler.position.z-=1.452*rise
		parts.Spoiler.position.y+=.87*rise
		parts.Spoiler.scale.x+=.32*arms
	var hip_h=clearance+.37+.367*lift_up+.44*tuck+1.343*rise-.088*lock
	var unfold=.26+.41*lift_up+.33*tuck
	joints.Frame.position.y=hip_h-.166*sin(PI*tuck)
	joints.Frame.scale=Vector3(.63+.37*arms,.21+.35*tuck+.44*rise,.72+.28*tuck)
	joints.Head.position=Vector3(0,h+.46+1.112*look,.11*(1-look))
	joints.Head.rotation=Vector3(-.6*(1.-look)-.084*look+.036*lock,-.105*lock,0)
	joints.Head.scale=Vector3.ONE*(.26+.44*look)
	for j in 2:
		var n=["L","R"][j]
		var side=j*2-1
		if not biking:
			var door=parts["Door"+n]
			door.basis=Basis(Vector3.BACK,-side*.683*tuck)*Basis(Vector3.RIGHT,-arms*1.32)
			door.scale=Vector3.ONE*(1.-.161*arms)
			door.position.y+=.654*rise
			door.position.x+=side*(.012*arms+.28*sin(tuck*PI))
			door.position.z+=1.058*arms
		var thigh=joints["Leg"+n]
		var shin=joints["Shin"+n]
		var foot=joints["Foot"+n]
		# Two rigid links from hip to ankle, flexing under the chassis as it locks.
		var spread=.214*rise
		var leg_length=unfold*(1.+.265*rise)
		var knee_angle=acos(clampf((hip_h-clearance-.313*unfold)/(1.787*leg_length*cos(spread)),0.,1.))
		var outward=Basis(Vector3.BACK,side*spread)
		thigh.position=Vector3(side*.338,hip_h,0.)
		var link_scale=Vector3(unfold,leg_length,unfold)
		thigh.basis=(outward*Basis(Vector3.RIGHT,knee_angle)).scaled_local(link_scale)
		shin.position=thigh.transform*Vector3(0,-.699,0)
		shin.basis=(outward*Basis(Vector3.RIGHT,-knee_angle)).scaled_local(link_scale)
		foot.position=shin.transform*Vector3(0,-1.088,0)
		foot.basis=Basis(Vector3.UP,-side*.172*rise).scaled_local(Vector3.ONE*unfold)
		var upper=joints["Arm"+n]
		var lower=joints["Elbow"+n]
		var palm=joints["Hand"+n]
		var extend=.23+.77*arms
		upper.position=Vector3(side*(.567+.578*arms),h+.555+.674*arms,0)
		upper.rotation=Vector3(-1.18*(1.-arms),0,side*(.339*arms+.664*sin(PI*arms)))
		upper.scale=Vector3.ONE*extend
		lower.position=upper.transform*Vector3(side*.044,-.713,0)
		lower.rotation=Vector3(.14+1.21*(1.-rise)+.31*lock,0,-side*.108)
		lower.scale=Vector3(1.+.134*rise,1.,1.+.127*rise)*extend
		palm.position=lower.transform*Vector3(side*.028,-.84,-.068)
		palm.rotation=lower.rotation+Vector3(0,side*(.72-.293*rise),0)
		palm.scale=Vector3.ONE*extend
		if biking:continue
		# Wheels stay bolted to their telescopic axle throughout the sweep.
		for i in [j,j+2]:
			var w=wheels[i]
			var pivot=upper.position if i<2 else shin.transform*Vector3(0,-.57,0)
			var base=fixed_pose[w].origin
			var mount=pivot+Vector3(side*(.145 if i<2 else .241),0,-.153)
			var sweep=arms if i<2 else tuck
			w.scale=fixed_pose[w].basis.get_scale()*(1.-.147*sweep)
			w.rotation.y=(PI if side<0 else 0.)+side*(SHOULDER_TURN if i<2 else .79)*sweep
			w.position=base.lerp(mount,tuck if i>=2 else arms)
			w.position.y+=lift_up*(1.-tuck)*.45
			w.position.x+=side*.358*sin((arms if i<2 else tuck)*PI)
			var anchor=base.lerp(pivot,clampf(tuck+lift_up,0,1))
			link(axles[i],anchor,w.position)
	# Start both armatures inside the engine, unfolding about the joint pivots.
	var open=smoothstep(0.,.16,t)
	if open<1.:
		for joint in joints.values():
			joint.position=Vector3(0,.65,0).lerp(joint.position,open)
			joint.scale*=maxf(.001,open)
	# The arches rotate around the tyre axis, independently of the arms.
	# Keep their bore proportional to the tyre even during the initial lift.
	for i in 2:
		var arch=joints["ArchL" if i==0 else "ArchR"]
		arch.visible=not biking
		if biking:continue
		var w=wheels[i]
		var turn=Basis(Vector3.UP,(-1. if i==0 else 1.)*SHOULDER_TURN*arms)
		var roll=Basis(Vector3.RIGHT,1.15*(1.-tuck))
		arch.position=w.position
		arch.basis=(turn*roll).scaled_local(Vector3(maxf(.001,open),1.,1.)*(w.scale.y/.853))
	if biking:
		bike.unfold(joints,h,tuck,arms,rise)
		link(axles[0],joints.ArmL.position,bike.front.position)
		link(axles[1],joints.ArmR.position,bike.rear.position)

func link(axle,anchor,hub):
	var axis=hub-anchor
	axle.position=(hub+anchor)*.5
	axle.visible=axis.length()>.15
	if axle.visible:
		axle.basis=Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1,axis.length()*.5,1))
