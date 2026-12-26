extends Node3D

const MODEL=preload("res://assets/comet/palace.glb")
const Gowns=preload("res://core/gowns.gd")
const SHEETS={
	"sisters":preload("res://assets/comet/sisters.png"),
	"violet":preload("res://assets/comet/violet.png"),
	"gown_tide":preload("res://assets/comet/gown_tide.png"),
	"gown_garden":preload("res://assets/comet/gown_garden.png"),
	"gown_sky":preload("res://assets/comet/gown_sky.png"),
	"gown_waltz":preload("res://assets/comet/gown_waltz.png"),
}
const PARTY=["ed87a9","b299e6","65bee5"]
const HAIR=["efbd79","784552","ceddfb"]
const TINT=["d64a70","ee817b","be5388"]
const GARLAND=["d386a6","b88ade","6abdf2"]
const PLATES={
	"build":preload("res://assets/comet/garden.png"),
	"dress":preload("res://assets/comet/salon.png"),
	"make":preload("res://assets/comet/salon.png"),
	"flowers":preload("res://assets/comet/salon.png"),
	"rabbit":preload("res://assets/comet/garden.png"),
	"eat":preload("res://assets/comet/rooms.png"),
	"bed":preload("res://assets/comet/rooms.png")
}
const CASTLE=preload("res://assets/comet/chateau.png")
const FURNITURE=preload("res://assets/comet/furniture.png")
const TREATS=preload("res://assets/comet/treats.png")
const FOOD=[Rect2(8,43,394,360),Rect2(449,10,363,400),Rect2(839,66,409,318)]
const MOONLIGHT=Color("989edc")
var festival=false
var lanterns=Node3D.new()
var lantern_time=0.
var costume=make_costume()
var mural=StandardMaterial3D.new()
var doll=MeshInstance3D.new()
const HOPS=[0,2,1,0,1,2,1]
const ROSES=Rect2(0,778,413,473)
var florist=Node3D.new()
var meadow=Node3D.new()
var arrangements=[]
var garden_roses=[]
var friend
var cake
var room_wall=MeshInstance3D.new()
var garden=Node3D.new()
var dining=Node3D.new()
var bedroom=Node3D.new()
var pieces=[]
var roofs=[]
var dishes=[]
var bites=[]
var meal
var spoon=MODEL.instantiate()
var bite
var blanket
var bunny
var lantern
var latest
var elapsed=1.
var tucking=false
var asleep=false
var still=false
var mouth=Vector3.ZERO

# Orthographic coordinates, 100 design pixels per metre. Props share the same
# camera as the moving spoon. Layers are positioned in depth, with opaque cutouts.
func prop(parent,sheet,region,x,bottom,width,layer):
	var item=MeshInstance3D.new()
	item.mesh=QuadMesh.new()
	var height=width*region.size.y/region.size.x
	item.mesh.size=Vector2(width,height)*.01
	item.position=Vector3(x-640.,800.-bottom+height*.5,layer)*.01
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://prop.gdshader")
	mat.set_shader_parameter("sheet",sheet)
	var uv=Rect2(region.position/sheet.get_size(),region.size/sheet.get_size())
	mat.set_shader_parameter("region",Vector4(uv.position.x,uv.position.y,uv.size.x,uv.size.y))
	item.material_override=mat
	parent.add_child(item)
	item.set_meta("rest",item.position.y)
	return item

func block(rect,x,y,width,z):
	var item=prop(garden,CASTLE,rect,x,y,width,z)
	pieces.append(item)
	roofs.append(item.material_override)

