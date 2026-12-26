extends RefCounted
# Bake static props into instanced meshes by district. No object creation while driving.
const WHITE="fff9ed"
const INK="172f50"
const YELLOW="ffbf23"
const RED="ff563b"
const MINT="1ae5db"
const GROUND=["f9d484","9cb638","63bb93","43cbdb","e89154","535697","dbf2ff","72c658"]
var batches={}
var shapes={}
var foliage=ShaderMaterial.new()
enum {PALM,MAPLE,PINE,VILLA,LIGHTHOUSE,CABIN,ROCK,MILL,OAK}

func wayside(kind,x,h,z=0.,bottom=-.24):
	# Pack the exact bounds of each hand-placed atlas tile into the instance.
	var col=kind%3
	var row=kind/3
	var left=[2.,421.,838.][col]
	var top=[0.,412.,831.][row]
	var region=Color(left/1254.,top/1254.,413./1254.,[405.,411.,420.][row]/1254.)
	prop(x,bottom+h*.5,z,Vector3(h,h,1.),region,"foliage")
var strips=SurfaceTool.new()
var w
var route
var canyon
var base=Transform3D.IDENTITY

func prop(x,y,z,dims,color,kind="box",rot=Vector3.ZERO):
	if not batches.has(kind):batches[kind]=[]
	var pose=base*Transform3D(Basis.from_euler(rot).scaled_local(dims),Vector3(x,y,z))
	batches[kind].append([pose,Color(color)])

func flush(material):
	for kind in batches:
		var rows=batches[kind]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=kind!="foliage"
		mm.use_custom_data=kind=="foliage"
		mm.mesh=shapes[kind]
		mm.instance_count=rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			if kind=="foliage":mm.set_instance_custom_data(i,rows[i][1])
			else:mm.set_instance_color(i,rows[i][1])
		var batch=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.material_override=foliage if kind=="foliage" else material
		if kind in ["mesa","spire"]:batch.material_override=canyon.stone
		if kind=="foliage":
			batch.extra_cull_margin=16.
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end=405 if kind in ["mesa","spire"] else 277
		w.scenery.add_child(batch)
	batches.clear()

func strip(a,b,x1,y1,x2,y2,color):
	var l=Vector3(x1,y1,0)
	var r=Vector3(x2,y2,0)
	var v=[a*l,b*l,b*r,a*r]
	strips.set_color(Color(color))
	strips.set_normal(Vector3.UP)
	var asphalt=float(y1>=0. and y1<.011 and y2==y1)
	for i in [0,1,2,0,2,3]:
		strips.set_uv(Vector2(asphalt,x1 if i<2 else x2))
		strips.add_vertex(v[i])

