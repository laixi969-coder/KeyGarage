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
	if not guard.exists():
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
	await process_frame
	g.quit()