func _init():
	for node in [florist,meadow,garden,dining,bedroom,spoon,room_wall,doll]:add_child(node)
	for plane in [room_wall,doll]:
		plane.mesh=QuadMesh.new()
		plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room_wall.mesh.size=Vector2(12.82,8.01)
	room_wall.position=Vector3(0,4,-6)
	mural.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mural.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	room_wall.material_override=mural
	doll.material_override=costume
	build_castle()
	garden.add_child(lanterns)
	for side in [-1,1]:
		for i in 4:
			var x=640+side*[321,207,125,272][i]
			prop(lanterns,TREATS,Rect2(414,789,401,434),x,[287,212,118,394][i],[74,59,43,48][i],90)
		prop(garden,TREATS,ROSES,640+side*241,634,122,93)
	prop(florist,FURNITURE,Rect2(0,187,625,339),640,818,760,68)
	for i in 3:
		var x=417+218*i
		prop(florist,TREATS,Rect2(0,448,423,313),x,578,155,75)
		arrangements.append(prop(florist,TREATS,ROSES,x,544,168 if i==1 else 147,95))
		prop(meadow,FURNITURE,Rect2(629,775,623,305),x,590,225,1)
		garden_roses.append(prop(meadow,TREATS,ROSES,x,515,106,11))
	friend=prop(meadow,TREATS,Rect2(818,783,432,469),635,525,191,54)
	cake=prop(meadow,TREATS,FOOD[1],724,564,112,79)
	for x in [359,915]:prop(meadow,TREATS,Rect2(414,789,401,434),x,330,101,24)
	prop(dining,FURNITURE,Rect2(632,69,619,459),640,657,408,-58)
	prop(dining,FURNITURE,Rect2(0,187,625,339),640,793,653,65)
	prop(dining,TREATS,Rect2(0,448,423,313),640,568,130,73)
	prop(dining,TREATS,Rect2(430,425,394,346),495,566,107,82)
	prop(dining,TREATS,Rect2(846,421,405,348),811,563,122,83)
	prop(dining,TREATS,Rect2(0,778,413,473),394,531,107,76)
	for i in 3:
		dishes.append(prop(dining,TREATS,FOOD[i],640,542,[108,102,121][i],91))
		bites.append(prop(dining,TREATS,FOOD[i],640,0,23,110))
	prop(bedroom,FURNITURE,Rect2(632,69,619,459),640,556,594,-71)
	blanket=prop(bedroom,FURNITURE,Rect2(0,766,624,358),640,767,615,63)
	bunny=prop(bedroom,TREATS,Rect2(818,783,432,469),823,537,147,45)
	lantern=prop(bedroom,TREATS,Rect2(414,789,401,434),414,454,102,34)

func build_castle():
	# The two drums line up with their matching spires. The hall sits behind
	# the foreground gate and the last flag locks onto the central clock.
	prop(garden,FURNITURE,Rect2(629,775,623,305),640,705,630,-168)
	var gate=Rect2(22,146,584,425)
	prop(garden,CASTLE,gate,640,651,274,72)
	for x in [458,822]:block(Rect2(850,250,219,360),x,620,134,32)
	block(Rect2(691,1136,501,114),640,493,330,-19)
	for x in [458,822]:block(Rect2(850,0,219,251),x,401,134,33)
	block(Rect2(691,713,501,425),640,419,330,-18)
	for x in [532,748]:block(Rect2(189,613,251,640),x,591,120,59)
	block(Rect2(691,613,501,101),640,140,330,-16)

static func make_costume():
	var material=ShaderMaterial.new()
	material.shader=preload("res://costume.gdshader")
	material.set_shader_parameter("hair_mask",preload("res://assets/comet/hair.svg"))
	material.set_shader_parameter("sisters",SHEETS.sisters)
	material.set_shader_parameter("violet",SHEETS.violet)
	return material

static func apply_outfit(material,data):
	var dress=int(data.dress)
	var outfit=Gowns.SETS[dress]
	var rect=Gowns.region(outfit)
	material.set_shader_parameter("hair_cell",Vector2(dress%3,dress/3))
	material.set_shader_parameter("portrait_span",Vector2(rect.position.x,rect.size.x))
	material.set_shader_parameter("gown",SHEETS[outfit.sheet])
	material.set_shader_parameter("face_origin",outfit.face)
	material.set_shader_parameter("native_hair",outfit.hair)
	material.set_shader_parameter("right_side",outfit.side==1)
	for key in ["hair","crown","sticker","cheek"]:material.set_shader_parameter(key,int(data.get(key,0)))
	material.set_shader_parameter("rouge",Color(TINT[int(data.get("cheek",0))]))
	material.set_shader_parameter("gloss",Color(TINT[int(data.get("lips",0))]))