func build(world,coast):
	w=world
	route=coast
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.84
	prepare_foliage(coast.route_id==coast.Route.NIGHT)
	shapes.box=BoxMesh.new()
	var ball=SphereMesh.new()
	ball.radial_segments=16
	ball.rings=8
	shapes.ball=ball
	for kind in ["cone","tower"]:
		var mesh=CylinderMesh.new()
		mesh.radial_segments=10
		mesh.top_radius=.04 if kind=="cone" else .47
		mesh.height=1.
		shapes[kind]=mesh
	var sea=w.make(w.scenery,Vector3(0,-1.1,0),Vector3(2680,1,2680),"12b8d0")
	var water=ShaderMaterial.new()
	water.shader=preload("res://ocean.gdshader")
	water.set_shader_parameter("still_water",w.low)
	water.set_shader_parameter("climate",coast.route_id)
	sea.material_override=water
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step=route.length/960.
	if route.route_id==route.Route.CANYON:
		canyon=preload("res://canyon.gd").new()
		w.scenery.add_child(canyon)
		canyon.setup(self,step)
	var frame=route.frame(0)
	for stop in 8:
		var section=route.districts[stop]
		var soil=("89ad63" if section==7 else "db8755") if canyon else GROUND[section]
		for j in 120:
			var i=stop*120+j
			var next=route.frame((i+1)*step)
			var mid=route.frame((i+.5)*step)
			base=mid
			strip(frame,next,-8.3,0,8.3,0,"354453" if section!=5 else "222446")
			for line in [-5.13,-3.37,-.87,.87,3.37,5.13]:
				strip(frame,next,line-.204,.009,line+.204,.009,"324050" if section!=5 else "26284a")
			if i%3==0:
				for s in [-1,1]:strip(frame,next,s*2.65-.085,.022,s*2.65+.085,.022,WHITE)
			for s in [-1,1]:
				var x=s*7.6
				strip(frame,next,x-.12,.026,x+.12,.026,YELLOW)
				strip(frame,next,x-.48,.026,x-.36,.026,WHITE)
				var edge=route.COLORS[route.stop_index(stop)] if j%6<3 else WHITE
				prop(s*8.23,.37,0,Vector3(.54,.76,step*1.18),edge)
				prop(s*8.22,.773,0,Vector3(.45,.056,step*1.18),"dce7f1")
				if j%4==0:
					prop(s*8.23,1.04,0,Vector3(.32,.67,.35),INK)
					prop(s*8.23,1.216,.186,Vector3(.24,.159,.04),YELLOW)
				if section!=3:
					var a=9. if section==0 and s>0 else 31.
					strip(frame,next,minf(0,s*a),-.17,maxf(0,s*a),-.17,soil)
					var drop=-53.
					strip(frame,next,minf(s*a,s*(a+9)),drop if s<0 else -.17,maxf(s*a,s*(a+9)),-.17 if s<0 else drop,soil)
			# Scenery stands upright even on grades.
			base.basis=Basis(Vector3.UP,atan2(mid.basis.z.x,mid.basis.z.z))
			scene(stop,j)
			frame=next
		flush(paint)
	for i in 16:
		base=route.frame((i+.65)*route.length/16.)
		for j in 3:
			for s in [-1,1]:
				prop(s*1.32,.043,j*1.45,Vector3(2.96,.055,.66),MINT,"box",Vector3(0,-s*.43,0))
	base=route.frame(0)
	for j in 26:
		for row in 2:prop((j-12.5)*.58,.034,row*.58,Vector3(.58,.04,.58),WHITE if (j+row)%2 else INK)
	flush(paint)
	var surface=MeshInstance3D.new()
	surface.mesh=strips.commit()
	var terrain=ShaderMaterial.new()
	terrain.shader=preload("res://asphalt.gdshader")
	terrain.set_shader_parameter("stretch",true)
	terrain.set_shader_parameter("climate",route.route_id)
	surface.material_override=terrain
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.scenery.add_child(surface)
	pickups()

