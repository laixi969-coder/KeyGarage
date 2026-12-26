extends SceneTree
# Stationary camera samples at known distances along the real road.
const SHOTS=[
	[4,0,.115,"sunset"],[4,1,.315,"bridge"],[4,2,.47,"stone"],[4,3,.47,"valley"],
	[4,4,.47,"tunnel"],[4,5,.39,"crossing"],[4,6,.315,"viaduct"],[4,7,.79,"bend"],
	[1,0,.17,"coast"],[2,0,.17,"snow"],[3,0,.17,"night"]]
func _initialize():run.call_deferred()
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.open_garage()
	g.p.settings.lock=2
	g.p.settings.no_class=true
	g.set_physics_process(false)
	for bike in [false,true]:
		g.garage.select_vehicle(bike)
		for sample in SHOTS:
			var w=g.world
			if not w.coast or w.coast.route_id!=sample[0]:
				g.garage.select("track",sample[0])
			var trip=w.coast
			trip.distance=trip.length*(sample[1]+sample[2])/8.
			trip.recenter(w)
			w.speed=22.
			trip.advance(w,g.garage.drive,0.,0.)
			g.draw_ui()
			for n in 4:await RenderingServer.frame_post_draw
			var name=("bike-" if bike else "car-")+sample[3]+".jpg"
			var image=root.get_texture().get_image()
			if image.get_size()!=Vector2i(1280,800) or image.save_jpg("user://"+name,.95)!=OK:
				print("FAIL ",name)
				quit(1)
				return
			print("VIEW ",name," m=",trip.distance," stop=",trip.stop_name())
		g.open_garage()
	print("PASS scenic complete")
	quit()
