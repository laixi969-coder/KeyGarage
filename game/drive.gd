extends RefCounted
var w
var road
var keys
var level=1
var pulse=0.
var nitro=0.
var steer=0.
var vertical=0.
var drift=0.
var safe=Transform3D.IDENTITY
var stalled=0.
var in_air=false
var lap=0
var gate=0
var loop_angle=-1.
var loop_entry=0.
var loop_clear=true
var bank=0.
var pitch=0.
var compression=0.
var approach=0.
var reverse_hold=0.
var collision_wait=0.
var parked=false
signal event(name)

func start(world,input,gear):
	w=world
	road=w.road
	keys=input
	level=gear
	safe=Transform3D.IDENTITY
	lap=0
	gate=0
	reset()

func press(k):
	if level==1:pulse=1.44
	if k==KEY_SPACE and w.zone=="stunt" and not in_air and level>=3 and not (level==5 and (keys.down(KEY_A) or keys.down(KEY_D) or keys.down(KEY_LEFT) or keys.down(KEY_RIGHT))):
		vertical=8.
		in_air=true

func reset():
	if w.coast:w.coast.recenter(w)
	else:w.driver.transform=safe
	w.driver.velocity=Vector3.ZERO
	w.speed=0.
	w.car.position.y=0.
	w.car.rotation=Vector3.ZERO
	w.car.shadow.show()
	if road:road.loop_view=0.
	vertical=0.
	pulse=0.
	nitro=0.
	steer=0.
	in_air=false
	drift=0.
	stalled=0.
	loop_angle=-1.
	loop_clear=true
	bank=0.
	pitch=0.
	compression=0.
	reverse_hold=0.
	collision_wait=0.
	parked=false
	approach=0.
	w.camera_step()

func steering(d,theta):
	var p=d.position
	if level>=3:
		return float(keys.down(KEY_LEFT) or (level>=4 and keys.down(KEY_A)))-float(keys.down(KEY_RIGHT) or (level>=4 and keys.down(KEY_D)))
	var desired=atan(p.x*.26)
	if w.zone=="track":
		desired=theta+atan((Vector2(p.x+28,p.z).length()-28)*.22)+.13
	return clampf(wrapf(desired-d.rotation.y,-PI,PI)*2.9,-1,1)

func schedule_speed(dt,gas,brake,jet):
	var wanted=0.
	match int(level):
		1:wanted=12 if pulse>0 else 0
		2:wanted=21 if keys.down(KEY_SPACE) else 7
		3:wanted=10
		_:
			# Pressing reverse at speed first brakes, then changes direction at rest.
			if brake:
				if w.speed<=.1:reverse_hold+=dt
				if reverse_hold>.18:wanted=-9.
			else:
				reverse_hold=0.
				if gas:wanted=21.
	if w.coast and level<=3:
		wanted=22. if keys.down(KEY_SPACE) or pulse>0 else 13.
	if parked and level<=2:
		if (level==1 and pulse>0) or (level==2 and keys.down(KEY_SPACE)):parked=false
		else:wanted=0.
	if jet and not brake:wanted=27.
	var decel=brake and w.speed>0 or gas and w.speed<0
	var accel=21. if decel else (18. if jet else (7.6 if wanted==0 else 12.-abs(w.speed)*.187))
	if w.car.biking and not decel and wanted>0:accel*=1.17
	var before=w.speed
	w.speed=move_toward(before,wanted,dt*accel)
	w.car.rear.emission_energy_multiplier=2.8 if decel else .65
	pitch=lerpf(pitch,(w.speed-before)/dt*.003,1.-exp(-dt*6))
	return wanted