func scene(stop,j):
	var section=route.districts[stop]
	var accent=route.COLORS[route.stop_index(stop)]
	if j==7:
		for s in [-1,1]:
			prop(8.4*s,3.85,0,Vector3(.9,7.9,1.2),INK)
			prop(8.4*s,4,.64,Vector3(.39,6.25,.16),accent)
		prop(0,7.36,0,Vector3(18.1,2.21,1.2),INK)
		for s in [-1,1]:
			for n in 5:prop(s*(4.35+n*.97),7.38,.63,Vector3(.7,1.43,.14),WHITE if n%2 else accent,"box",Vector3(0,0,s*.29))
		var sign=Label3D.new()
		sign.font_size=104
		sign.pixel_size=.013
		sign.outline_size=0
		sign.text="0%d   /   08"%(route.stop_index(stop)+1)
		sign.transform=base.translated_local(Vector3(0,7.35,.71))
		w.scenery.add_child(sign)
	if canyon:
		canyon.scene(self,stop,j)
		return
	if section in [1,6,7] and j==52:
		prop(-28,23,0,Vector3(4,3,4),"945129")
		for k in 8:
			var a=k*TAU/8.
			prop(-28+4*sin(a),34,4*cos(a),Vector3(6.1,16,6.1),YELLOW if k%2 else RED,"ball")
			prop(-28+1.61*sin(a),26,1.61*cos(a),Vector3(.14,6,.14),INK)
	for s in [-1,1]:
		var x=s*(16+((j*37)%10))
		landmark(section,j,s)
		if route.route_id==route.Route.SNOW:
			if j%14==5 and section!=3 and section!=5:
				snowman(s*11.9,j)
			if j%8==1 and section in [1,6,7]:
				for n in 3:
					var h=3.+(n+j)%5
					prop(s*(19.+n*1.6),h*.45,-2.,Vector3(1.4,h,1.4),"8adcfb" if n!=1 else "b4edff","cone",Vector3(0,0,(n-1)*.21))
		elif route.route_id==route.Route.NIGHT and section!=5:
			if j%6==1:lantern(s,j)
			if j%4==2 and section in [1,7]:
				for k in 5:
					var a=k*TAU/5.
					prop(s*(11.5+sin(a)*1.05),1.01,cos(a)*1.05,Vector3(1.71,1.68,1.71),"f593bd" if j%8==2 else "d59bf7","ball")
				prop(s*11.5,1.6,0,Vector3(1.4,1.56,1.4),YELLOW,"ball")
		match section:
			0:
				if s<0:
					if j%4==0:wayside(PALM,-15-j%5,8.2+j%3)
					if j%11==3:wayside(VILLA,-25,10+j%3)
				if s>0 and j%9==0:
					prop(25,-5,0,Vector3(16,6,17),"e8ba75","ball")
					for k in 3:prop(16+k*3,-4.3,k,Vector3(.31,.11,3.2),WHITE)
				if s>0 and j in [34,96]:
					prop(49,-3,0,Vector3(15,3.8,6),INK,"ball")
					prop(49,5,0,Vector3(.35,16,.32),WHITE)
					for k in 8:
						prop(45+k*.4,1+k*1.56,0,Vector3(7.34-k*.92,1.58,.22),RED if k in [3,4] else WHITE)
				if s>0 and j in [14,74]:
					prop(27,-6,0,Vector3(26,13,30),"479d73","ball")
					wayside(LIGHTHOUSE,27,22.,0.,-.7)
			1,6,7:
				if j%3==0:
					var kind=MAPLE if section==1 else (PINE if section==6 else OAK)
					wayside(kind,s*(17+j%5),7.5+(j*7+s)%6)
					if section!=7:wayside(kind,s*(27+j%5),10+j%6,-4.)
				if section==7 and j%36==10:wayside(MILL,s*23,15.)
				if section in [1,7] and j%2:
					for k in 3:
						prop(s*(10.+k*1.15),.49,k*.8,Vector3(1.8,1.86,1.8),"368e4b" if k<2 else "63ac39","ball")
						prop(s*(10.+k*1.17),1.47,k*.8,Vector3(.63,.65,.63),WHITE if k%2 else YELLOW,"ball")
				if section==7 and j%28==6:
					prop(s*25,9.5,0,Vector3(2.17,20,2.17),WHITE,"tower")
					var rotor=Node3D.new()
					rotor.transform=base.translated_local(Vector3(s*25,19,1.75))
					w.scenery.add_child(rotor)
					route.rotors.append(rotor)
					for n in 3:
						var a=TAU*n/3+j*.12
						w.make(rotor,Vector3(-5*sin(a),5*cos(a),0),Vector3(1.48,10,.45),WHITE).rotation.z=a
					w.make(rotor,Vector3.ZERO,Vector3(2.6,2.6,2.6),RED,"ball")
			2:
				if j%9==0:wayside(PALM,s*13,7.4)
				if j%5==1:
					var h=11+(j*7+s*3)%25
					var face=["ee6359","0ba7b7","4776db","f7983e","9067b8"][j%7%5]
					prop(x,h*.5,0,Vector3(10,h,12),face)
					for k in range(3,h,3):
						prop(x,k,0,Vector3(10.24,1.58,12.28),INK)
						for column in 4:
							prop(x-3.9+column*2.6,k,6.18,Vector3(1.95,1.1,.19),YELLOW if (column+k)%5==0 else "32c0df")
					for z in [-4,-2,0,2,4]:
						prop(x-5.19*s,h*.5,z,Vector3(.32,h,.35),WHITE)
					prop(x,h,0,Vector3(10.7,.64,12.7),WHITE)
			3:
				if j%20==0:
					prop(s*9,8,0,Vector3(2.1,33,2.3),RED)
					if s==1:prop(0,22,0,Vector3(18.5,2.3,2.6),RED)
				var y=3+18*pow((j%20-10)/10.,2)
				prop(s*9,y*.5,0,Vector3(.18,y,.18),WHITE)
				prop(s*9,y,0,Vector3(.42,.43,5.25),RED,"box",Vector3(atan((j%20-10)*.113),0,0))
			4:
				if j%6==0:wayside(ROCK,s*(23+j%4),18+j%9)
				if j%35==15 and s==1:prop(0,15,0,Vector3(38,7,11),"d86734","tower")
			5:
				if j in range(10,106):
					prop(s*10,4,0,Vector3(2,9,4.6),INK)
					if s==1:prop(0,9,0,Vector3(23,2.4,4.6),"272950")
					for k in 4:
						prop(s*(1+(j*13+k*7)%69*.1),7.77,(k-2)*.84,Vector3(.11,.092,.33),WHITE if k%2 else MINT)
					prop(s*8.925,1.64,0,Vector3(.25,.147,4.68),"74befe")
					if j%3==1:
						var c=MINT if j%18<9 else "f389ff"
						prop(s*8.91,4,0,Vector3(.29,8,.52),c)
						prop(s*5,7.7,0,Vector3(8,.22,.52),c)

