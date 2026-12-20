extends SceneTree
func _initialize():run.call_deferred()
func run():
	var tmp=OS.get_environment("KEYGARAGE_TEMP")
	if tmp.is_empty() or not OS.get_user_data_dir().begins_with(tmp+"/") or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var g=preload("res://main.tscn").instantiate()
	root.add_child(g)
	g.voice.stop()
	g.voice.enabled=false
	if g.qa or g.mode!="home" or not g.guardian.guard.lease:
		quit(1)
		return
	var guard=g.guardian.guard
	var fresh=not guard.exists()
	if fresh:
		g.open_garage()
		if g.mode!="parent" or not guard.create(g.db.id().substr(0,10)):
			quit(1)
			return
		print("PASS first visit opens parent setup under isolated temporary home")
		g.guardian.exit_page()
		g.open_garage()
		g.p.coins=7
		g.save()
		var other=preload("res://main.tscn").instantiate()
		root.add_child(other)
		if other.mode!="error" or not other.p.is_empty():
			quit(1)
			return
		print("PASS second normal instance refused before loading profiles")
	else:
		g.open_garage()
		if g.p.coins!=7 or g.mode!="garage":
			quit(1)
			return
		print("PASS normal restart reads original progress and no new password prompt")
	g.home()
	g.welcome.enter(g,"castle")
	if g.mode!="castle" or g.p.theme!="castle" or g.p.coins!=0 or g.db.ids().size()!=2:
		quit(1)
		return
	if fresh:
		g.p.palace.built=4
		g.p.palace.room="bed"
		g.p.palace.sleep=3
	elif g.p.palace.built!=4 or not g.palace.sleeping():
		quit(1)
		return
	else:print("PASS full restart retains a separate castle, tower count and sleep")
	g.home()
	g.welcome.enter(g,"comet")
	if g.mode!="garage" or g.p.coins!=7 or g.p.has("palace"):
		quit(1)
		return
	g.voice.stop()
	await create_timer(.2).timeout
	g.quit()
