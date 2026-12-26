extends SceneTree

const GIRL="女孩   ·   星光城堡    ▶"
const FIELDS=["dress","hair","crown","cheek","lips","sticker"]
var g
var failed=false

func _initialize():run.call_deferred()

func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)

func visible(text):
	for node in g.ui.get_children():
		if (node is Button or node is Label) and node.is_visible_in_tree() and node.text==text:return node
	return null

func click(title):
	var button=visible(title)
	if not button is Button:
		check(false,"missing button "+title)
		return
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=button.get_rect().get_center()
		e.global_position=e.position
		e.pressed=down
		root.push_input(e,true)
	await process_frame

func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)
	await process_frame

func photo(label):
	if DisplayServer.get_name()=="headless":return
	g.set_physics_process(false)
	for i in 4:await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.get_size()==Vector2i(1280,800) and image.save_jpg("user://look-"+label+".jpg",.95)==OK,"capture "+label)
	g.set_physics_process(true)

func worn():
	var result={}
	for field in FIELDS:result[field]=int(g.p.palace[field])
	return result

func validate_slots():
	var old=g.p.duplicate(true)
	old.palace.erase("looks")
	check(g.db.validated(old),"legacy wardrobe without an album still loads")
	for bad in [[],[{},{}],[{},{},""],[{},{"dress":0},{}]]:
		var broken=g.p.duplicate(true)
		broken.palace.looks=bad
		check(not g.db.validated(broken),"reject malformed album "+str(bad))
	var extra=g.p.duplicate(true)
	extra.palace.looks[0].built=9
	check(not g.db.validated(extra),"an outfit cannot overwrite castle progress")
	for field in FIELDS:
		var broken=g.p.duplicate(true)
		broken.palace.looks[1][field]=99 if field=="dress" else 3
		check(not g.db.validated(broken),"reject invalid saved "+field)

func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	await click(GIRL)
	await click("试衣间")
	if not visible("我的搭配") or not g.palace.question:
		check(false,"album entry and letter prompt in wardrobe")
		quit(1)
		return
	await photo("door")
	var original=worn()
	var target=g.palace.question.target
	await click("我的搭配")
	var learn=g.p.usage[g.clock.date].learn
	await photo("spring")
	await key(target.unicode_at(0))
	await key(KEY_SPACE)
	check(visible("铃兰森林") and g.p.trials.is_empty() and g.p.usage[g.clock.date].learn==learn,"Space changes the idea and album keys never answer or earn study time")
	await key(KEY_ESCAPE)
	check(not g.paused and visible("我的搭配") and worn()==original and g.p.palace.get("looks",[{},{},{}])==[{},{},{}] and g.palace.question.get("target")==target,"Escape discards drafts and resumes the original letter")

	await click("我的搭配")
	await click("收藏搭配")
	await key(KEY_RIGHT)
	await photo("night")
	await click("收藏搭配")
	await click("冰雪茶会")
	await photo("snow")
	await click("收藏搭配")
	var saved=g.p.palace.get("looks",[]).duplicate(true)
	check(saved.size()==3 and saved[0].get("dress")==5 and saved[1].get("dress")==7 and saved[2].get("dress")==2 and worn()==original,"each scene saves its own first suggestion without wearing it")
	if failed:quit(1);return
	await key(KEY_LEFT)
	await click("换个灵感")
	await click("春日花会")
	for label in ["换裙子","换发型","换头饰","换妆容"]:await click(label)
	await click("星空舞会")
	check(visible("晨曦金纱") and g.p.palace.looks==saved,"switching scenes keeps unsaved drafts separate from favourites")
	await click("春日花会")
	await click("收藏搭配")
	var album=g.p.palace.looks.duplicate(true)
	check(album[0].size()==6 and FIELDS.all(func(k):return album[0].has(k) and album[0][k]!=saved[0].get(k)) and album.slice(1)==saved.slice(1),"all six edits replace only the selected favourite")
	await click("用身上的搭配")
	check(visible("玫瑰公主") and g.p.palace.looks==album,"copying the current outfit edits a draft only")
	await click("返回试衣间")
	check(worn()==original and g.p.trials.is_empty(),"closing a preview changes neither clothes nor lessons")
	validate_slots()

	var id=g.p.id
	await click("回首页")
	var restored=g.db.load_profile(id)
	var readback=restored.get("palace",{}).get("looks",[])
	check(readback==album,"all three favourites survive a disk round trip")
	await click("男孩   ·   小小车库    ▶")
	check(g.p.id!=id and not g.p.get("palace",{}).has("looks"),"another child's garage does not inherit the album")
	await click("回首页")
	await click(GIRL)
	await click("我的搭配")
	check(g.p.id==id and visible("铃兰森林") and visible("已收藏  ✓"),"returning opens the saved first page, not a discarded draft")
	for i in 3:await click("换发型")
	check(visible("已收藏  ✓"),"cycling hair back to the loaded favourite restores its saved status")
	await key(KEY_ENTER)
	check(visible("我的搭配") and worn()==original and g.palace.question,"Enter requests the saved look behind the normal letter prompt")
	if failed:quit(1);return
	var answer=g.palace.question.target.unicode_at(0)
	var wrong=KEY_X if answer!=KEY_X else KEY_Z
	await key(wrong)
	check(worn()==original and g.p.trials.is_empty(),"wrong letter keeps the current outfit")
	await click("我的搭配")
	await key(KEY_RIGHT)
	await key(KEY_ESCAPE)
	await key(answer)
	for i in 86:await physics_frame
	check(worn()==album[0] and g.p.trials.size()==1 and g.p.trials[0].first_key==String.chr(wrong),"one correct answer applies all six fields and preserves the first attempt")
	await click("自由玩")
	await click("我的搭配")
	await click("冰雪茶会")
	await click("穿上这套")
	check(worn()==album[2] and g.p.trials.size()==1 and g.p.palace.looks==album,"free play wears the selected look immediately without scoring or editing favourites")
	for i in 30:await physics_frame
	await click("边玩边学")
	check(g.palace.question,"an active letter precedes the family reminder")
	await click("我的搭配")
	await click("星空舞会")
	await click("换裙子")
	var draft=g.palace.album.drafts[1].duplicate()
	learn=g.p.usage[g.clock.date].learn
	g.clock.left=300.04
	for i in 6:await physics_frame
	check(visible("还有五分钟") and visible("收藏搭配") and g.p.palace.looks==album,"a family reminder keeps the unsaved outfit open without collecting it")
	if failed:quit(1);return
	await photo("reminder")
	await click("收藏搭配")
	check(g.p.palace.looks[1]==draft and worn()==album[2],"the same draft can be collected after the reminder")
	await click("换头饰")
	var unsaved=g.palace.album.drafts[1].duplicate()
	g.clock.left=180.04
	for i in 6:await physics_frame
	check(visible("还有三分钟") and not g.palace.question and visible("收藏搭配") and g.p.usage[g.clock.date].learn==learn,"the quiet period retires the letter without losing the draft or accruing study time")
	await click("穿上这套")
	check(worn()==unsaved and g.p.palace.looks[1]==draft and g.p.trials.size()==1,"wearing after the cutoff does not score or overwrite a favourite")
	if not failed:print("PASS lookbook complete")
	quit(1 if failed else 0)
