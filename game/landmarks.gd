extends RefCounted
# Repeated static details share one draw batch per finish. Dynamic objects stay separate.
const WHITE="fff5db"
const DARK="213252"
const GOLD="ffb627"
const MINT="36e0df"
const RED="ed5138"
var batches={}

func tile(at,dims,color,rot=Vector3.ZERO):
	if not batches.has(color):batches[color]=[]
	batches[color].append(Transform3D(Basis.from_euler(rot).scaled_local(dims),at))

func build(w):
	var root=w.scenery
	match w.zone:
		"city":boulevard(w)
		"blocks":factory(w)
		"stunt":skypark(w)
		"track":speedway(w)
		"garage":
			for s in [-1,1]:
				for i in 7:
					tile(Vector3(s*(5.4+.18*i),-.192,1.23-.6*i),Vector3(.56,.033,.29),GOLD if i%2 else DARK)
			for i in 5:
				var p=Vector3(-20+4*i,-.071,18+4*i)
				w.make(root,p,Vector3(3.9,.673,1.43),WHITE,"ball")
				tile(p+Vector3.UP*1.58,Vector3(.081,3.25,.104),DARK)
				for j in 7:tile(p+Vector3(.66-.083*j,.54+.366*j,0),Vector3(1.19-.164*j,.376,.089),RED if i%2 else WHITE)
		"base":
			for i in 32:
				var a=TAU*i/32.
				tile(Vector3(sin(a)*6.55,.04,cos(a)*6.55),Vector3(1.177,.175,.166),MINT if i%4 else GOLD,Vector3(0,a,0))
	for finish in batches:
		var pack=MultiMeshInstance3D.new()
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=BoxMesh.new()
		m.instance_count=batches[finish].size()
		for i in m.instance_count:m.set_instance_transform(i,batches[finish][i])
		pack.multimesh=m
		pack.material_override=w.mat(finish)
		root.add_child(pack)
	batches.clear()

func balloon(w,p,hue):
	w.make(w.scenery,p,Vector3(5,5.8,5),hue,"ball")
	w.make(w.scenery,p,Vector3(5.07,2.8,5.07),WHITE,"ball")
	w.make(w.scenery,p-Vector3.UP*3.93,Vector3(1.55,1.173,1.15),"c07e42","disc")
	for s in [-1,1]:
		tile(p+Vector3(s*.574,-3,0),Vector3(.072,1.64,.06),DARK,Vector3(0,0,-s*.22))

func speedway(w):
	# Cantilevered start gantry, inset lights, advertising chevrons and flags.
	for x in [-10.5,4.9]:
		for y in [.66,3.97,5.56]:tile(Vector3(x,y,-13),Vector3(1.22,.48,1.41),WHITE)
		tile(Vector3(x,2.2,-12.511),Vector3(.315,2.54,.127),DARK)
		for i in 4:tile(Vector3(x,1.32+i*.556,-12.414),Vector3(.187,.329,.079),MINT)
	for x in [-8.95,3.35]:
		for i in 5:
			for j in 3:tile(Vector3(x+.377*(i-2),5+.371*(j-1),-12.527),Vector3(.378,.373,.068),WHITE if (i+j)%2 else DARK)
	for y in [4.204,5.795]:tile(Vector3(-2.8,y,-13),Vector3(16.53,.188,1.23),RED)
	for i in 92:
		var a=TAU*i/92.
		var r=37.7
		for y in [.43,1.04]:
			tile(Vector3(cos(a)*r-28,y,-sin(a)*r),Vector3(.322,.533,2.604),DARK if y<.5 else (MINT if i%6<3 else WHITE),Vector3(0,a,0))
		if i%4==0:
			tile(Vector3(cos(a)*18.5,.28,-sin(a)*18.5),Vector3(.52,.56,4.83),RED if i%8==0 else WHITE,Vector3(0,a,0))
	for i in range(-2,3):
		balloon(w,Vector3(-21+i*19,12+abs(i)*4,-42-9*sin(i)),[RED,MINT,GOLD][(i+2)%3])

