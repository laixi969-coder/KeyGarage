extends Node3D
# All stone, railings and vegetation use the road's existing district batches.
# Only the balloons are individual meshes so their baskets stay with the fabric.
const SAND=["f7975c","e16b42","c65233","fcac5b","d96741"]
const HONEY="ffaf31"
const BONE="fff3c6"
const TEAL="153952"
const STRIPES=[["db2551","ff6939","ffce51","ffddaa"],["158fb0","22b9b0","f4f1bc","ffb232"],["7549bd","f76388","ffc44a","fff1d7"]]
var stone=ShaderMaterial.new()
var trip
var balloons=[]
var fabrics=[]
var step:float

func setup(road,spacing):
	step=spacing
	trip=road.route
	stone.shader=preload("res://canyon.gdshader")
	road.shapes.mesa=formation()
	road.shapes.spire=formation(true)
	for colors in STRIPES:fabrics.append(envelope(colors))
	set_process(not road.w.low)

func _process(_delta):
	# This clock stops even if the window remains visible under a pause menu.
	for i in balloons.size():
		var item=balloons[i]
		var phase=trip.clock*.57+2.92*i
		item.position.y=item.get_meta("altitude")+sin(phase)*1.32
		item.rotation.z=.042*sin(phase*.62)

func face(st,a,b,c,color=Color.WHITE):
	var n=(c-a).cross(b-a)
	if n.length_squared()<.0000000001:return
	st.set_normal(n.normalized())
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func ring(count,y,r,phase,uneven=0.):
	var circle=[]
	for i in count:
		var a=TAU*i/count
		var point=Vector3(cos(a),0,sin(a))*r*(1.+uneven*(.064*sin(3*a+phase)+.093*cos(7*a-phase)))
		point.y=y
		circle.append(point)
	return circle

func formation(thin=false):
	# Eroded apron, resistant cap rock and an irregular rim. Each ring is
	# part of one manifold mesh to keep the silhouettes clean at road level.
	var profile=[[0.,.55],[.39,.48],[.62,.4],[.69,.31],[.8,.292],[.87,.26],[.89,.28],[.98,.263],[1.,.22],[1.,0.]]
	if thin:profile=[[0.,.5],[.34,.42],[.49,.25],[.59,.22],[.62,.25],[.69,.23],[.72,.18],[.91,.15],[.937,.185],[1.,.167],[1.,0.]]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prior=[]
	for j in profile.size():
		var row=ring(13,profile[j][0],profile[j][1],.16*j,1.)
		if prior:
			for i in row.size():
				face(st,prior[i-1],prior[i],row[i])
				face(st,prior[i-1],row[i],row[i-1])
		prior=row
	return st.commit()

func envelope(colors):
	# Individual gores with a waist stripe and an inset skirt.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[[1.1,.9],[3.,.96],[5.,1.14],[7.,2.5],[10.,5.22],[11.,5.95],[12.,6.5],[14.,7.14],[16.8,7.31],[19.,6.77],[21.,5.55],[22.5,3.7],[23.15,1.9],[23.32,0.]]
	var prior=[]
	for j in profile.size():
		var row=ring(32,profile[j][0],profile[j][1],0.)
		if prior:
			for i in 32:
				var tone=colors[(i/2)%4]
				if j<2:tone="95432d"
				elif j==2:
					if i%8:continue
					tone=TEAL
				elif j==3 or j==12:tone=colors[0]
				elif j==5:tone=BONE
				var color=Color(tone)
				face(st,prior[i-1],prior[i],row[i],color)
				face(st,prior[i-1],row[i],row[i-1],color)
		prior=row
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled=true
	mat.emission=Color("321509")
	st.set_material(mat)
	return st.commit()

func balloon(p,x,y,size,palette):
	var mesh=MeshInstance3D.new()
	mesh.mesh=fabrics[palette]
	mesh.scale=Vector3.ONE*size
	mesh.position=p.base*Vector3(x,y,0)
	mesh.set_meta("altitude",mesh.position.y)
	mesh.visibility_range_end=360.
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	balloons.append(mesh)

