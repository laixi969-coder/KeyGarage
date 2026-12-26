extends SceneTree
# Drive the same streets as a child, starting on the east approach at road level.
# Run on Metal with a temporary HOME and KEYGARAGE_TEMP, fixed 60 fps.
var g
var folder
var failed=false
func _initialize():
	folder=OS.get_environment("KEYGARAGE_TEMP")
	if folder.is_empty() or not OS.get_user_data_dir().begins_with(folder+"/") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	run.call_deferred()

func shot(label):
	g.set_physics_process(false)
	for i in 4:await RenderingServer.frame_post_draw
	var image=g.get_viewport().get_texture().get_image()
	if image==null or image.save_png(folder+"/"+label+".png")!=OK:failed=true
	print("SHOT ",label," position=",g.world.driver.position," camera=",g.world.cam.position)
	g.set_physics_process(true)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.settings.no_class=true
	g.p.level=4
	var w=g.world
	var d=w.driver
	for bike in [false,true]:
		var title="bike" if bike else "car"
		g.p.bike={"selected":bike,"paint":5,"rim":2}
		g.garage.select("city")
		d.position=Vector3(27,0,28)
		d.rotation.y=PI/2
		w.camera_step()
		var points=[21.,8.,1.,-4.,-10.]
		var entry=false
		var step=0.
		g.keys.held[KEY_UP]=true
		for i in 206:
			var before=d.position
			await physics_frame
			step=maxf(step,d.position.distance_to(before))
			if absf(d.position.x)<1. and d.position.y<.2:entry=true
			if points and d.position.x<=points[0]:
				var index=5-points.size()
				points.pop_front()
				await shot(title+"_"+str(index))
		g.keys.clear()
		var ok=entry and d.position.x< -10 and step<.5 and points.is_empty() and w.car.biking==bike
		if not ok:failed=true
		print("PASS " if ok else "FAIL ",title," underpass max_step=",step)
		g.open_garage()
		await process_frame
	quit(int(failed))
