extends SceneTree
var g
var failed=false
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func _initialize():run.call_deferred()

func mouse(at,down):
	var e=InputEventMouseButton.new()
	e.position=at
	e.global_position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	root.push_input(e,true)

func click(x,y):
	var v=Vector2(x,y)
	var e=InputEventMouseMotion.new()
	e.position=v
	e.global_position=v
	root.push_input(e,true)
	mouse(v,true)
	mouse(v,false)
	await process_frame

func key(code):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await process_frame

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	await click(588,687)
	check(g.mode=="garage","home click")
	await key(KEY_A)
	await key(KEY_S)
	await key(KEY_D)
	await click(1165,214)
	check(g.mode=="regions" and g.ui.find_children("*","Button",false,false).size()>=6,"regions via UI")
	for i in range(1,6):
		await click(216+(i%3)*368,320+int(i/3)*242)
		check(g.world.zone==g.garage.ZONES[i],"zone "+str(i))
		if i==5:
			await key(KEY_SPACE)
			check(g.world.car.destination==1.,"transform by space")
			await click(1169,732)
		else:await click(95,728)
		check(g.mode=="garage","exit from "+str(i))
		if i!=5:await click(1165,214)
	var original_paint=g.p.paint
	await click(1169,301)
	check(g.mode=="style","style")
	await click(72,270)
	await click(268,721)
	check(g.p.paint==original_paint,"cancel free preview")
	await click(102,184)
	check(g.mode=="rally","stage map opens from garage")
	await click(164,700)
	check(g.mode=="garage","stage map returns to garage")
	await click(91,266)
	check(g.mode=="school","school")
	await click(266,239)
	await click(195,238)
	check(g.mode=="course","alphabet")
	await key(KEY_A)
	check(g.mode=="garage" and g.p.trials.size()==1,"answer and exit")
	await key(KEY_SPACE)
	check(g.mode=="ask" and g.target=="S","letter room progress carries over to the rally")
	await key(KEY_S)
	check(g.mode=="drive","driving")
	await key(KEY_ESCAPE)
	check(g.paused,"escape pause")
	await click(630,389)
	check(not g.paused and g.mode=="garage","pause back to garage")
	await click(1181,389)
	check(g.mode=="album","album")
	await click(132,720)
	await click(1219,71)
	await click(755,475)
	check(g.mode=="parent","parent lock")
	await key(KEY_ESCAPE)
	check(g.mode=="home","close parent")
	quit(int(failed))
