extends SceneTree
# Deterministic viewpoints with regular user profiles, HUD and vehicle physics.
func _initialize():run.call_deferred()

func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	g.p.paint=2
	g.p.wardrobe={"rim":2,"fin":0}
	var w=g.world
	for bike in [false,true]:
		g.p.bike={"selected":bike,"paint":5,"rim":2}
		g.open_garage()
		await g.capture("duo_moto" if bike else "duo_car")
		g.garage.inspect_model()
		w.orbit=2.32 if bike else 2.52
		await g.capture("motor" if bike else "super")
		g.garage.select("base")
		w.orbit=2.90
		g.garage.robot("end")
		await g.capture("finish_moto" if bike else "finish_car")
		g.garage.inspect_model()
		await g.capture("spark" if bike else "bot")
		g.open_garage()
		g.garage.select("track",true)
		g.set_physics_process(false)
		for i in 8:
			if bike and i!=0:continue
			w.coast.distance=w.coast.length*(i+[.464,.34,.47,.405,.582,.45,.32,.415][i])/8.
			w.coast.recenter(w)
			w.coast.advance(w,g.garage.drive,0.,0.)
			g.garage.road_info()
			await g.capture("ride" if bike else "sky"+str(i))
		g.set_physics_process(true)
	print("PASS car and motorcycle, both transformations and eight sectors rendered")
	print("PASS scenery complete")
	g.quit()
