extends Node3D

const MODEL=preload("res://assets/comet/palace.glb")
const PARTY=["e596af","b097d9","87badd"]
const HAIR=["d19761","704555","edc88b"]
const TINT=["d86882","e68880","c57896"]
const GARLAND=["d386a6","a38bcd","76abcf"]
const COSTUME=["Gown","Hair","Tiara"]
var pieces={}
var fabric={}
var doll=Node3D.new()
var time=0.
var page=""
var latest
var elapsed=1.
var seated=false
var asleep=false
var still=false
var meal
var morsel=MeshInstance3D.new()
var tucking=false

func _init():
	var model=MODEL.instantiate()
	add_child(model)
	model.add_child(doll)
	add_child(morsel)
	for part in model.find_children("*","MeshInstance3D",true,false):
		var key=str(part.name)
		pieces[key]=part
		if key in ["Princess","Smile","BrightEyes","DreamEyes","Stars","Petals","Rouge","HairCap"] or key.left(key.length()-1) in COSTUME:
			part.owner=null
			part.reparent(doll,false)
		for i in part.mesh.get_surface_count():
			var mat=part.mesh.surface_get_material(i)
			var label=mat.resource_name
			if label in ["Fabric","Hair","Roof","Blush","Lip","Sky"]:
				if not fabric.has(label):fabric[label]=mat.duplicate()
				part.set_surface_override_material(i,fabric[label])

func show_room(w,data,room,animate=false):
	page=room
	still=w.low
	var outside=room=="build"
	var mirror=room=="make"
	var kitchen=room=="eat"
	var bed=room=="bed"
	seated=bed and data.sleep>=2
	asleep=bed and data.sleep==3
	w.driver.hide()
	w.target.hide()
	w.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	w.cam.size=9.18 if outside else (4.78 if mirror else 7.86)
	var view=Vector3(0,3.42 if outside else 3.16,0)
	if mirror:view=Vector3(0,4.35,0)
	elif kitchen:view=Vector3(0,3.05,.64)
	elif seated:view=Vector3(0,2.4,0)
	w.cam.position=view+Vector3(0,5.4 if kitchen else (3.1 if outside or seated else 1.4),18)
	w.cam.look_at(view)
	w.sky.sky_top_color=Color("779bcf")
	w.sky.sky_horizon_color=Color("c7dcec")
	w.cam.environment.fog_enabled=false
	w.cam.environment.ambient_light_color=Color("6173c9" if asleep else "ffede8")
	w.cam.environment.ambient_light_energy=.49 if asleep else .83
	w.sun.light_color=Color("899aff" if asleep else "fff2dd")
	w.sun.light_energy=.4 if asleep else 1.01
	w.sun.rotation_degrees=Vector3(-38,28,0)
	w.sun.shadow_enabled=not still
	pieces.Garden.visible=outside
	pieces.Room.visible=not outside
	doll.visible=not outside
	pieces.Dining.visible=kitchen
	pieces.Bed.visible=bed
	pieces.Blanket.visible=seated
	doll.rotation=Vector3(-.48 if seated else 0.,0.,0.)
	doll.position=Vector3(0,-.58,1.44) if seated else Vector3(0,0,.68 if bed else 0.)
	pieces.BrightEyes.visible=not asleep
	pieces.DreamEyes.visible=asleep
	pieces.Stars.visible=data.sticker==1 and not bed
	pieces.Petals.visible=data.sticker==2 and not bed
	pieces.Rouge.visible=data.cheek>0 and not bed
	pieces.Starlight.visible=asleep
	fabric.Sky.albedo_color=Color("39468e" if asleep else "adc9e1")
	tucking=animate and seated and data.sleep==2
	pieces.Blanket.position.y=0.
	pieces.Spoon.hide()
	morsel.hide()
	if kitchen and data.meal in [2,3] and animate and not still:
		pieces.Spoon.show()
		morsel.mesh=pieces["Food"+str(int(data.food))].mesh
		morsel.show()
	var nightdress=bed and data.sleep>=1
	fabric.Fabric.albedo_color=Color("9fa7dd" if nightdress else PARTY[int(data.dress)])
	fabric.Hair.albedo_color=Color(HAIR[int(data.hair)])
	fabric.Lip.albedo_color=Color(TINT[int(data.lips)] if not bed else "f68787")
	fabric.Blush.albedo_color=Color(TINT[int(data.cheek)])
	fabric.Roof.albedo_color=Color(GARLAND[int(data.roof)])
	latest=null
	meal=null
	for j in 9:
		var part=pieces["Piece"+str(j)]
		part.visible=outside and j<data.built
		part.position.y=part.get_meta("origin",part.position.y)
		if not part.has_meta("origin"):part.set_meta("origin",part.position.y)
		if part.visible and j==data.built-1:latest=part
	for i in 3:
		pieces["Gown"+str(i)].visible=i==(1 if nightdress else int(data.dress))
		pieces["Hair"+str(i)].visible=i==data.hair
		pieces["Tiara"+str(i)].visible=i==data.crown and not nightdress
		var plate=pieces["Food"+str(i)]
		plate.visible=kitchen and i==data.food and data.meal in [1,2]
		if plate.visible:
			plate.scale=Vector3.ONE*(.64 if data.meal==2 else 1.)
			meal=plate
	elapsed=0. if animate and not still else 1.
	advance(0.)

func advance(dt):
	if still:return
	time+=dt
	elapsed=minf(1.,elapsed+dt*1.18)
	var wave=sin(PI*elapsed)
	if latest:
		latest.position.y=latest.get_meta("origin")+1.44*(1.-smoothstep(0.,.82,elapsed))-.039*sin(PI*clampf((elapsed-.82)/.18,0.,1.))
	if tucking:pieces.Blanket.position.y=-1.32*(1.-smoothstep(.0,.91,elapsed))
	if pieces.Spoon.visible:
		var spoon=pieces.Spoon
		var reach=smoothstep(0.,.62,elapsed)-smoothstep(.69,1.,elapsed)
		spoon.position=Vector3(0,2.345,2.142).lerp(Vector3(0,4.004,1.075),reach)
		spoon.position.x=.37*sin(PI*reach)
		spoon.scale=Vector3.ONE*(1.-smoothstep(.77,1.,elapsed))
		morsel.position=spoon.position+Vector3(0,.031,0)
		morsel.scale=Vector3.ONE*.27*(1.-smoothstep(.48,.67,elapsed))
		if elapsed>=1.:
			spoon.hide()
			morsel.hide()
	if doll.visible:
		doll.rotation.y=0. if seated else .052*sin(time*1.54)+(.46*wave if page=="dress" else 0.)
		var blink=asleep or fmod(time,4.17)>4.01
		pieces.BrightEyes.visible=not blink
		pieces.DreamEyes.visible=blink
		if meal:meal.position.y=2.049+(.174*wave if not pieces.Spoon.visible else 0.)