func course(d,theta):
	var p=d.position
	if w.zone=="track":
		var radial=abs(Vector2(p.x+28,p.z).length()-28)
		if radial<6.6:
			if cos(4*theta-4.55)>.955:nitro=.62
			var next=fposmod((gate+1)*PI*.5,TAU)
			if abs(wrapf(theta-next,-PI,PI))<.144:
				gate+=1
				if gate==4:
					gate=0
					lap+=1
					event.emit("lap")
	elif w.zone=="city":
		if abs(p.x)<2.9 and abs(p.z+42)<4.5:
			if level<=2 and not parked and p.z< -40.35 and not keys.down(KEY_SPACE):
				parked=true
				pulse=0.
				w.speed=0.
			if abs(w.speed)<5:event.emit("park")
		else:parked=false

func ride_loop(dt):
	var d=w.driver
	if loop_angle<0:
		if d.position.z>road.LOOP_Z+4:loop_clear=true
		if not loop_clear or abs(d.position.x)>3.54 or abs(d.position.z-road.LOOP_Z)>maxf(.068,w.speed*dt*.55) or d.basis.z.z<.84 or w.speed<2 or d.position.y>7:return false
		loop_angle=clampf((road.LOOP_Z-d.position.z)/road.RADIUS,-.05,.05)
		loop_entry=d.position.x
		loop_clear=false
		in_air=true
		vertical=0.
		drift=0.
		steer=0.
		d.rotation=Vector3.ZERO
	# Guided magnetic loop: centripetal grip and easing with height. Camera stays upright.
	w.speed=21.-4.2*(1.-cos(loop_angle))
	loop_angle=minf(TAU,loop_angle+dt*w.speed/road.RADIUS)
	d.position=road.loop_point(loop_angle)+Vector3.RIGHT*loop_entry
	d.velocity=Vector3.ZERO
	w.car.rotation=Vector3(loop_angle,0,0)
	w.car.position.y=0.
	w.car.animate(dt,w.speed,0.)
	w.car.shadow.hide()
	road.loop_view=1.-smoothstep(4.68,TAU,loop_angle)
	road.animate(dt,false,false)
	w.camera_step(dt)
	if loop_angle>=TAU:
		in_air=false
		loop_angle=-1.
		w.car.rotation=Vector3.ZERO
		w.car.shadow.show()
		event.emit("loop")
	return true

func ground(dt,p):
	var floor_h=0.
	var slope=0.
	var d=w.driver
	if w.zone=="stunt":
		for ramp in road.ramps:
			var offset=p.z-ramp[1]
			if abs(p.x-ramp[0])<5.55 and offset>=-.25 and offset<=10.5:
				var u=(10.5-offset)/10.75
				floor_h=ramp[2]*u*u
				slope=atan(2*ramp[2]*u/10.75)*d.basis.z.z
				if offset<.35 and w.speed>3 and not in_air and d.basis.z.z>.3:
					vertical=7.+abs(w.speed)*.19
					if ramp[0]==0:
						var seconds=19./maxf(w.speed,18.)
						vertical=minf(vertical,9.*seconds-floor_h/seconds)
					in_air=true
					event.emit("jump")
		var ahead=road.LOOP_Z-p.z
		var alignment=abs(p.x)<3.54 and d.basis.z.z>.84 and w.speed>2
		road.loop_view=smoothstep(-12.,-.52,ahead) if alignment and loop_clear and ahead<.5 else 0.
	elif w.zone=="city" and abs(p.x)<6.3:
		floor_h=road.bridge(p.z)+.075
		slope=atan(road.bridge(p.z-.5)-road.bridge(p.z+.5))*d.basis.z.z
	if p.y>floor_h+.41:in_air=true
	if in_air:
		vertical-=dt*18.
		d.position.y+=vertical*dt
		if d.position.y<=floor_h:
			compression=clampf(-vertical*.007,0,.08)
			vertical=0.
			in_air=false
	if not in_air:d.position.y=floor_h
	compression=move_toward(compression,0,dt*.36)
	w.car.position.y=-compression
	w.car.shadow.visible=not in_air
	var tilt=clampf(vertical*.025,-.29,.29) if in_air else slope+pitch
	w.car.rotation.x=lerpf(w.car.rotation.x,tilt,1.-exp(-dt*12))
	return floor_h

