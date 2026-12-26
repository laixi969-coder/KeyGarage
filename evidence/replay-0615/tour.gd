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

func drive(n):
	var steer=0
	key(KEY_SPACE,true)
	for frame in n:
		var toward=0
		for node in g.ui.get_children():
			if node is Label:
				if node.text=="←  左边":toward=KEY_LEFT
				if node.text=="右边  →":toward=KEY_RIGHT
		if toward!=steer:
			if steer:key(steer,false)
			steer=toward
			if steer:key(steer,true)
		await process_frame
	key(KEY_SPACE,false)
	if steer:key(steer,false)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await hold(42)
	tap(KEY_LEFT)
	g.p.settings.lock=2
	await hold(32)
	tap(KEY_M)
	await hold(30)
	click("环岛长途    ▶")
	await hold(15)
	click("伙伴追逐赛  ▶")
	await drive(171)
	click("换我领跑")
	await drive(185)
	click("回车库")
	await hold(12)
	click("骑摩托")
	await hold(29)
	tap(KEY_M)
	await hold(17)
	click("星夜花城    ▶")
	await hold(5)
	click("伙伴追逐赛  ▶")
	await hold(14)
	click("换我领跑")
	await drive(204)
	click("回车库")
	await hold(13)
	click("回首页")
	await hold(24)
	tap(KEY_RIGHT)
	await hold(32)
	click("试衣间")
	await hold(32)
	click("我的搭配")
	await hold(47)
	click("收藏搭配")
	await hold(20)
	tap(KEY_RIGHT)
	await hold(52)
	click("收藏搭配")
	await hold(20)
	tap(KEY_RIGHT)
	await hold(48)
	click("穿上这套")
	await hold(23)
	tap(g.palace.question.target.unicode_at(0))
	await hold(53)
	click("找小兔")
	await hold(21)
	click("小兔工坊")
	await hold(35)
	click("找缺的点心")
	await hold(48)
	var w=g.palace.workshop
	for j in 3:
		if w.target.count(j)>w.picked.count(j):
			tap([KEY_A,KEY_S,KEY_D][j])
			break
	await hold(32)
	click("星灯回声")
	await hold(28)
	click("自己编灯")
	await hold(24)
	for code in [KEY_D,KEY_A,KEY_S]:
		tap(code)
		await hold(18)
	tap(KEY_SPACE)
	await hold(29)
	for code in [KEY_D,KEY_A,KEY_S]:
		tap(code)
		await hold(21)
	await hold(27)
	print("PASS tour complete")
	quit()
