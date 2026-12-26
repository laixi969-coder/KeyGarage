extends SceneTree
var g
func _initialize():
	var home=OS.get_environment("KEYGARAGE_TEMP")
	if home.is_empty() or OS.get_environment("HOME")!=home or not OS.get_user_data_dir().begins_with(home+"/"):
		quit(2)
		return
	run.call_deferred()
func tap(k):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=k
		e.physical_keycode=k
		root.push_input(e,true)
func lights():
	var n=0
	for c in g.ui.get_children():
		if c is Panel and c.size==Vector2(21,18) and c.get_theme_stylebox("panel").bg_color==Color(g.ui.SUN):n+=1
	return n
func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	tap(KEY_LEFT)
	for k in [KEY_A,KEY_S,KEY_D]:tap(k)
	g.garage.select("base")
	tap(KEY_SPACE)
	print("MECH after launch fraction=",g.world.car.fraction," lights=",lights())
	for i in 60:await physics_frame
	print("MECH after 60 ticks fraction=",g.world.car.fraction," lights=",lights())
	tap(KEY_SPACE)
	print("MECH after reverse fraction=",g.world.car.fraction," lights=",lights())
	g.open_garage()
	g.home()
	tap(KEY_RIGHT)
	g.palace.toggle(g)
	for row in [["build",9],["dress",1],["make",1],["eat",3],["bed",3],["flowers",3],["rabbit",6]]:
		g.palace.visit(g,row[0])
		for i in row[1]:
			tap(KEY_SPACE)
			for j in 83:await physics_frame
	g.palace.visit(g,"build")
	print("PALACE stars=",g.palace.collected(g)," built=",g.p.palace.built," lanterns=",g.palace.stage.lanterns.visible)
	g.palace.replay(g)
	g.palace.visit(g,"dress")
	for b in g.ui.get_children():
		if b is Button and "去看灯会" in b.text:
			print("PALACE advertised=",b.text)
			b.pressed.emit()
			break
	print("PALACE after button room=",g.p.palace.room," built=",g.p.palace.built," lanterns=",g.palace.stage.lanterns.visible)
	g.home()
	tap(KEY_LEFT)
	var readings=[]
	for h in [0,1]:
		g.p=g.db.fresh()
		g.p.settings.guide=h
		g.activate()
		g.open_garage()
		g.garage.select("track",1)
		g.p.checkpoint={"target":"A","hint":h,"zone":"track","skill":"symbol.A"}
		g.garage.letters.present(g)
		var cues=[]
		for c in g.ui.get_children():
			if c is Label or c is Button:cues.append([c.text,c.get_rect()])
		readings.append(cues)
		tap(KEY_A)
		print("ROAD hint=",h," first A result=",g.p.trials.back().result)
		g.open_garage()
	print("ROAD same caption text and rectangles in H0/H1=",readings[0]==readings[1])
	print("UI MEASUREMENTS COMPLETE")
	g.quit()
