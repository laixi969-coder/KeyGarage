extends SceneTree
# Offline recording of the two original entrances with a temporary QA family.
var g
func _initialize():run.call_deferred()
func hold(n):
	for frame in n:await process_frame

func click(label):
	for node in g.ui.get_children():
		if node is Button and node.text==label and node.is_visible_in_tree():
			for down in [true,false]:
				var e=InputEventMouseButton.new()
				e.button_index=MOUSE_BUTTON_LEFT
				e.position=node.get_rect().get_center()
				e.global_position=e.position
				e.pressed=down
				root.push_input(e,true)
			return
	print("FAIL missing ",label)
	quit(1)

func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	root.push_input(e,true)

func tap(code):
	key(code,true)
	key(code,false)

func steer(code,n):
	key(code,true)
	await hold(n)
	key(code,false)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await hold(36)
	tap(KEY_LEFT)
	g.p.settings.lock=2
	await hold(26)
	tap(KEY_M)
	await hold(42)
	click("选站出发")
	await hold(44)
	click("风蚀石门")
	await hold(12)
	click("只开车")
	key(KEY_SPACE,true)
	await hold(41)
	await steer(KEY_RIGHT,16)
	await hold(38)
	if g.world.coast.distance<42.:quit(1);return
	await steer(KEY_LEFT,28)
	await hold(45)
	await steer(KEY_RIGHT,17)
	await hold(57)
	key(KEY_SPACE,false)
	click("回车库")
	await hold(15)
	click("骑摩托")
	await hold(35)
	tap(KEY_M)
	await hold(19)
	click("选站出发")
	await hold(19)
	click("切换到反向")
	await hold(35)
	tap(KEY_4)
	await hold(6)
	if not g.world.coast or not g.world.coast.backward:quit(1);return
	if g.garage.letters.phase!=g.garage.Letters.Phase.QUIET:click("只开车")
	key(KEY_SPACE,true)
	await hold(39)
	await steer(KEY_RIGHT,15)
	await hold(9)
	await steer(KEY_LEFT,17)
	await hold(6)
	if not g.garage.drive.burst:quit(1);return
	await hold(43)
	await steer(KEY_LEFT,13)
	await steer(KEY_RIGHT,21)
	await hold(59)
	key(KEY_SPACE,false)
	click("回车库")
	await hold(13)
	click("回首页")
	await hold(26)
	tap(KEY_RIGHT)
	await hold(33)
	click("花园剧场")
	await hold(30)
	click("换戏服")
	await hold(23)
	tap(KEY_S)
	await hold(33)
	tap(KEY_RIGHT)
	await hold(16)
	tap(KEY_S)
	await hold(26)
	tap(KEY_RIGHT)
	await hold(16)
	tap(KEY_A)
	await hold(39)
	tap(KEY_SPACE)
	await hold(398)
	if not g.p.palace.has("show") or g.p.palace.show.acts!=[1,1,0]:
		print("FAIL story save")
		quit(1)
		return
	print("PASS tour complete")
	quit()
