extends RefCounted

const Stage=preload("res://palace_stage.gd")
const Gowns=preload("res://core/gowns.gd")
const THEMES=["春日花会","星空舞会","冰雪茶会"]
const PALETTES=["ffcdd9","d5c6ff","bfeafb"]
const INK="3b2b50"
const PLUM="392b50f5"
const CREAM="ffdfa1"
const INSPIRATION=[[5,6,9,0],[7,8,1,10],[2,4,3]]
var active=false
var slot=0
var drafts=[]
var props

# A try-on is a copy. Only an explicit save writes the album, and only a
# confirmed outfit can enter the same learning flow as a gallery selection.
func enter(g):
	var palace=g.palace
	if palace.cooldown or g.reminder:return
	active=true
	palace.gallery=true
	g.keys.fence()
	g.voice.stop()
	drafts=palace.data.get("looks",[{},{},{}]).duplicate(true)
	for i in THEMES.size():
		if not drafts[i]:drafts[i]=inspiration(i,0)
	props=Node3D.new()
	palace.stage.add_child(props)
	select(g,0)

func close(g):
	active=false
	drafts.clear()
	props.queue_free()
	var palace=g.palace
	palace.gallery=false
	palace.stage.show_room(g.world,palace.data,"dress")
	g.keys.fence()

func inspiration(i,index):
	var dress=INSPIRATION[i][index]
	var gown=Gowns.SETS[dress]
	return {"dress":dress,"hair":1 if dress==7 else gown.hair,"crown":gown.crown,"cheek":[1,2,0][i],"lips":i,"sticker":[2,1,0][i]}

func select(g,i):
	slot=i
	var stage=g.palace.stage
	stage.mural.albedo_texture=Stage.PLATES["dress" if slot==2 else "build"]
	stage.mural.albedo_color=[Color.WHITE,Color("63629e"),Color("cce7ff")][slot]
	for child in props.get_children():child.free()
	for side in [-1,1]:
		var x=640+side*249
		match slot:
			0:
				stage.prop(props,Stage.TREATS,Stage.ROSES,x,653,159,28)
				stage.prop(props,Stage.TREATS,Stage.ROSES,x+side*65,674,94,46)
			1:
				for j in 3:
					stage.prop(props,Stage.TREATS,Rect2(414,789,401,434),640+side*[241,155,308][j],[255,165,370][j],[91,57,57][j],55)
			2:
				stage.prop(props,Stage.FURNITURE,Rect2(629,775,623,305),x,667,206,1)
				if side==-1:stage.prop(props,Stage.TREATS,Rect2(818,783,432,469),x,620,143,20)
				else:stage.prop(props,Stage.TREATS,Stage.FOOD[1],x,620,120,20)
	refresh(g)

func refresh(g):
	Stage.apply_outfit(g.palace.stage.costume,drafts[slot])
	g.draw_ui()

func change(g,field):
	var style=drafts[slot]
	match field:
		"idea":
			var choices=INSPIRATION[slot]
			drafts[slot]=inspiration(slot,(choices.find(int(style.dress))+1)%choices.size())
		"current":
			for key in Gowns.FIELDS:style[key]=int(g.palace.data[key])
		"make":
			for key in ["cheek","lips","sticker"]:style[key]=(int(style[key])+1)%3
		_:
			var count=Gowns.SETS.size() if field=="dress" else 3
			style[field]=(int(style[field])+1)%count
	refresh(g)

func collect(g):
	var data=g.palace.data
	if not data.has("looks"):data.looks=[{},{},{}]
	if data.looks[slot]==drafts[slot]:return
	data.looks[slot]=drafts[slot].duplicate()
	g.schedule_save()
	g.voice.chime()
	g.draw_ui()

func wear(g):
	var chosen=drafts[slot]
	close(g)
	g.palace.outfit(g,int(chosen.dress),chosen)

func key(g,k):
	match k:
		KEY_LEFT,KEY_RIGHT:select(g,posmod(slot+(1 if k==KEY_RIGHT else -1),THEMES.size()))
		KEY_SPACE:change(g,"idea")
		KEY_ENTER,KEY_KP_ENTER:wear(g)

func panel(g):
	var u=g.ui
	var style=drafts[slot]
	var looks=g.palace.data.get("looks",[{},{},{}])
	var color=PALETTES[slot]
	var saved=style==looks[slot]
	u.button("返回试衣间",32,30,205,g.palace.toggle_gallery.bind(g),u.WHITE,23,62)
	u.panel(471,28,338,62,PLUM,31,"ffe8c97a",5)
	if g.reminder:u.text(g.reminder,471,28,338,62,21,CREAM)
	else:u.text("✦    "+THEMES[slot]+"    ✦",471,28,338,62,28,color)
	u.button("穿上这套",1040,30,207,wear.bind(g),CREAM,25,63)
	u.panel(32,159,262,471,PLUM,30,"ffe8c955",5)
	u.text("我的搭配",48,178,230,52,30,CREAM)
	for i in THEMES.size():
		var y=249+i*95
		var label=THEMES[i]
		var tab=u.button(label,54,y,218,select.bind(g,i),PALETTES[i] if i==slot else "57486c",23,77)
		for state in ["normal","hover","pressed"]:tab.get_theme_stylebox(state).content_margin_left=47
		var gown=Gowns.SETS[int(looks[i].dress)] if looks[i] else Gowns.SETS[INSPIRATION[i][0]]
		var tile=AtlasTexture.new()
		tile.atlas=Stage.SHEETS[gown.sheet]
		tile.region=Gowns.region(gown)
		tile.filter_clip=true
		var image=TextureRect.new()
		image.texture=tile
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u.place(image,67,y+4,52,69)
		if looks[i]:u.text("✓",235,y,32,77,21,INK if i==slot else CREAM)
	u.button("用身上的搭配",54,542,218,change.bind(g,"current"),"64587e",21,62)
	u.panel(986,159,262,471,PLUM,30,"ffe8c955",5)
	u.text(Gowns.SETS[int(style.dress)].name,1002,178,230,52,27,color)
	var fields=["dress","hair","crown","make"]
	for i in fields.size():
		u.button(["换裙子","换发型","换头饰","换妆容"][i],1008,243+i*72,218,change.bind(g,fields[i]),u.WHITE,23,59)
	u.button("换个灵感",1008,542,218,change.bind(g,"idea"),color,23,62)
	u.panel(32,695,1216,76,PLUM,27,"ffe8c955",5)
	u.text("← →  选场景       空格  换灵感",48,695,384,76,20)
	var note="这套已经收好啦" if saved else ("收藏会换掉这一页的旧搭配" if looks[slot] else "选一套喜欢的，收进这一页")
	u.text(note,444,695,429,76,22,color)
	u.button("已收藏  ✓" if saved else "收藏搭配",1000,704,229,collect.bind(g),color,23,58)
