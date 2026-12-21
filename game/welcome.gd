extends RefCounted
const UI=preload("res://ui.gd")
const Stage=preload("res://palace_stage.gd")
const SALON=preload("res://assets/comet/salon.png")
const WORLDS=["comet","castle"]
var message=""

func panel(g):
	var u=g.ui
	u.panel(0,0,1280,800,"101e3a",0)
	for i in 17:
		var x=(173*i+57)%1200
		var y=96+(i*67)%87
		u.text("✦",x,y,27,29,14+i%3*4,["6ce9ef","ffbcd9","fbd477"][i%3])
	u.buddy(31,32)
	u.text("小小车库",124,32,177,68,34,UI.WHITE,0)
	u.text("今天去哪儿玩？",378,42,524,92,48)
	u.button("家长",1019,38,113,g.guardian.enter,UI.NAVY,22,68,"家长空间")
	u.button("退出",1146,38,100,g.quit,UI.NAVY,22,68)
	var setup=not g.qa and not g.guardian.guard.exists()
	for i in 2:
		var x=52+602*i
		var color=["6aeaf4","ffb5d0"][i]
		var title=["小小车库","星光城堡"][i]
		var go=enter.bind(g,WORLDS[i])
		u.button("",x,181,574,go,"213756" if not i else "472f58",28,524,title)
		if not i:
			g.garage.display(true)
		else:
			var cover=TextureRect.new()
			cover.texture=SALON
			cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
			u.place(cover,x+13,197,548,343)
			var girls=TextureRect.new()
			girls.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			girls.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var wardrobe=preview(g,"castle").get("palace",{})
			if wardrobe.has("dress") and DisplayServer.get_name()!="headless":
				u.place(girls,x+164,203,246,328)
				show_outfit(girls,wardrobe)
			else:
				girls.texture=Stage.SHEETS.sisters
				u.place(girls,x+39,203,495,330)
		u.text(["跑车   ·   摩托车   ·   变形基地","搭城堡   ·   试衣间   ·   公主彩妆"][i],x+10,548,554,45,25,color)
		u.button(["男孩   ·   小小车库    ▶","女孩   ·   星光城堡    ▶"][i],x+18,603,538,go,color,32,82,title)
	if setup:u.button("家长首次设置",488,718,304,g.guardian.enter,UI.SUN,25,67)
	else:
		var current="星光城堡" if g.p.theme=="castle" else "小小车库"
		u.text(message if message else "按空格继续   ·   "+current,205,720,870,61,24,UI.SUN if message else UI.WHITE)

# Use the dressing room material for a single transparent frame. No room,
# lesson, child profile or live animation is created for this menu.
func show_outfit(card,data):
	var view=SubViewport.new()
	view.own_world_3d=true
	view.transparent_bg=true
	view.size=Vector2i(492,656)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	card.add_child(view)
	card.texture=view.get_texture()
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=4.
	cam.position.z=3.
	view.add_child(cam)
	var doll=MeshInstance3D.new()
	doll.mesh=QuadMesh.new()
	doll.mesh.size=Vector2(3.,4.)
	doll.material_override=Stage.make_costume()
	Stage.apply_outfit(doll.material_override,data)
	view.add_child(doll)

func rest(g):
	var u=g.ui
	var today=g.p.usage[g.clock.date]
	var castle=g.p.theme=="castle"
	var name="城堡" if castle else "车库"
	var title=name+"今天提前休息啦" if today.get("ended",false) else "今天的"+name+"时间用完啦"
	var played="今天已玩 %d 分钟"%int(today.time/60.) if today.time>=60 else "今天已玩不到 1 分钟"
	var done=g.p.trials.filter(func(t):return t.get("day")==g.clock.date and t.result in ["independent","assisted"])
	if done:played+="    ·    找到了 "+done.back().target+" 键"
	var accent="ffbad5" if castle else UI.SKY
	if castle:
		u.panel(0,0,1280,800,"302641",0)
		var cover=TextureRect.new()
		cover.texture=SALON
		cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u.place(cover,260,161,760,475)
	u.panel(31,25,1218,117,"101e3af5",30)
	u.text(title,242,32,796,55,35,UI.SUN)
	u.text(played,208,84,864,46,23,UI.WHITE)
	u.button("回首页",54,48,160,g.home,UI.WHITE,23,68)
	u.button("家长",1066,48,160,g.guardian.enter,UI.WHITE,23,68)
	if not castle:
		var bike=g.world.car.biking
		u.panel(34,241,251,279,"101e3af5",28)
		u.text("下次开哪辆？",40,253,239,53,25)
		for i in 2:
			var selected=bike==(i==1)
			var y=318+i*93
			u.button(["汽车","摩托车"][i],54,y,211,g.garage.select_vehicle.bind(i==1),accent if selected else UI.NAVY,27,73)
			if selected:u.text("✓",60,y,49,73,26,UI.INK)
	u.panel(31,656,1218,118,"101e3af5",30)
	u.text("明天再来玩，进度已保存",60,664,564,52,27,UI.WHITE,0)
	u.text("需要继续玩？请家长输入口令，今天加 5 分钟",60,716,658,44,21,accent,0)
	u.button("家长加时",750,680,245,g.guardian.enter.bind(true),UI.SUN,26,71)
	u.button("下次见",1015,680,207,g.quit,UI.WHITE,25,71)

func enter(g,theme):
	if g.mode!="home":return
	message=""
	if not g.qa and not g.guardian.guard.exists():
		g.guardian.enter()
		return
	if g.p.theme!=theme:
		if not g.save():return
		var data=find_or_create(g,theme)
		if not data:
			g.draw_ui()
			return
		g.guardian.family.activate_profile(data)
		if g.info:return
	g.open_garage()

# Restore only the last selected profile for this world. A broken save must
# never turn into a new blank child or silently redirect to another child.
func last_key(db,theme):
	var path=db.root+"last-"+theme
	return FileAccess.get_file_as_string(path) if db.local_path(path) and FileAccess.file_exists(path) else ""

# Reading a card must never activate, save or create the other player.
func preview(g,theme):
	if g.p.theme==theme:return g.p
	var item=g.db.load_profile(last_key(g.db,theme))
	return item if item.get("theme")==theme else {}

func find_or_create(g,theme):
	var db=g.db
	var ids=db.ids()
	var preferred=last_key(db,theme)
	var options=[]
	var damaged=false
	for key in ids:
		if key==g.p.id:continue
		var item=db.load_profile(key)
		if not item:
			damaged=true
			continue
		if item.theme==theme:
			if key==preferred:return item
			options.append(item)
	if damaged or options.size()>1:
		message="请家长在存档管理中选择或恢复档案"
		return {}
	if options:return options[0]
	if ids.size()>=6:
		message="已有六个档案，请家长打开存档管理"
		return {}
	var child=db.fresh()
	child.theme=theme
	if theme=="castle":child.nickname="小公主"
	child.settings=g.p.settings.duplicate(true)
	if not db.commit_snapshot(child):
		message="新档案暂时无法保存，请检查磁盘空间"
		return {}
	return child
