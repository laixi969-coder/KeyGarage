extends SceneTree

var game
func _initialize():run.call_deferred()
func run():
	game=preload("res://main.tscn").instantiate()
	game.qa=true
	root.add_child(game)
	var g=game
	await process_frame
	RenderingServer.force_draw(false)
	print("rendered pixels ",root.get_texture().get_image().get_size())
	await g.capture("home")
	g.open_garage()
	g.free_key(KEY_A)
	await g.capture("garage")
	g.play()
	await g.capture("ask")
	g.attempt("A")
	await create_timer(1.08).timeout
	await g.capture("drive")
	print("M1 ",g.world.impact," coins ",g.p.coins," pos ",g.world.driver.position)
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	for z in ["track","city","stunt","base"]:
		g.garage.select(z)
		if z=="base":
			g.world.car.destination=1.
			g.world.car.pose(1.)
		await g.capture(z)
	g.open_garage()
	g.garage.regions()
	await g.capture("regions")
	g.open_garage()
	g.garage.style()
	g.p.wardrobe.rally=true
	g.world.car.style(g.p)
	await g.capture("rally")
	g.p.wardrobe.rally=false
	g.world.car.style(g.p)
	await g.capture("style")
	g.open_garage()
	g.school.open()
	await g.capture("lessons")
	g.school.choose(5)
	await g.capture("word")
	g.school.library()
	await g.capture("cards")
	g.school.choose(9)
	g.school.key("F")
	await g.capture("release")
	g.school.choose(10)
	for letter in "ASD":g.school.key(letter)
	await create_timer(2.71).timeout
	await g.capture("assembly")
	g.open_garage()
	g.guardian.enter()
	g.guardian.unlocked=true
	for i in 6:
		g.guardian.page(i)
		await g.capture("adult"+str(i))
	g.guardian.courses()
	await g.capture("subjects")
	g.guardian.password()
	await g.capture("rescue")
	g.guardian.exit_page()
	g.quit()
