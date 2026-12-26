extends SceneTree
const KEYS=[KEY_A,KEY_S,KEY_D]
var g
var failed=false
func _initialize():run.call_deferred()
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)
func frames(n):
	for i in n:await physics_frame
func button(label):
	for child in g.ui.get_children():
		if child is Button and child.text==label:return child
	return null
func caption(label):
	for child in g.ui.get_children():
		if child is Label and label in child.text:return true
	return false
func click(pos):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=pos
		e.global_position=pos
		e.pressed=down
		root.push_input(e,true)
func press(label):
	var b=button(label)
	if not b:check(false,"missing "+label);return
	click(b.get_rect().get_center())
func key(k):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)
func shot(label):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path="user://"+label+".jpg"
	check(root.get_texture().get_image().save_jpg(path,.95)==OK,"picture "+ProjectSettings.globalize_path(path))

func missing_item(play):
	# Count repeated pastries individually; compare the order with the tray.
	var left=play.target.duplicate()
	for item in play.picked:
		if item not in left:return -1
		left.erase(item)
	return left[0] if left.size()==1 else -1

func missing_tea(play):
	var order=play.target.duplicate()
	var served=play.picked.duplicate()
	press("找缺的点心")
	var first=play.target.duplicate()
	var tray=play.picked.duplicate()
	var need=missing_item(play)
	check(need>=0 and tray.size()>=2 and not caption("✓") and not caption("✦"),"missing pastry starts with one gap and no hints")
	if failed:return []
	await shot("tea_missing")
	key(KEYS[(need+1)%3])
	check(play.target==first and play.picked==tray and caption("✦") and caption("✓") and not button("再来一轮"),"wrong pastry leaves the tray untouched and shows a hint")
	click(Vector2(221+303*need,630))
	check(play.picked.size()==first.size() and button("再来一轮"),"one click supplies the last pastry")
	press("再来一轮")
	check(missing_item(play)>=0 and play.target!=first and not button("再来一轮"),"another missing-pastry round changes the order and leaves one gap")
	var next=[play.target.duplicate(),play.picked.duplicate()]
	press("回到配餐")
	check(play.target==order and play.picked==served and caption("1 / 3"),"return to serving preserves the original partial tray")
	return next

func compose(play,order):
	press("自己编灯")
	check(play.target.is_empty(),"first custom lantern sequence starts empty")
	key(KEY_A)
	key(KEY_SPACE)
	check(play.target==[0] and caption("至少选两盏") and not button("再看一次"),"one lantern cannot start a challenge")
	key(KEY_S)
	press("撤回一个")
	check(play.target==[0],"undo removes only the newest lantern")
	for code in [KEY_D,KEY_S,KEY_A]:key(code)
	await shot("my_lights")
	key(KEY_S)
	key(KEY_D)
	check(play.target==[0,2,1,0,1] and button("藏起来挑战"),"ASD composes up to five lanterns")
	if failed:return []
	var pattern=play.target.duplicate()
	press("回到回声")
	check(play.target==order and button("记好了，藏起来"),"leaving the editor restores the random preview")
	return pattern

func switch_games(play,order,pattern,next_tea):
	press("自己编灯")
	check(play.target==pattern and button("撤回一个"),"return to the custom editor keeps the draft")
	press("藏起来挑战")
	key(KEYS[pattern[0]])
	key(KEYS[(pattern[1]+1)%3])
	check(caption("再试这一盏") and play.picked==pattern.slice(0,1),"a mistake keeps the first custom lantern lit")
	press("再看一次")
	key(KEY_SPACE)
	check(button("再看一次") and play.picked==pattern.slice(0,1),"custom preview and hide preserve correct prefix")
	press("小兔茶会")
	press("找缺的点心")
	check(play.target==next_tea[0] and play.picked==next_tea[1],"changing games restores the second missing-pastry order")
	var need=missing_item(play)
	if need>=0:key(KEYS[need])
	check(button("再来一轮"),"keyboard completes the resumed missing-pastry order")
	press("试试星灯回声")
	check(play.target==order and caption("1 / 2") and button("自己编灯"),"missing tea result opens the saved random echo")
	press("小兔茶会")
	check(caption("0 / 4"),"ordinary serving keeps its own new round")
	press("星灯回声")
	press("自己编灯")
	check(play.target==pattern and play.picked==pattern.slice(0,1) and button("再看一次"),"switching games preserves a hidden custom challenge")
	press("回到回声")
	check(play.target==order and caption("1 / 2") and button("再看一次"),"random echo still waits for the second lantern")

