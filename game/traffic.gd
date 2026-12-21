extends Node3D
# Visual companions have no collision bodies and never slow the driver down.
const Vehicle=preload("res://vehicle.gd")
const BODIES=preload("res://assets/comet/convoy.glb")
const HEADROOM=[2.25,2.02,1.53]
var cars=[]
var travel=0.
var streets=Curve3D.new()

# Unwrapped metres along the route, including negative starts behind the line.
# Only the road sampler wraps. A lap or a reverse cannot reorder the convoy.
class Runner:
	var distance:float
	var speed:float
	var lane:float
	var chasing:bool
	var yaw=0.

	func _init(start,velocity,offset):
		distance=start
		speed=velocity
		lane=offset
		chasing=start<0

var runners:Array[Runner]=[]
var last_distance=0.
# All distances are metres. The outer lanes run between x=2.65 and x=7.6.
const OUTER=4.65
const CLEARANCE=2.85
const ALONGSIDE=5.1
# Each column belongs to the same vehicle (camper, rover, coupe). Different
# start and end gaps keep the cars from all changing pace together.
const CRUISE=[10.,12.,11.]
const SPRINT=[28.,30.,29.]
const FALL_BEHIND=[23.,16.,24.]
const PULL_AHEAD=[10.,34.,23.]

func build(w):
	var palette=["00c9ed","ff6738","b870ff","fbd735"]
	# Leave the player's colour to the player.
	var paint=w.car.active_paint().albedo_color
	for tint in palette.duplicate():
		if absf(wrapf(paint.h-Color(tint).h,-.5,.5))<.068:
			palette.erase(tint)
			break
	for i in 3:
		var car=Vehicle.new()
		add_child(car)
		cars.append(car)
		car.enter_zone(w.zone)
		car.paint.albedo_color=Color(palette[i])
		car.rims.albedo_color=Color(["cce7ff","444161","ffc75d"][i])
		if i<2:
			# The wheelbase is shared, so the same hubs can spin under either body.
			var shell=BODIES.instantiate()
			car.add_child(shell)
			shell.get_node("Camper").visible=i==0
			shell.get_node("Rover").visible=i==1
			car.trim(shell)
			car.swap(shell,"Glass",car.glazing)
			car.swap(shell,"Paint",car.paint)
			car.swap(shell,"Ruby",car.rear)
			car.body.hide()
		else:
			car.parts.Spoiler.scale.x=1.18
	if w.coast:
		runners.assign([Runner.new(9.,4.,-OUTER),Runner.new(36.,7.,0.),Runner.new(-32.,9.,OUTER)])
	elif w.zone=="city":
		# A rounded loop through the underpass and three adjoining streets.
		for i in 4:
			var a=-i*PI/2.
			var centre=Vector3(-14,.046,-14)+Vector3(10,0,-10).rotated(Vector3.UP,-a)
			for j in 13:
				streets.add_point(centre+Vector3.RIGHT.rotated(Vector3.UP,-a+j*PI/24.)*7.)
		streets.add_point(streets.get_point_position(0))
	move(w,0.)

# Reserve space half a second before the bumpers meet. Release it promptly
# once they separate, even when the driver is braking or reversing.
func alongside(runner,gap,driver_speed):
	var closing=(driver_speed-runner.speed)*signf(gap)
	return absf(gap)<ALONGSIDE+clampf(closing*.5,0.,5.)

# As with the guardrails, use steering assistance for a last-second cut-in.
# Only constrain movement *toward* a car already alongside. The other car
# yields the lane as soon as the two bumpers clear.
func steer(trip,wanted,speed):
	for runner in runners:
		if not alongside(runner,runner.distance-trip.distance,speed):continue
		if runner.lane>trip.lane:
			wanted=minf(wanted,maxf(trip.lane,runner.lane-CLEARANCE))
		else:
			wanted=maxf(wanted,minf(trip.lane,runner.lane+CLEARANCE))
	return wanted