func snowman(x,j):
	for i in 2:
		prop(x,1.25+1.95*i,0,Vector3.ONE*(2.7-i*.6),"f4fcff","ball")
	var scarf="f54348" if j%3 else "725fda"
	prop(x,2.4,0,Vector3(2.15,.38,2.15),scarf,"tower")
	prop(x+.44,1.87,1.,Vector3(.48,1.24,.28),scarf)
	prop(x,4.08,0,Vector3(2.42,.17,2.42),INK,"tower")
	prop(x,4.59,0,Vector3(1.7,1.,1.7),INK,"tower")
	prop(x,4.36,0,Vector3(1.74,.28,1.74),scarf,"tower")
	for side in [-1,1]:
		prop(x+side*.39,3.34,.93,Vector3.ONE*.26,INK,"ball")
		prop(x+side*1.51,1.94,0,Vector3(.13,1.78,.13),"895132","tower",Vector3(0,0,-side*.92))
	prop(x,3.09,1.31,Vector3(.43,1.05,.43),"ff793c","cone",Vector3(PI*.5,0,0))

func lantern(s,j):
	var x=s*10.
	prop(x,3.3,0,Vector3(.18,6.8,.18),INK,"tower")
	prop(x-s*.76,6.6,0,Vector3(2.1,.2,.2),YELLOW)
	x-=s*1.35
	prop(x,5.3,0,Vector3(1.42,1.91,1.42),"ff6492" if j%12==1 else "ffbd67","ball")
	for h in [4.48,6.14]:prop(x,h,0,Vector3(.87,.27,.87),YELLOW,"tower")
	prop(x,4.,0,Vector3(.18,.9,.18),RED,"tower")
	for n in 3:
		prop(s*(18+n*5),10+(j+n*17)%13,n*2,Vector3(1.2,1.63,1.2),"ffe6a2" if n else "ffa2bb","ball")

