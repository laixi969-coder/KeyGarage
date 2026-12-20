extends Node3D

const RADIUS=.57
const RIMS=["deebfd","ffb12a","323851","1cf6db"]
var model=preload("res://assets/comet/moto.glb").instantiate()
var paint=StandardMaterial3D.new()
var rims=StandardMaterial3D.new()
var front
var rear
var screen
var rider
var screen_height=1.

func _init():
	add_child(model)
	front=model.find_child("FrontTyre",true,false)
	rear=model.find_child("RearTyre",true,false)
	screen=model.find_child("Windshield",true,false)
	rider=model.find_child("Pilot",true,false)
	paint.metallic=.38
	paint.roughness=.21
	paint.clearcoat_enabled=true
	rims.metallic=.53
	rims.roughness=.23

func style(spec,color):
	paint.albedo_color=color
	rims.albedo_color=Color(RIMS[int(spec.get("rim",0))])
	screen_height=[.58,1.,1.46][int(spec.get("screen",1))]
	screen.scale.y=screen_height
	model.find_child("Winglets",true,false).visible=spec.get("wings",false)

func animate(dt,speed,turn,spin,lift):
	# Bank the sprung body around the tyre contact line. The ground shadow stays flat.
	var lean=clampf(turn*absf(speed)*.036,-.51,.51)
	rotation.z=lerpf(rotation.z,lean,1.-exp(-dt*6.5))
	var roll=(speed/RADIUS+spin)*dt
	rear.rotate_x(-roll)
	front.basis=Basis(Vector3.UP,turn*lerpf(.23,.055,smoothstep(0.,16.,absf(speed))))*rear.basis
	screen.scale.y=move_toward(screen.scale.y,screen_height+(.45 if lift else 0.),dt*1.7)