func tour_pose(trip,i,dt,driver_speed):
	var runner=runners[i]
	# A zero-time relocation is used by the scenic previews. Ordinary recentering
	# only affects the driver, so its distance delta is zero.
	if dt==0.:runner.distance+=trip.distance-last_distance
	var gap=runner.distance-trip.distance
	if gap< -FALL_BEHIND[i]:runner.chasing=true
	elif gap>PULL_AHEAD[i]:runner.chasing=false
	var target=SPRINT[i] if runner.chasing else CRUISE[i]
	# Let a driver trying to merge clear a slow car even at assisted speed.
	if not runner.chasing and absf(gap)<ALONGSIDE and absf(runner.lane-trip.lane)<3.:
		target=7.
	# Ease off up the road when the driver stops. Never tow a car backwards.
	target=clampf((62.-gap)*.65,0.,target)
	if i==0:
		# Camper and rover share the left passing lane. Leave room to merge.
		var rover=runners[1]
		target=minf(target,maxf(0.,rover.speed+rover.distance-runner.distance-18.))
	runner.speed=move_toward(runner.speed,target,dt*(7. if target>runner.speed else 9.))
	runner.distance+=runner.speed*dt

	# Move out before drawing level, return after clearing the chase camera.
	var side=1. if i==2 else -1.
	var home=0. if i==1 else side*OUTER
	var outside=(trip.lane+trip.lateral*.42)*side<OUTER*.5
	if alongside(runner,gap,driver_speed) and absf(runner.lane-trip.lane)>2.:
		# Don't switch sides halfway through a pass.
		outside=runner.lane*side>trip.lane*side
	var passing=side*clampf(trip.lane*side+3.3,OUTER,trip.LIMIT)
	if not outside:passing=-side*clampf(3.3-trip.lane*side,0.,1.2)
	var blend=1.-smoothstep(10.,26.,absf(gap))
	var wanted=lerpf(home,passing,blend)
	var before=runner.lane
	runner.lane=move_toward(before,wanted,dt*8.5)
	if dt>0.:
		var turn=atan2(before-runner.lane,maxf(10.,runner.speed)*dt)
		runner.yaw=move_toward(runner.yaw,clampf(turn,-.22,.22),dt*1.2)
	var frame=trip.frame(runner.distance).translated_local(Vector3.RIGHT*runner.lane)
	return frame.rotated_local(Vector3.UP,runner.yaw)

func move(w,dt):
	travel+=dt
	for i in cars.size():
		var car=cars[i]
		var speed=0.
		var pose=Transform3D.IDENTITY
		if w.coast:
			pose=tour_pose(w.coast,i,dt,w.speed)
			speed=runners[i].speed
		elif w.zone=="track":
			var r=[32.,24.,32.][i]
			speed=[14.,15.,14.][i]
			var a=travel*speed/r+[.39,-1.05,3.53][i]
			pose=Transform3D(Basis(Vector3.UP,a),Vector3(r*cos(a)-28,.025,-r*sin(a)))
		else:
			speed=9.8
			var length=streets.get_baked_length()
			var m=travel*speed+[-22.,length*.38,-32.][i]
			var front=streets.sample_baked(fposmod(m+1.,length))
			var back=streets.sample_baked(fposmod(m-1.,length))
			pose=Transform3D(Basis.looking_at((front-back).normalized()),streets.sample_baked(fposmod(m,length)))
		car.transform=pose.scaled_local(Vector3.ONE*.87)
		# Only mask a direct overlap (such as a reset into the same lane).
		if w.coast:
			var runner=runners[i]
			car.visible=absf(runner.lane-w.coast.lane)>2.3 or absf(runner.distance-w.coast.distance)>4.4
		else:
			var local=pose.affine_inverse()*w.driver.position
			var separated=absf(local.x)>2.3 or absf(local.z)>4.4 or absf(local.y)>2.5
			car.visible=separated or absf(w.driver.to_local(car.position).x)>2.65
		car.animate(dt,speed/.87)
	if w.coast:last_distance=w.coast.distance
