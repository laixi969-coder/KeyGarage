extends SceneTree
func _initialize():run.call_deferred()

# Capture the actual selection screen with each saved vehicle preference.
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	for bike in [false,true]:
		g.p.bike={"selected":bike}
		g.home()
		await g.capture("home_moto" if bike else "home_car")
	g.quit()
