extends SceneTree
func _initialize():run.call_deferred()
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:quit(1)
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.open_garage()
	g.p.settings.lock=2
	for low in [false,true]:
		g.p.settings.low=low
		g.world.low=low
		g.garage.select("track",4,3)
		var canyon=g.world.scenery.get_children().filter(func(node):return node.get_script()==preload("res://canyon.gd"))[0]
		check(canyon.balloons.size()==14,"fourteen complete envelopes and baskets")
		await process_frame
		var balloon=canyon.balloons[8]
		var pose=balloon.transform
		for i in 19:await process_frame
		check((pose==balloon.transform)==low,"flight obeys reduced motion "+str(low))
		g.pause_game()
		await process_frame
		pose=balloon.transform
		for i in 15:await process_frame
		check(pose==balloon.transform,"pause freezes balloon "+str(low))
		g.resume()
		g.open_garage()
		check(not g.world.seaside.sky_material.get_shader_parameter("sunset"),"switching back clears sunset")
	quit()
