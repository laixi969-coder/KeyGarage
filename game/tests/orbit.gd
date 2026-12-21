extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.p.paint=0
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	var w=g.world
	var samples=0
	var obstructed=0
	g.set_physics_process(false)
	for z in ["base","garage"]:
		g.garage.select(z)
		for t in ([1.,.57,0.] if z=="base" else [0.]):
			if z=="base":w.car.pose(t)
			for zoom in [7.95,5.]:
				w.zoom=zoom
				var least=2000
				for i in 72:
					w.orbit=TAU*i/72.
					w.camera_step()
					await process_frame
					RenderingServer.force_draw(false)
					var image=root.get_texture().get_image()
					var lit=0
					for y in range(10,30):
						for x in range(17,47):
							var c=image.get_pixel(x*image.get_width()/64,y*image.get_height()/40)
							if c.r>.485 and c.r>c.g*1.3 and c.r>c.b*1.2:lit+=1
					samples+=1
					least=mini(least,lit)
					if lit<8:obstructed+=1
					if z=="base" and zoom>7 and t==1 and i in [13,20,25,29,34]:
						image.save_png("user://arc%d.png"%i)
				print(z," pose ",t," zoom ",zoom," min orange samples ",least,"/600")
	print("Orbit samples ",samples," low visibility ",obstructed)
	quit(int(obstructed>0))
