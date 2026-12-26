extends SceneTree
var g
func _initialize():
	var temp=OS.get_environment("KEYGARAGE_TEMP")
	if temp.is_empty() or not OS.get_user_data_dir().begins_with(temp+"/"):
		quit(2)
		return
	run.call_deferred()
func key(k,down):
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=down
	g._input(e)
func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.settings.no_class=true
	var w=g.world
	var d=w.driver
	var sim=g.garage.drive
	print("Isolated: ",OS.get_user_data_dir())
	for bike in [false,true]:
		g.p.bike={"selected":bike,"paint":5,"rim":2}
		for zone in ["city","stunt"]:
			g.p.level=4
			g.garage.select(zone)
			var peak=0.
			var stalled=0
			var crossed=0
			var jumps=0
			var worst=0.
			for side in [-1,1]:
				for dir in [-.16,0.,.16]:
					sim.start(w,g.keys,4)
					d.position=Vector3(side*(22 if zone=="city" else 37),0,28. if zone=="city" else -20.)
					d.rotation.y=side*PI/2+dir
					key(KEY_UP,true)
					var slow=0
					var maxslow=0
					for i in 155:
						var before=d.position
						await physics_frame
						peak=maxf(peak,d.position.y-before.y)
						worst=maxf(worst,d.position.distance_to(before))
						if d.position.distance_to(before)>.9:jumps+=1
						if i>30 and d.position.distance_to(before)<.012:slow+=1
						else:slow=0
						maxslow=maxi(maxslow,slow)
						if zone=="stunt" and abs(d.position.x)<28.55 and d.position.z>=-23. and d.position.z< -16.:crossed+=1
						if zone=="city" and abs(d.position.x)<6.3 and abs(d.position.z-28)<14:crossed+=1
					if maxslow>30:stalled+=1
					key(KEY_UP,false)
			print("side test ",zone," bike=",bike," peak=",peak," worst=",worst," jumps=",jumps," stalled=",stalled," crossed=",crossed)
			for speed in [2,3,4]:
				sim.start(w,g.keys,speed)
				if zone=="city":
					sim.level=4
					d.rotation.y=PI
				key(KEY_UP,true)
				var step=0.
				var height=0.
				for i in 620:
					var before=d.position
					await physics_frame
					height=maxf(height,d.position.y)
					step=maxf(step,d.position.distance_to(before))
					if zone=="city" and d.position.z>43:break
					if zone=="stunt" and d.position.z< -45:break
				print("straight ",zone," bike=",bike," speed=",speed," crest=",height," step=",step," pos=",d.position)
				key(KEY_UP,false)
	quit()
