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
		g.p.level=4
		g.garage.select("city")
		for side in [-1,1]:
			for dir in [-.10,0.,.10]:
				sim.start(w,g.keys,4)
				d.position=Vector3(side*22,0,28.)
				d.rotation.y=side*PI/2+dir
				w.camera_step()
				key(KEY_UP,true)
				var obstructed=0
				var entered=0
				for i in 183:
					await physics_frame
					if absf(d.position.x)<6.3:entered+=1
					var ray=false
					for sample in 60:
						var point=w.cam.position.lerp(d.position+Vector3.UP*.8,sample/60.)
						if absf(point.x)<6.35 and absf(point.z-28.)<4.5 and point.y>w.road.bridge(point.z)-.18:
							ray=true
					if ray:obstructed+=1
				print("bike=",bike," side=",side," angle=",dir," under=",entered," blocked=",obstructed," end=",d.position)
				key(KEY_UP,false)
	quit()
