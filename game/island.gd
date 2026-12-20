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
var strips=SurfaceTool.new()
var w
var route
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
		mm.use_colors=true
		mm.mesh=shapes[kind]
		mm.instance_count=rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_color(i,rows[i][1])
		var batch=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.material_override=material
		batch.visibility_range_end=470
		w.scenery.add_child(batch)
	batches.clear()

func strip(a,b,x1,y1,x2,y2,color):
	var l=Vector3(x1,y1,0)
	var r=Vector3(x2,y2,0)
	var v=[a*l,b*l,b*r,a*r]
	strips.set_color(Color(color))
	strips.set_normal(Vector3.UP)
	for i in [0,1,2,0,2,3]:strips.add_vertex(v[i])

func build(world,coast):
	w=world
	route=coast
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.84
	shapes.box=BoxMesh.new()
	var ball=SphereMesh.new()
	ball.radial_segments=10
	ball.rings=5
	shapes.ball=ball
	for kind in ["cone","tower"]:
		var mesh=CylinderMesh.new()
		mesh.radial_segments=10
		mesh.top_radius=.04 if kind=="cone" else .47
		mesh.height=1.
		shapes[kind]=mesh
	w.make(w.scenery,Vector3(0,-1.1,0),Vector3(2680,1,2680),"12b8d0")
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step=route.length/960.
	var frame=route.frame(0)
	for section in 8:
		for j in 120:
			var i=section*120+j
			var next=route.frame((i+1)*step)
			var mid=route.frame((i+.5)*step)
			base=mid
			strip(frame,next,-8.3,0,8.3,0,"374861" if section!=5 else "283057")
			if i%3==0:
				for s in [-1,1]:strip(frame,next,s*2.65-.085,.022,s*2.65+.085,.022,WHITE)
			for s in [-1,1]:
				var x=s*7.6
				strip(frame,next,x-.12,.026,x+.12,.026,YELLOW)
				strip(frame,next,x-.48,.026,x-.36,.026,WHITE)
				var edge=route.COLORS[section] if j%6<3 else WHITE
				prop(s*8.23,.37,0,Vector3(.54,.76,step*1.18),edge)
				if j%4==0:prop(s*8.23,1.04,0,Vector3(.32,.67,.35),INK)
				if section!=3:
					var a=9. if section==0 and s>0 else 31.
					strip(frame,next,minf(0,s*a),-.17,maxf(0,s*a),-.17,GROUND[section])
					var drop=-53.
					strip(frame,next,minf(s*a,s*(a+9)),drop if s<0 else -.17,maxf(s*a,s*(a+9)),-.17 if s<0 else drop,GROUND[section])
			# Scenery stands upright even on grades.
			base.basis=Basis(Vector3.UP,atan2(mid.basis.z.x,mid.basis.z.z))
			scene(section,j)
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
	surface.material_override=paint
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.scenery.add_child(surface)
	pickups()

func scene(section,j):
	var accent=route.COLORS[section]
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
		sign.text="0%d   /   08"%(section+1)
		sign.transform=base.translated_local(Vector3(0,7.35,.71))
		w.scenery.add_child(sign)
	if section in [1,6,7] and j==52:
		prop(-28,23,0,Vector3(4,3,4),"945129")
		for k in 8:
			var a=k*TAU/8.
			prop(-28+4*sin(a),34,4*cos(a),Vector3(6.1,16,6.1),YELLOW if k%2 else RED,"ball")
			prop(-28+1.61*sin(a),26,1.61*cos(a),Vector3(.14,6,.14),INK)
	if j%16==4:
		for side in [-1,1]:
			for n in 3:prop(side*(92+n*8),41+n%2*3,0,Vector3(28,9+n%2*6,18),WHITE,"ball")
	if j%8==0:
		prop(-73,-6,0,Vector3(68,52+j%29,69),"55ae98" if section!=6 else "a4cae7","ball")
		if section not in [0,3]:prop(75,-12,0,Vector3(66,61+j%35,70),"56a698" if section!=6 else "a4cae7","ball")
	for s in [-1,1]:
		var x=s*(16+((j*37)%10))
		match section:
			0:
				if s<0 and j%4==0:
					prop(x,2.5,0,Vector3(.75,6,.75),"8e5037","tower")
					for k in 5:
						var a=k*TAU/5.
						prop(x+2*sin(a),5.7,2*cos(a),Vector3(1.55,1,6.3),"12a56f" if k%2 else "68cb49","ball",Vector3(.32,a,0))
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
					for k in 5:prop(27,1.75+k*3.45,0,Vector3(6-k*.5,3.5,6-k*.5),RED if k%2 else WHITE,"tower")
					prop(27,17.7,0,Vector3(6,.87,6),INK,"tower")
					prop(27,19.4,0,Vector3(3.9,3,3.9),YELLOW,"tower")
					prop(27,22,0,Vector3(6.3,3,6.3),RED,"cone")
			1,6,7:
				if j%3==0:
					var h=6+j%7
					prop(x,1.75,0,Vector3(.82,4,.82),"82412b","tower")
					if section==1:prop(x,5,0,Vector3(6,h,6),["ffac25","f95330","fa7917"][j%5%3],"ball")
					else:
						for k in 3:
							prop(x,3+k*2,0,Vector3(6-k,6,6-k),WHITE if section==6 and k>0 else "078969","cone")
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
				if j%4==0:
					var h=16+j%15
					for k in 4:prop(x+s*k*1.3,h*(k+.5)/4,0,Vector3(13-k*1.66,h/4.+.5,16-k),["bd5031","eb8441","e3663a","efab62"][k],"tower")
				if j%35==15 and s==1:prop(0,15,0,Vector3(38,7,11),"d86734","tower")
			5:
				if j in range(10,106):
					prop(s*10,4,0,Vector3(2,9,4.6),INK)
					if s==1:prop(0,9,0,Vector3(23,2.4,4.6),"272950")
					if j%3==1:
						var c=MINT if j%18<9 else "f389ff"
						prop(s*8.91,4,0,Vector3(.29,8,.52),c)
						prop(s*5,7.7,0,Vector3(8,.22,.52),c)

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
		item.visibility_range_end=165
		w.scenery.add_child(item)
		route.stars.append(item)