func finish_custom(play,order,pattern):
	press("自己编灯")
	for item in pattern.slice(1):key(KEYS[item])
	check(play.picked==pattern and button("再编一组"),"finish the saved custom challenge from random results")
	press("试试小兔茶会")
	check(caption("0 / 4") and button("找缺的点心"),"custom result opens the saved regular tray")
	press("星灯回声")
	press("自己编灯")
	press("再编一组")
	check(play.target.is_empty() and play.picked.is_empty(),"compose again clears only the custom sequence")
	key(KEY_S)
	key(KEY_D)
	key(KEY_SPACE)
	check(button("再看一次") and play.target==[1,2],"space starts a two-lantern challenge")
	key(KEY_S)
	key(KEY_D)
	check(button("再编一组"),"two-lantern sequence can be completed")
	press("回到回声")
	check(play.target==order and button("再来一轮") and caption("花园亮起来"),"random echo results survive custom rounds")

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	key(KEY_RIGHT)
	await frames(3)
	check(g.mode=="castle" and button("小兔工坊"),"workshop entrance in castle")
	if failed:quit(1);return
	await shot("castle_entry")
	var age=g.palace.age
	g.palace.pending_voice=true
	g.voice.active=12
	await frames(24)
	g.voice.active=0
	g.reminder="还有五分钟"
	g.remind_time=4.
	await frames(30)
	check(g.palace.age==age and g.palace.pending_voice,"narration and time announcements do not count as reaction time")
	g.reminder=""
	await frames(8)
	check(g.palace.age>age and not g.palace.pending_voice,"timer resumes after the prompt")
	key(KEY_X)
	var play=g.palace.workshop
	var q=g.palace.question.target
	var room=g.p.palace.duplicate(true)
	var today=g.p.usage[g.clock.date]
	var learned=today.learn
	var left=g.clock.left
	press("小兔工坊")
	key(KEY_ENTER)
	check(g.mode=="castle" and button("星灯回声") and not g.palace.question,"enter cannot start a note")
	await shot("tea")
	var items=play.target.duplicate()
	var absent=0
	while absent in items:absent+=1
	click(Vector2(221+303*absent,630))
	check(caption("换一种点心"),"wrong item gives another try")
	items.reverse()
	click(Vector2(221+303*items.pop_front(),630))
	await frames(25)
	await shot("tea_progress")
	check(caption("1 / 3") and left>g.clock.left and today.learn==learned,"workshop uses play time only")
	var next_tea=await missing_tea(play)
	if failed:quit(1);return
	for item in items:key([KEY_A,KEY_S,KEY_D][item])
	check(button("再来一轮") and caption("下午茶准备好"),"mixed clicks and keys in reverse order complete a tray")
	await shot("tea_done")
	var old=play.target.duplicate()
	press("再来一轮")
	check(play.target!=old and caption("0 / 4"),"new order")
	press("星灯回声")
	check(button("记好了，藏起来"),"memory waits until ready")
	await shot("stars_preview")
	var order=play.target.duplicate()
	var pattern=await compose(play,order)
	if failed:quit(1);return
	press("记好了，藏起来")
	key([KEY_A,KEY_S,KEY_D][order[0]])
	key([KEY_A,KEY_S,KEY_D][(order[1]+1)%3])
	check(caption("再试这一盏"),"memory error keeps correct prefix")
	press("再看一次")
	key(KEY_SPACE)
	await shot("stars_recall")
	press("小兔茶会")
	check(caption("0 / 4"),"switching back keeps the tray")
	press("星灯回声")
	check(caption("1 / 2"),"switching back keeps the lights")
	switch_games(play,order,pattern,next_tea)
	if failed:quit(1);return
	press("Ⅱ")
	left=g.clock.left
	key(KEY_A)
	await frames(10)
	check(g.paused and g.clock.left==left,"workshop pause freezes play clock")
	press("继续玩")
	click(Vector2(221+303*order[1],630))
	check(caption("花园亮起来") and button("再来一轮"),"replay preserves progress")
	await shot("stars_done")
	finish_custom(play,order,pattern)
	check(today.learn==learned and g.p.trials.is_empty() and g.p.palace==room,"all four games leave lesson time, answers and rooms unchanged")
	if failed:quit(1);return
	g.p.settings.low=true
	g.world.low=true
	for i in 12:
		old=play.target.duplicate()
		press("再来一轮")
		if play.target==old or play.target.size()>5:failed=true
		key(KEY_SPACE)
		for item in play.target:key([KEY_A,KEY_S,KEY_D][item])
		if not button("再来一轮"):failed=true
	check(not failed,"12 more solvable low motion orders")
	press("回城堡")
	check(g.palace.question.get("target")==q and g.p.palace==room and g.p.trials.is_empty(),"return keeps the room and pending lesson")
	key(q.unicode_at(0))
	check(g.p.trials.size()==1 and g.p.trials[0].first_key=="X","first answer survives workshop")
	# Simulate a returning family with all stars and a completed castle.
	for badge in g.palace.STARS+["ballroom"]:g.Rewards.earn(g.p,badge,0)
	g.p.palace.built=9
	g.open_garage()
	check(g.palace.stage.lanterns.visible and caption("星光灯会"),"completed home shows festival")
	press("再搭一座")
	check(caption("继续搭城堡") and not g.palace.stage.lanterns.visible,"seven-star rebuild no longer advertises a dark festival")
	press("去餐厅")
	press("7/7   继续搭城堡  ▶")
	check(g.p.palace.room=="build" and g.p.palace.built==0,"rebuild button returns to the building site")
	press("自由玩")
	for j in 9:
		key(KEY_SPACE)
		await frames(80)
	check(g.palace.stage.lanterns.visible and caption("星光灯会"),"ninth piece restores the festival")
	press("小花房")
	check(button("7/7   去看灯会  ▶"),"festival available again after rebuild")
	press("小兔工坊")
	press("回城堡")
	press("找小兔")
	press("小兔工坊")
	check(button("星灯回声") and not button("连打练习"),"entrance in flower room and rabbit garden")
	g.clock.left=.05
	await frames(12)
	check(g.mode=="review" and not button("星灯回声"),"time expires to parent-controlled rest")
	await frames(4)
	if not failed:print("PASS palace play complete")
	quit(int(failed))
