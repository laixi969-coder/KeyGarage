extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	g.garage.select("base")
	var c=g.world.car
	for i in [0,10,22,37,48,58,73,87,100,101]:
		g.world.orbit=2.85 if i!=101 else 1.31
		c.destination=minf(1,i*.01)
		c.pose(c.destination)
		g.world.camera_step()
		await g.capture("pose"+str(i))
	g.quit()