func landmark(section,j,s):
	# Static details share the same district batches as the terrain and rails.
	var x=12.7*s
	match section:
		0:
			if s<0 and j%9==3:
				prop(x,1.65,0,Vector3(.111,3.4,.111),WHITE,"tower")
				prop(x,3.31,0,Vector3(5.,1.58,5.),RED if j%2 else "28dace","cone")
				prop(x,3.7,0,Vector3(2.92,.96,2.92),WHITE,"cone")
				for z in [-1.28,1.28]:
					prop(x,.38,z,Vector3(2.36,.29,.97),WHITE)
					prop(x-.98,.85,z,Vector3(1.16,.24,.98),YELLOW,"box",Vector3(0,0,-.97))
			if s>0 and j%14==5:
				prop(28,-2.,0,Vector3(16,6,13),"b19578","ball")
				prop(28,.65,0,Vector3(12,2.7,9),"409c69","ball")
		1,6:
			if j%22==7:wayside(CABIN if section==6 else VILLA,s*17,8.5)
			if section==6 and j%2==1:
				prop(s*12,0,0,Vector3(5,2.3+j%3,5),WHITE,"ball")
				if j%8==1:wayside(PINE,s*31,17+j%8)
		2,3:
			if j%8==2:
				prop(s*9.55,3.8,0,Vector3(.29,7.8,.29),INK,"tower")
				prop(s*8.73,7.64,0,Vector3(1.93,.23,.31),INK)
				prop(s*7.81,7.54,0,Vector3(1.52,.21,.56),WHITE)
				if section==2:prop(s*9.64,5.09,0,Vector3(.18,3.,1.15),RED if j%3 else MINT)
			if section==3 and j%20==0:
				prop(s*4.4,17.53,0,Vector3(12.15,.584,1.7),RED,"box",Vector3(0,0,-s*.787))
				prop(s*9,24.61,0,Vector3(.77,.55,.92),YELLOW)
		4:
			if j%7==2:
				prop(x,1.54,0,Vector3(.73,3.67,.73),"239879","tower")
				for k in [-1,1]:
					prop(x+k*.49,1.18+k*.25,0,Vector3(.58,1.57,.58),"298759","tower",Vector3(0,0,-k*.87))
					prop(x+k*1.01,2.12+k*.38,0,Vector3(.56,1.16,.56),"239879","tower")
				prop(x,3.47,0,Vector3(.46,.43,.46),RED,"ball")
		7:
			if j%2==0:
				prop(x,.76,0,Vector3(.29,1.82,.29),WHITE)
				for k in [.54,1.23]:prop(x,k,0,Vector3(.14,.19,route.length/435.),WHITE)
			if j%13==3:
				prop(x*1.22,1.21,0,Vector3(2.19,1.72,1.85),WHITE,"ball")
				prop(x*1.22-s*.66,1.47,.81,Vector3(.94,1.1,.91),INK,"ball")
				for leg in [-1,1]:
					prop(x*1.22+leg*.55,.39,0,Vector3(.27,.93,.33),INK)
					prop(x*1.22-s*.66+leg*.19,1.62,1.24,Vector3(.13,.13,.13),WHITE,"ball")

func pickups():
	var star=SurfaceTool.new()
	star.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		for i in 10:
			star.set_color(Color("e5720b" if layer==0 else ("fff779" if i%2 else "ffca15")))
			star.set_normal(Vector3.BACK)
			star.add_vertex(Vector3(0,0,.41*layer))
			for k in [i,i+1]:
				var r=(1.4 if k%2==0 else .71)*(1. if layer==0 else .81)
				star.add_vertex(Vector3(sin(k*PI/5)*r,cos(k*PI/5)*r,layer*.12))
	var mesh=star.commit()
	var gold=StandardMaterial3D.new()
	gold.vertex_color_use_as_albedo=true
	gold.vertex_color_is_srgb=true
	gold.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in route.PICKS:
		var item=MeshInstance3D.new()
		item.mesh=mesh
		item.material_override=gold
		var x=[0,3.9,0,-3.9,0][i%5]
		item.transform=route.frame((i+.5)*route.length/route.PICKS).translated_local(Vector3(x,1.65,0))
		item.visibility_range_begin=8.
		item.visibility_range_end=140
		item.scale=Vector3.ONE*.69
		route.pickups.add_child(item)
		route.stars.append(item)

func prepare_foliage(night):
	foliage.shader=preload("res://wayside.gdshader")
	foliage.set_shader_parameter("models",preload("res://assets/comet/wayside.png"))
	shapes.foliage=QuadMesh.new()
	shapes.foliage.size=Vector2.ONE
	foliage.set_shader_parameter("night",night)

func border(world):
	w=world
	prepare_foliage(w.zone=="city")
	var count=32 if w.low else 64
	var types={"track":[PALM,OAK,VILLA],"city":[OAK,MAPLE,VILLA],"stunt":[PINE,ROCK,CABIN],"blocks":[MAPLE,OAK,MILL]}[w.zone]
	for i in count:
		var a=TAU*i/count
		base=Transform3D(Basis(Vector3.UP,a),Vector3.ZERO)
		wayside(types[i%3],0,6.+(i*7)%6,74.+i%5,-.14)
	if w.zone=="blocks":
		base=Transform3D.IDENTITY
		for side in [-1,1]:
			for i in 7:wayside(types[i%3],side*(18.+i%3),6.+i%4,-9.*i,-.2)
	flush(null)