# Coast-only assisted travel while the keyboard belongs to a message.
func cruise(dt):
	pulse=0.
	nitro=maxf(nitro-dt,0.)
	reverse_hold=0.
	w.speed=move_toward(w.speed,13.,dt*9.)
	pitch=move_toward(pitch,0.,dt)
	w.coast.advance(w,self,dt,0.,true)

func step(dt):
	var d=w.driver
	var pos=d.position
	if w.coast:
		pulse=maxf(0,pulse-dt)
		nitro=maxf(0,nitro-dt)
		var throttle=keys.down(KEY_UP) or keys.down(KEY_W)
		var stop=level>=4 and (keys.down(KEY_DOWN) or keys.down(KEY_S))
		var boost=nitro>0 or (level==5 and keys.down(KEY_SHIFT))
		schedule_speed(dt,throttle,stop,boost)
		var left=keys.down(KEY_LEFT) or (level>=4 and keys.down(KEY_A))
		var right=keys.down(KEY_RIGHT) or (level>=4 and keys.down(KEY_D))
		w.coast.advance(w,self,dt,float(left)-float(right))
		return
	if abs(pos.x)>69 or abs(pos.z)>69 or pos.y< -1 or d.basis.y.y<.55 or stalled>1.7:
		reset()
		return
	if w.zone=="stunt" and ride_loop(dt):return
	if level<3 and w.zone!="track" and abs(pos.z)>52:
		safe=Transform3D.IDENTITY
		reset()
		return
	var theta=atan2(-pos.z,pos.x+28)
	var axis=steering(d,theta)
	var gas=keys.down(KEY_UP) or keys.down(KEY_W)
	var brake=(keys.down(KEY_DOWN) or keys.down(KEY_S)) and level>=4
	var slip=level==5 and keys.down(KEY_SPACE) and w.speed>6 and abs(axis)>.2 and not in_air
	pulse=maxf(0,pulse-dt)
	nitro=maxf(0,nitro-dt)
	collision_wait=maxf(0,collision_wait-dt)
	course(d,theta)
	var jet=((nitro>0 and (level!=1 or pulse>0)) or (level==5 and keys.down(KEY_SHIFT))) and not brake
	var wanted=schedule_speed(dt,gas,brake,jet)
	var v=abs(w.speed)
	steer=move_toward(steer,axis,dt*(6.8 if axis==0 else 4.37))
	var agility=lerpf(1.88,1.18,smoothstep(7.,28.,v))
	var rate=2.04 if slip else agility
	if w.car.biking and level>=3:rate*=1.1
	d.rotate_y(steer*dt*rate*clampf(w.speed/6.5,-1,1)*(.33 if in_air else 1.))
	drift=move_toward(drift,steer*.69 if slip else 0.,dt*(1.97 if slip else 2.79))
	bank=lerpf(bank,-steer*minf(.083,v*.005),1.-exp(-dt*8))
	w.car.rotation.z=0. if w.car.biking else bank
	var floor_h=ground(dt,pos)
	d.velocity=-d.basis.z.rotated(Vector3.UP,-drift)*w.speed
	d.move_and_slide()
	if d.get_slide_collision_count() and v>1:
		var normal=d.get_slide_collision(0).get_normal()
		var hit=normal.dot(d.basis.z)*signf(w.speed)
		if hit>.1:
			w.speed*=lerpf(.9,-.29,hit)
			if collision_wait<=0:
				event.emit("bump")
				collision_wait=.45
	stalled=stalled+dt if wanted!=0 and pos.distance_to(d.position)<dt*.65 else 0.
	if not in_air and floor_h<.1 and maxf(abs(pos.x),abs(pos.z))<55 and not d.get_slide_collision_count() and v>4:
		approach+=dt
		if approach>.8:
			safe=d.transform
			approach=0.
	w.car.animate(dt,w.speed,steer-drift*1.84)
	w.props_step()
	if road:
		road.animate(dt,jet,slip)
		if road.star.visible and road.star.position.distance_to(d.position)<3.8:
			road.star.hide()
			event.emit("star")
	w.camera_step(dt)