func arch(p):
	# A 20 m opening made from a continuous arc of tapered stone ribs.
	for s in [-1,1]:
		p.prop(s*20.4,-4.,0,Vector3(19.,22.,16.),SAND[1],"mesa")
	for i in 15:
		var a=PI*(i+.5)/15
		var x=cos(a)*14.
		var y=5.+sin(a)*11.
		p.prop(x,y,0,Vector3(5.6,6.7+.8*cos(a*4),9.+sin(i*3)),SAND[1],"box",Vector3(0,0,a-PI*.5))
		p.prop(x,y+2.6,.5,Vector3(8.,3.+sin(i*2),13.),SAND[0],"mesa",Vector3(0,.51*i,0))

func bridge(p,stop,j,s):
	# The spans are measured in slices. Joining each pair of sample points
	# directly keeps the cables continuous around a bend and on an incline.
	var gap=60 if stop==1 else 30
	var top=28. if stop==1 else 17.
	var col=HONEY if stop==1 else "ce4e3f"
	var x=s*9.7
	var v=posmod(j-gap/2,gap)
	var t=v*2./gap-1.
	var y=3.+(top-3.)*t*t
	if not v:
		p.prop(x,.5*top,0,Vector3(1.62,top+3.,2.32),col)
		p.prop(x,top+.62,0,Vector3(1.94,.66,2.64),BONE)
		var drop=p.base.origin.y+3.
		p.prop(x,.5*top,1.2,Vector3(.46,top,.13),BONE)
		p.prop(x,-drop*.5,0,Vector3(3.9,drop,5.),TEAL)
		p.prop(x,-drop*.79,0,Vector3(6.1,drop*.47,6.1),col)
		for n in [0.,.36,.72]:
			p.prop(x,top*n,.0,Vector3(1.89,1.13,2.57),TEAL)
		if s==1:
			p.prop(0,top-1.,0,Vector3(20.,1.8,2.36),col)
			p.prop(0,top-1.08,1.25,Vector3(17.6,.58,.23),BONE)
		for n in [0.,.76]:
			p.prop(s*6.85,top-4.4,n,Vector3(1.09,9.15,.88),col,"box",Vector3(0,0,s*.78))
	if j%2==0:p.prop(x,y*.5,0,Vector3(.14,y,.16),BONE)
	if s==1:
		# This is also the roof when viewed from the lower lane of the figure eight.
		p.prop(0,-.84,0,Vector3(18.4,1.53,step*1.11),TEAL)
		if j%3==0:p.prop(0,-1.74,0,Vector3(19.2,.42,.75),col)
	p.prop(s*9.56,-1.61,0,Vector3(.57,.62,step*1.15),col)
	var rise=3.+(top-3.)*pow(t+2./gap,2)-y
	p.prop(x,y+rise*.5,-step*.5,Vector3(.37,.4,sqrt(step*step+rise*rise)*1.17),col,"box",Vector3(atan2(rise,step),0,0))
	p.prop(s*8.91,-.45,0,Vector3(2.4,.96,step*1.2),TEAL)
	if j%4==0:p.prop(s*8.7,1.22,0,Vector3(.48,.36,.49),BONE,"ball")

func cavern(p,s,j):
	var warm=j%18<9
	var trim="ffaf31" if warm else "ff6644"
	if j<8 or j>111:return
	# Leave pairs of skylights open over the road.
	p.prop(s*10.,3.96,0,Vector3(2.45,9.,step*1.15),"603544")
	if s==1 and j%16>2:p.prop(0,9.45,0,Vector3(23,2.75,step*1.14),"482f47")
	p.prop(s*8.63,1.26,0,Vector3(.26,.23,step*1.17),HONEY)
	if j%3==2:
		p.prop(s*8.65,3.16,0,Vector3(.35,6.3,.7),trim)
		p.prop(s*7.43,7.11,0,Vector3(.46,3.7,.71),trim,"box",Vector3(0,0,s*.83))
		p.prop(s*3.12,7.98,0,Vector3(6.2,.32,.63),BONE)

