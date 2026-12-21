extends Node3D

const RADIUS=.57
const RIMS=["deebfd","ffb12a","242730","1cf6db"]
var model=preload("res://assets/comet/moto.glb").instantiate()
const Finish=preload("res://finish.gd")
var paint=Finish.new()
var rims=Finish.new(Finish.Surface.ALLOY)
var front
var rear
var screen
var rider
var screen_height=1.
var parts={}
var rest={}
var outlets=[]

func _init():
	add_child(model)
	for part in model.find_children("*","MeshInstance3D",true,false):
		parts[str(part.name)]=part
		rest[str(part.name)]=part.transform
	outlets=[parts.PipeL.get_node("OutletL"),parts.PipeR.get_node("OutletR")]
	front=parts.FrontTyre
	rear=parts.RearTyre
	screen=parts.Windshield
	rider=parts.Pilot
	for n in ["SparkHead","BladeL","BladeR"]:parts[n].hide()

func style(spec):
	rims.albedo_color=Color(RIMS[int(spec.get("rim",0))])
	screen_height=[.58,1.,1.46][int(spec.get("screen",1))]
	rest.Windshield=Transform3D(Basis.from_scale(Vector3(1,screen_height,1)),rest.Windshield.origin)
	screen.transform=rest.Windshield
	parts.WingL.visible=spec.get("wings",false)
	parts.WingR.visible=parts.WingL.visible

func animate(dt,speed,turn,spin,lift):
	# Bank the sprung body around the tyre contact line. The ground shadow stays flat.
	var lean=clampf(turn*absf(speed)*.036,-.51,.51)
	rotation.z=lerpf(rotation.z,lean,1.-exp(-dt*6.5))
	var roll=(speed/RADIUS+spin)*dt
	rear.rotate_x(-roll)
	front.basis=Basis(Vector3.UP,turn*lerpf(.23,.055,smoothstep(0.,16.,absf(speed))))*rear.basis
	screen.scale.y=move_toward(screen.scale.y,screen_height+(.45 if lift else 0.),dt*1.7)

# All targets are relative to a joint on the shared skeleton. Recompute from the
# parked pose so reversing, seeking and restoring a lesson yield the same parts.
func park():
	for name in rest:parts[name].transform=rest[name]
	for n in ["SparkHead","BladeL","BladeR"]:parts[n].hide()

func fold(name,mount,weight,lift):
	var home=rest[name].translated(Vector3.UP*lift)
	parts[name].transform=home.interpolate_with(mount,weight)

func unfold(joints,h,tuck,arms,rise):
	var chest=Vector3(0,h+1.1,-.543)
	var shell=Transform3D(Basis(Vector3.RIGHT,-.278*rise),chest).scaled_local(Vector3(1.447,1.21,.747))
	fold("Mask",shell,arms,h)
	fold("Windshield",shell.translated_local(Vector3(0,.08,-.11)).scaled_local(Vector3(1.,.462*screen_height,1.)),arms,h)
	fold("Chassis",Transform3D(Basis(Vector3.RIGHT,-.48),Vector3(0,h+.539,.228)).scaled_local(Vector3(.813,.636,.548)),rise,h)
	fold("Tail",Transform3D(Basis(Vector3.RIGHT,1.27).scaled(.71*Vector3.ONE),Vector3(0,h+1.143,.52)),tuck,h)
	fold("Bars",Transform3D(Basis(Vector3.RIGHT,-.52),Vector3(0,h+.996,.681)),tuck,h)
	parts.SparkHead.visible=true
	parts.SparkHead.transform=joints.Head.transform
	for i in 2:
		var side=2*i-1
		var suffix="L" if i==0 else "R"
		var blade=parts["Blade"+suffix]
		blade.visible=true
		blade.transform=joints["Shin"+suffix].transform.scaled_local(Vector3(.73,.88,.73))
		var tyre=front if i==0 else rear
		var swing="Fork" if i==0 else "Swing"
		var pivot=joints["Arm"+suffix].position
		var mount=pivot+Vector3(side*.147,.026,-.139)
		# The front wheel swings left, the rear wheel travels around the right
		# side. The original fork and swingarm pivot with their own wheel.
		var sweep=smoothstep(.04,.96,arms)
		var arc=sin(PI*sweep)
		var pos=rest[swing].origin.lerp(mount,sweep)
		pos+=Vector3(side*arc*(.54 if i==0 else 1.04),h*(1.-sweep)+arc*.22,-.24*arc)
		var hub=Basis(Vector3.UP,side*1.056*sweep)
		tyre.transform=Transform3D((hub*Basis(Vector3.RIGHT,-PI*sweep)).scaled_local(Vector3.ONE*(1.-.244*sweep)),pos)
		parts[swing].transform=Transform3D(Basis(Vector3.UP,-side*.37*sweep)*Basis(Vector3.RIGHT,(.41 if i==0 else 1.94)*sweep),pos)
		var elbow=joints["Elbow"+suffix].transform
		var guard=elbow.translated_local(Vector3(side*.043,-.414,-.222))
		guard.basis=elbow.basis*(Basis(Vector3.UP,side*1.15)*Basis(Vector3.RIGHT,1.29)).scaled_local(Vector3(.479,.384,.47))
		fold("Cowl"+suffix,guard,arms,h)
		var pack=Vector3(side*.606,h+1.216,.425)
		var fins=Basis(Vector3.BACK,-side*.67)*Basis(Vector3.RIGHT,-1.26)
		fold("Wing"+suffix,Transform3D(fins,pack),arms,h)
		var pipe=Transform3D(Basis(Vector3.BACK,-side*.266)*Basis(Vector3.RIGHT,-.912),pack+Vector3(side*.088,.282,-.085))
		fold("Pipe"+suffix,pipe,tuck,h)
