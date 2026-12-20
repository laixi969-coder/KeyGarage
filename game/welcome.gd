extends RefCounted
const UI=preload("res://ui.gd")
const COVERS=[preload("res://assets/comet/cars.png"),preload("res://assets/comet/castle.png")]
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
		var cover=TextureRect.new()
		cover.texture=COVERS[i]
		cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u.place(cover,x+13,197,548,343)
		u.text(["跑车   ·   摩托车   ·   变形基地","搭城堡   ·   试衣间   ·   公主彩妆"][i],x+10,548,554,45,25,color)
		u.button(["男孩   ·   小小车库    ▶","女孩   ·   星光城堡    ▶"][i],x+18,603,538,go,color,32,82,title)
	if setup:u.button("家长首次设置",488,718,304,g.guardian.enter,UI.SUN,25,67)
	else:
		var current="星光城堡" if g.p.theme=="castle" else "小小车库"
		u.text(message if message else "按空格继续   ·   "+current,205,720,870,61,24,UI.SUN if message else UI.WHITE)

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
func find_or_create(g,theme):
	var db=g.db
	var ids=db.ids()
	var path=db.root+"last-"+theme
	var preferred=FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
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
