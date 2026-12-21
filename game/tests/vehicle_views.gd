extends SceneTree
# Run the same route and accessory selections against two exported packs.
# All shots are full gameplay frames, including the transform controls.
func _initialize():run.call_deferred()
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.paint=2
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	var w=g.world
	for bike in [false,true]:
		var suffix="moto" if bike else "car"
		g.p.bike={"selected":bike,"paint":5,"rim":2}
		g.p.wardrobe={"rim":2,"fin":0}
		g.open_garage()
		await g.capture(suffix)
		w.orbit=.32
		await g.capture(suffix+"_tail")
		g.show_mode("catalog")
		await g.capture(suffix+"_pair")
		g.open_garage()
		g.garage.select("base")
		w.orbit=2.9
		for step in range(1,6):
			g.garage.robot("step")
			await create_timer(1.21).timeout
			if not is_equal_approx(w.car.fraction,w.car.STOPS[step]):
				printerr("FAIL incomplete transform ",suffix," step ",step)
				quit(1)
				return
			await g.capture(suffix+("_robot" if step==5 else "_step"+str(step)))
		g.open_garage()
		g.garage.select("track",1)
		g.set_physics_process(false)
		w.coast.distance=w.coast.length*.058
		w.coast.recenter(w)
		w.coast.advance(w,g.garage.drive,0.,0.)
		g.garage.road_info()
		await g.capture(suffix+"_road")
		g.set_physics_process(true)
		g.p.wardrobe={"rim":1,"fin":2,"rally":true}
		g.p.paint=1
		g.p.bike={"selected":bike,"paint":4,"rim":1,"wings":true,"screen":2}
		g.open_garage()
		g.garage.style()
		await g.capture(suffix+"_tune")
	print("PASS vehicle views complete")
	g.quit()