func show_room(w,data,room,animate=false):
	still=w.low
	var outside=room=="build"
	var mirror=room=="make"
	var kitchen=room=="eat"
	var bed=room=="bed"
	var seated=bed and data.sleep>=2
	asleep=bed and data.sleep==3
	w.driver.hide()
	w.target.hide()
	w.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	w.cam.size=8.
	w.cam.transform=Transform3D(Basis.IDENTITY,Vector3(0,4,18))
	w.cam.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	w.cam.environment.tonemap_exposure=1.
	w.cam.environment.fog_enabled=false
	w.sun.shadow_enabled=false
	mural.albedo_texture=PLATES[room]
	mural.uv1_scale=Vector3(1.,.497 if kitchen or bed else 1.,1.)
	mural.uv1_offset=Vector3(0,.502 if bed else (.001 if kitchen else 0.),0)
	mural.albedo_color=MOONLIGHT if asleep else Color.WHITE
	garden.visible=outside
	lanterns.visible=outside and festival and data.built==9
	if lanterns.visible:mural.albedo_color=Color("8987bf")
	dining.visible=kitchen
	bedroom.visible=seated
	florist.visible=room=="flowers"
	meadow.visible=room=="rabbit"
	doll.visible=not outside and not meadow.visible
	var height=20.42 if mirror else (9.28 if kitchen or florist.visible else (8.51 if seated else 5.77))
	var top=.81 if mirror or kitchen or florist.visible else (1.36 if seated else 1.08)
	doll.mesh.size=Vector2(.75,1.)*height
	doll.position=Vector3(0,8.-top-height*.5,0)
	mouth=doll.position+Vector3(0,height*.337,1.3)
	apply_outfit(costume,data)
	costume.set_shader_parameter("hem",.445 if seated else (.497 if kitchen or florist.visible else 1.))
	costume.set_shader_parameter("night",bed and data.sleep>=1)
	costume.set_shader_parameter("asleep",asleep)
	costume.set_shader_parameter("makeup",not bed)
	for m in roofs:
		m.set_shader_parameter("dye",data.roof!=0)
		m.set_shader_parameter("roof",Color(GARLAND[int(data.roof)]))
	latest=null
	for j in pieces.size():
		var part=pieces[j]
		part.visible=j<data.built
		part.position.y=part.get_meta("rest")
		if outside and j==data.built-1:latest=part
	var here=HOPS[int(data.hops)]
	for i in 3:
		var flower=arrangements[i]
		flower.visible=i<data.flowers.size()
		flower.position.y=flower.get_meta("rest")
		garden_roses[i].visible=flower.visible and here!=i
		if not flower.visible:continue
		var color=int(data.flowers[i])
		for rose in [flower,garden_roses[i]]:
			rose.material_override.set_shader_parameter("petals",true)
			rose.material_override.set_shader_parameter("dye",color!=0)
			rose.material_override.set_shader_parameter("roof",Color(PARTY[color]))
		if florist.visible and i==data.flowers.size()-1:latest=flower
	friend.position.x=(417+218*here-640)*.01
	friend.position.y=friend.get_meta("rest")
	cake.visible=data.hops==HOPS.size()-1
	for item in bedroom.get_children():
		item.material_override.set_shader_parameter("light",MOONLIGHT if asleep else Color.WHITE)
	lantern.visible=not asleep
	tucking=animate and seated and data.sleep==2 and not still
	blanket.position.y=blanket.get_meta("rest")
	bunny.position.y=bunny.get_meta("rest")
	spoon.visible=kitchen and data.meal in [2,3] and animate and not still
	meal=null
	for i in 3:
		var selected=i==int(data.food)
		bites[i].visible=selected and spoon.visible
		if selected:bite=bites[i]
		var dish=dishes[i]
		dish.visible=kitchen and selected and data.meal in [1,2]
		if dish.visible:
			var amount=.65 if data.meal==2 else 1.
			dish.scale=Vector3.ONE*amount
			dish.position.y=dish.get_meta("rest")-dish.mesh.size.y*(1.-amount)*.5
			meal=dish
	elapsed=0. if animate and not still else 1.
	advance(0.)

func sway_lamps(group,dt):
	if still:return
	lantern_time=fmod(lantern_time+dt,TAU*2.)
	for lamp in group.get_children():
		var phase=lamp.get_index()*2.4
		lamp.position.y=lamp.get_meta("rest")+.083*sin(lantern_time*1.5+phase)
		lamp.rotation.z=.086*cos(lantern_time+phase)

func advance(dt):
	if lanterns.visible:sway_lamps(lanterns,dt)
	if still or elapsed>=1.:return
	elapsed=minf(1.,elapsed+dt*1.18)
	if latest:
		latest.position.y=latest.get_meta("rest")+1.44*(1.-smoothstep(0.,.82,elapsed))-.039*sin(PI*clampf((elapsed-.82)/.18,0.,1.))
	if meadow.visible:
		friend.position.y=friend.get_meta("rest")+.64*sin(PI*elapsed)
	if tucking:
		var remaining=1.-smoothstep(.0,.91,elapsed)
		blanket.position.y=blanket.get_meta("rest")-1.32*remaining
		bunny.position.y=bunny.get_meta("rest")-.68*remaining
		costume.set_shader_parameter("hem",.445+.155*remaining)
	if spoon.visible:
		var reach=smoothstep(0.,.62,elapsed)-smoothstep(.69,1.,elapsed)
		spoon.position=Vector3(0,2.91,1.12).lerp(mouth,reach)
		spoon.position.x=.47*sin(PI*reach)
		spoon.rotation.z=.32*sin(PI*reach)
		bite.position=spoon.position+Vector3(0,.096,.054)
		bite.visible=elapsed<.62
		if elapsed>=1.:spoon.hide()
	elif meal:
		meal.position.y=meal.get_meta("rest")+.16*sin(PI*elapsed)