func garden(p,j,s):
	if j%6==0:
		var x=s*(11.33+j%4*.55)
		for n in 5:
			var a=(n-2)*.49
			p.prop(x+.82*sin(a),.5*cos(a),sin(n*2.),Vector3(.34,1.9,.38),"4d9881" if n%2 else "47836d","cone",Vector3(.16*n,0,-a))
		if j%12==0:p.prop(x,1.3,0,Vector3(.7,.61,.7),"ff584f","ball")
	if j%15==8:
		var x=s*(14.+j%2)
		var h=3.+(j*3+s)%4
		p.prop(x,h*.45,0,Vector3(.96,h,.96),"1c866c","tower")
		p.prop(x,h*.94,0,Vector3(.91,.96,.91),"479763","ball")
		for k in [-1,1]:
			var b=h*(.34+k*.094)
			p.prop(x+.65*k,b,0,Vector3(1.66,.69,.65),"2c8e65")
			p.prop(x+1.22*k,b+.81,0,Vector3(.71,2.,.68),"238c6e","tower")
			p.prop(x+1.22*k,b+1.83,0,Vector3(.69,.67,.69),"359270","ball")
		p.prop(x-1.21,h*.246+2.26,0,Vector3(.53,.58,.53),"ff5061","ball")

func clear_of_road(point,width):
	# The map samples both levels of the figure eight. The broadest foot
	# reaches 0.55 * 1.157 of its scale; reserve an extra lane at bends.
	var position=trip.point(point)
	var limit=pow((width*.64+13.)*trip.map_scale,2)
	for sample in trip.map:
		if position.distance_squared_to(sample)<limit:return false
	return true

func scene(p,index,j):
	var stop=trip.stop_index(index)
	var crossing=stop==5 and p.base.origin.length()<130.
	if stop==2 and (j==19 or j==68 or j==109):arch(p)
	if stop==0 and j==30:balloon(p,-29.,9.,.85,0)
	if stop==7 and j==86:balloon(p,35.,12.,1.04,1)
	if stop==3 and j%10==2:
		balloon(p,(-1. if j%20==2 else 1.)*(18.+j%27),6.+j%13,.83+.12*(j%3),j%3)
	for s in [-1,1]:
		if stop==1 or stop==6:bridge(p,stop,j,s)
		elif stop==4:cavern(p,s,j)
		elif stop==3:
			if j%6==2:
				p.wayside(p.OAK,s*(15+j%5),10.+j%6)
				for n in 3:
					p.prop(s*(10.+n*1.24),.47,n*.73,Vector3(1.82,1.69,1.8),"599a54","ball")
					p.prop(s*(10.+n*1.24),1.37,n*.73,Vector3(.67,.73,.67),HONEY if n else BONE,"ball")
			if j%12==8:p.wayside(p.VILLA,s*25.,9.5)
		else:
			garden(p,j,s)
			if j%5==1:
				var w=2.4+j%4
				p.prop(s*(11.6+.31*w),-.38,0,Vector3(w,1.02+.71*(j%3),w*.65),SAND[j%5],"mesa")
		if crossing:continue
		if not stop in [1,3,6] and (j+3*s)%11==2:
			var height=7.+(j*7+s*11)%25
			p.prop(s*(26.+j%6),-4.,0,Vector3(20.+j%6,height,18.+j%5),SAND[(j+s)%5],"mesa",Vector3(0,.48*j,0))
		if (j+s*5)%23==3:
			var width=51.+(j*9)%55
			var tall=21.+(j*11+stop)%59
			var centre=44.+width*.55+j%36
			var point=p.base*Vector3(s*centre,0,0)
			if not clear_of_road(point,width):continue
			var at=-p.base.origin.y-6.
			p.prop(s*centre,at,0,Vector3(width,tall-at,width*.82),SAND[(j+stop)%5],"spire" if j%2 else "mesa",Vector3(0,.31*j,0))