func boulevard(w):
	for x in [-42,-14,14,42]:
		for z in [-42,-14,14,42]:
			var h=6+int(abs(x*3+z*7+3*x*z))%13
			var trim=[RED,GOLD,"5cccca","f088a4"][int((x+42)/28)]
			tile(Vector3(x,.102,z),Vector3(13,.204,13),"bfbdc3")
			for a in [0,PI*.5,PI,PI*1.5]:
				var basis=Basis(Vector3.UP,a)
				var c=Vector3(x,0,z)
				for j in range(3,h,3):
					for k in range(-3,4):
						tile(c+basis*Vector3(k*1.53,j,5.64),Vector3(.078,1.56,.099),WHITE,Vector3(0,a,0))
						if (j+k+x+z)%5==0:tile(c+basis*Vector3(k*1.53+.747,j,5.63),Vector3(1.377,1.45,.06),"ffbf80",Vector3(0,a,0))
				for k in range(-4,5):
					tile(c+basis*Vector3(k*.86,2.43,6),Vector3(.861,.262,1.097),WHITE if k%2 else trim,Vector3(.21,a,0))
				for k in [-1,1]:
					tile(c+basis*Vector3(k*1.42,1.19,5.56),Vector3(2.68,1.99,.21),DARK,Vector3(0,a,0))
					tile(c+basis*Vector3(k*1.42,1.17,5.68),Vector3(2.46,1.79,.076),"46abbe",Vector3(0,a,0))
			for k in [-1,1]:
				var loc=Vector3(x+6.33*k,0,z-6.33)
				w.make(w.scenery,loc+Vector3.UP*1.38,Vector3(.32,2.62,.32),"875342","disc")
				w.make(w.scenery,loc+Vector3.UP*3.46,Vector3(2.36,3.78,2.36),"3ba175","ball")
	for j in 5:
		tile(Vector3(0,4.891,-9-2.56*j),Vector3(10.81,.112,.21),"77eefa")
	for s in [-1,1]:
		for j in 6:tile(Vector3(5.526*s,.35,-8.83-1.97*j),Vector3(.2,.662,1.98),GOLD if j%2 else DARK)

func factory(w):
	for s in [-1,1]:
		for z in [-8,-34,-61]:
			var x=15*s
			# Arched pneumatic conduits, striped exhaust stacks and gantry rails.
			w.make(w.scenery,Vector3(x,2,z),Vector3(3.6,4,3.6),"387ab0","disc")
			for i in 5:w.make(w.scenery,Vector3(x,4+i*.673,z),Vector3(2.6,.681,2.6),RED if i%2 else WHITE,"disc")
			for i in 13:
				var a=i*PI/12.
				w.make(w.scenery,Vector3(x+sin(a)*1.33*s,8+2.8*sin(a),z+2.76*cos(a)),Vector3(1.23,1.23,1.23),GOLD,"ball")
			tile(Vector3(x,4,z+2.78),Vector3(1.23,8,1.23),GOLD)
		for i in 18:
			tile(Vector3(s*7.6,.026,-2-2.87*i),Vector3(.438,.021,1.32),WHITE if i%2 else GOLD,Vector3(0,s*.527,0))
		for j in 3:
			tile(Vector3(s*7,1+j*1.18,-13.682),Vector3(.419,.694,.117),MINT)
	for i in range(-10,11):
		tile(Vector3(i*.618,.026,-7),Vector3(.321,.027,.357),WHITE)

func skypark(w):
	for side in [-1,1]:
		for i in range(20):
			tile(Vector3(side*5.22,.036,-3*i),Vector3(.383,.03,2.72),MINT if i%2 else WHITE)
		for j in range(6):
			var x=side*(9.6+j%2)
			var z=-8-8*j
			tile(Vector3(x,2.77,z),Vector3(.22,5.547,.23),DARK)
			tile(Vector3(x,4.1,z),Vector3(.33,3.61,.41),GOLD)
			tile(Vector3(x+side*.862,4.879,z),Vector3(1.633,1.85,.165),RED if j%2 else MINT)
		balloon(w,Vector3(side*17,14,-55),RED if side<0 else GOLD)
