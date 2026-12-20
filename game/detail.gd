extends RefCounted

# Shared trackside scenery. All decoration stays outside the driving collision layer.
var w
var root
const NAVY="152943"
const WHITE="f4f6e9"
const RED="ff5a32"
const SUN="ffbf42"
const SEA="04b3cf"

func dress(world):
	w=world
	root=w.scenery
	if w.zone=="base":return
	if w.zone=="garage":
		harbor()
		return
	for i in 11:
		var a=TAU*i/11
		var h=3.+(i%4)
		var pos=Vector3(73*sin(a),-.4,73*cos(a))
		w.make(root,pos,Vector3(42,h*2,27),"239670" if i%2 else "307c68","ball")
		w.make(root,pos+Vector3(3,h*.54,2),Vector3(32,h*1.36,23),"51af6a","ball")
	match w.zone:
		"track":
			for i in [0,1,2,4,5,6,7,9]:
				var a=TAU*i/10
				var node=Node3D.new()
				node.position=Vector3(-28+cos(a)*47,0,-sin(a)*47)
				node.rotation.y=a-PI/2
				root.add_child(node)
				stand(node)
		"city":
			for x in [-28,0,28]:
				for z in [-28,0,28]:
					if x==0 and z==0:continue
					for i in range(-3,4):
						w.make(root,Vector3(x+i*1.81,.057,z+6.83),Vector3(.91,.021,2.51),WHITE)
					w.make(root,Vector3(x+7.86,1.931,z+7.83),Vector3(.211,3.862,.211),NAVY)
					w.make(root,Vector3(x+7.86,3.55,z+7.83),Vector3(.71,1.54,.622),NAVY)
					for k in 3:
						w.make(root,Vector3(x+7.86,3.1+k*.45,z+8.15),Vector3(.361,.361,.09),["18df83","665028","7b3f31"][k],"ball")
			for i in range(4):
				var x=-5.1+i*3.4
				w.make(root,Vector3(x,5.45,-7.362),Vector3(1.9,.661,.145),NAVY).rotation.z=.54
			sign_text(root,Vector3(0,3.81,-42),"P",.034)
		"stunt","blocks":
			for side in [-1,1]:
				for z in [-39,-13,13,39]:
					var node=Node3D.new()
					node.position=Vector3((54 if w.zone=="stunt" else 32)*side,0,z)
					node.rotation.y=-PI/2*side
					root.add_child(node)
					stand(node)
			if w.zone=="stunt":
				for x in [-23,0,23]:
					for i in 3:
						for side in [-1,1]:
							w.make(root,Vector3(x+side*1.07,.048,3-i*1.713),Vector3(2.52,.015,.446),SUN).rotation.y=-side*.45

func harbor():
	# Layered offshore buildings and sailboats behind the open hangar.
	for i in 23:
		var a=-1.37+i*.067
		var h=2+abs((i*33)%19)*.5
		var node=Node3D.new()
		node.position=Vector3(sin(a)*64,0,cos(a)*64)
		node.rotation.y=a
		root.add_child(node)
		w.make(node,Vector3(0,h*.5-.62,0),Vector3(4.5,h,4.5),["629bbb","517fa6","6798ad"][i%3])
		w.make(node,Vector3(0,h-.62,0),Vector3(3.1,1.1,3.3),"8dcedd")
		for j in range(1,int(h)-1,2):
			w.make(node,Vector3(0,j+.1,-2.27),Vector3(3.739,.35,.076),"aedce4")
	for i in 10:
		var pos=Vector3(-38+i*4,-.762,21.3+sin(i)*4)
		w.make(root,pos,Vector3(3.08,.051,.34),"7edbea","ball")
	for i in [-1,1]:
		var crane=Node3D.new()
		crane.position=Vector3(-19+10*i,0,26)
		root.add_child(crane)
		for x in [-1,1]:
			w.make(crane,Vector3(x,3.5,0),Vector3(.34,8,.34),SUN)
		for j in 5:w.make(crane,Vector3(0,.7+1.439*j,0),Vector3(2.54,.211,.29),SUN).rotation.z=.585*pow(-1,j)
		w.make(crane,Vector3(-2,7.428,0),Vector3(11,.52,.58),SUN)
		w.make(crane,Vector3(2,7.019,0),Vector3(2.39,1.49,1.34),NAVY)
		w.make(crane,Vector3(-5,5.939,0),Vector3(.081,3.5,.07),NAVY)
		w.make(crane,Vector3(-5,3.766,0),Vector3(2.91,1.40,1.29),RED)

func sign_text(parent,at,label,density):
	var t=Label3D.new()
	t.text=label
	t.position=at
	t.font_size=90
	t.pixel_size=density
	t.outline_size=21
	t.outline_modulate=Color(NAVY)
	parent.add_child(t)

func stand(node):
	w.make(node,Vector3(0,1.17,0),Vector3(22,2.34,6),NAVY)
	w.make(node,Vector3(0,1.82,3),Vector3(22,.49,.195),WHITE)
	for i in 5:
		w.make(node,Vector3(0,2.51+.593*i,2.61-i*1.071),Vector3(21.924,.72,1.029),[RED,SUN,WHITE,SEA,WHITE][i])
		w.make(node,Vector3(0,2.15+.593*i,2.65-i*1.071),Vector3(22,.122,1.062),NAVY)
	for x in [-10,-4,4,10]:
		w.make(node,Vector3(x,3.62,-2.53),Vector3(.39,7.85,.44),NAVY)
		w.make(node,Vector3(x,6.42,.38),Vector3(.37,.31,6.42),NAVY).rotation.x=-.221
	for x in [-7,0,7]:
		w.make(node,Vector3(x,7.1,0),Vector3(6.92,.39,7.29),WHITE).rotation.x=-.119
		w.make(node,Vector3(x,7.402,3.63),Vector3(6.89,.467,.154),SEA)
	for i in range(-4,5):
		w.make(node,Vector3(i*2,1.131,3.047),Vector3(1.26,.627,.113),RED if i%2 else SUN).rotation.z=.38
