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

func key(code,command=false):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.meta_pressed=command
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await process_frame

func map_keys():
	await key(KEY_M,true)
	check(g.mode=="garage","command M leaves the game state alone")
	await key(KEY_M)
	var first=root.gui_get_focus_owner()
	check(g.mode=="regions" and first is Button and "环岛长途" in first.text,"M opens the route map with a visible focus")
	await key(KEY_RIGHT)
	await key(KEY_ENTER,true)
	var next=root.gui_get_focus_owner()
	check(g.mode=="regions" and next is Button and "雪山邮路" in next.text,"right moves focus and command Enter cannot start a trip")
	await key(KEY_ENTER)
	check(g.mode=="free" and g.world.coast and g.world.coast.route_id==2 and not g.keys.held,"Enter starts the highlighted trip with no pending input")
	g.open_garage()
	await key(KEY_M)
	await key(KEY_DOWN)
	await key(KEY_RIGHT)
	await click(1210,65)
	check(g.paused and g.mode=="regions","map pause button remains available")
	await key(KEY_ESCAPE)
	await key(KEY_SPACE)
	check(g.mode=="free" and g.world.zone=="blocks" and g.world.speed==0,"resume preserves focus and Space does not start the L1 motor")
	g.open_garage()
	g.p.settings.off=["track","blocks"]
	await key(KEY_M)
	await key(KEY_RIGHT)
	await key(KEY_SPACE)
	check(g.mode=="regions" and g.world.zone=="garage","keyboard respects closed routes")
	await key(KEY_ESCAPE)
	check(g.mode=="garage" and not g.paused,"Escape returns directly to garage")
	g.p.settings.off=["blocks"]
	g.p.settings.no_class=true
	await key(KEY_SPACE)
	check(g.mode=="regions","a Space that opens the fallback map cannot also launch the focused trip")
	g.open_garage()
	g.p.settings.erase("no_class")
	g.p.settings.erase("off")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	await click(588,687)
	check(g.mode=="garage","home click")
	await map_keys()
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
