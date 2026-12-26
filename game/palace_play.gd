extends RefCounted

# A visit to the workshop never spends a lesson or changes a room's progress.
const UI=preload("res://ui.gd")
const Stage=preload("res://palace_stage.gd")
const LAMP=Rect2(414,789,401,434)
const BUNNY=Rect2(818,783,432,469)
const TABLE=Rect2(629,775,623,305)
const NIGHT="342948f7"
const INK="4c3053"
const GOLD="ffdf9a"
const CREAM="fff4dc"
const PINK="ffd4df"
const NAMES=[["松饼","草莓蛋糕","牛角包"],["玫瑰","星灯","小兔"]]
enum Mode { TEA, LIGHTS, MISSING, COMPOSE }
const SUBTITLES=["小兔的下午茶","星灯的秘密","少了哪一份？","我的星灯"]
const PAIR=[Mode.MISSING,Mode.COMPOSE,Mode.TEA,Mode.LIGHTS]
const SWITCH=["找缺的点心","自己编灯","回到配餐","回到回声"]
enum Step { LOOK, PLAY, DONE, WRITE }
var active=false
var mode=Mode.TEA
var step=Step.PLAY
var target=[]
var picked=[]
var counts=[0,0,0,0]
var message=""
var rounds={}
var bunny
var hop=0.

func is_tea():
	return mode in [Mode.TEA,Mode.MISSING]

func new_round(g,kind):
	var last=target.duplicate() if mode==kind else []
	mode=kind
	counts[kind]+=1
	picked=[]
	message=""
	target=[]
	if kind==Mode.COMPOSE:
		step=Step.WRITE
		g.keys.fence()
		g.draw_ui()
		return
	var size=mini(5,counts[kind]+(2 if is_tea() else 1))
	for i in size:target.append(randi_range(0,2))
	if is_tea():
		# Each order contains a pair, so counting matters even at the start.
		target[2]=target[0]
		if target[0]==target[1]:target[1]=(target[0]+1)%3
		target.sort()
		if target==last:
			for i in size:target[i]=(target[i]+1)%3
			target.sort()
		if kind==Mode.MISSING:
			picked=target.duplicate()
			picked.remove_at(randi_range(0,size-1))
			picked.shuffle()
		step=Step.PLAY
	else:
		if target[0]==target[1]:target[1]=(target[0]+1)%3
		if target==last:target[0]=(3-target[0]-target[1])
		step=Step.LOOK
	g.keys.fence()
	g.draw_ui()

func enter(g):
	if g.mode!="castle" or g.paused or active:return
	g.voice.stop()
	active=true
	if not counts[mode]:new_round(g,Mode.TEA)
	g.keys.fence()
	g.palace.prepare(g)

func leave(g):
	active=false
	bunny=null
	hop=0.
	g.keys.fence()
	g.palace.prepare(g)

func turn(g,kind):
	if kind==mode:return
	rounds[mode]={"step":step,"target":target,"picked":picked,"message":message}
	var resume=rounds.get(kind)
	hop=0.
	if not resume:
		new_round(g,kind)
		return
	mode=kind
	step=resume.step
	target=resume.target
	picked=resume.picked
	message=resume.message
	g.keys.fence()
	g.draw_ui()

func advance(g):
	if step==Step.DONE:
		new_round(g,mode)
		return
	if is_tea():return
	if step==Step.WRITE:
		if target.size()<2:
			message="至少选两盏灯哦"
			g.draw_ui()
			return
		step=Step.PLAY
	else:step=Step.PLAY if step==Step.LOOK else Step.LOOK
	message=""
	g.keys.fence()
	g.draw_ui()

func key(g,k):
	if k==KEY_SPACE:advance(g)
	elif k in [KEY_A,KEY_S,KEY_D]:choose(g,[KEY_A,KEY_S,KEY_D].find(k))

func undo(g):
	if step!=Step.WRITE or not target:return
	target.pop_back()
	message=""
	g.draw_ui()

func choose(g,item):
	if step==Step.WRITE:
		if target.size()<5:
			target.append(item)
			message=""
			g.voice.fx()
		else:message="五盏灯排好啦，可以藏起来了"
		g.draw_ui()
		return
	if step!=Step.PLAY:return
	var correct=picked.count(item)<target.count(item) if is_tea() else item==target[picked.size()]
	if correct:
		picked.append(item)
		hop=.38 if not g.world.low else 0.
		message=""
		if picked.size()==target.size():
			step=Step.DONE
			g.voice.chime()
		else:g.voice.fx()
	else:
		message="换一种点心吧，看看还缺什么" if is_tea() else "再试这一盏，前面的灯还亮着"
	g.draw_ui()

func tick(dt):
	if hop<=0. or not is_instance_valid(bunny):return
	hop=maxf(0.,hop-dt)
	bunny.position.y=207.-26.*sin(PI*hop/.38)

func sprite(u,sheet,area,center,top,width):
	var art=TextureRect.new()
	var crop=AtlasTexture.new()
	crop.atlas=sheet
	crop.region=area
	crop.filter_clip=true
	art.texture=crop
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return u.place(art,center-width*.5,top,width,width*area.size.y/area.size.x)

func icon(u,item,x,y,size):
	var crop=Stage.FOOD[item] if is_tea() else [Stage.ROSES,LAMP,BUNNY][item]
	var scale=size/maxf(crop.size.x,crop.size.y)
	return sprite(u,Stage.TREATS,crop,x,y-crop.size.y*scale*.5,crop.size.x*scale)

func panel(g):
	var u=g.ui
	var tea=is_tea()
	var tab=Mode.TEA if tea else Mode.LIGHTS
	var writing=step==Step.WRITE
	var done=step==Step.DONE
	var garden=Stage.PLATES.build
	var bg=sprite(u,garden,Rect2(Vector2.ZERO,garden.get_size()),640,0,1280)
	bg.size.y=800
	if not tea:
		bg.modulate=Color("e6c9f8") if done else Color("8874b3")
		for i in 5:
			var x=[70,208,408,1061,1235][i]
			var y=[187,106,105,64,177][i]
			u.panel(x-1,0,2,y+5,GOLD,1)
			var lamp=sprite(u,Stage.TREATS,LAMP,x,y,62)
			if not done and i>=picked.size():lamp.modulate=Color("a886cb")
	u.button("回城堡",30,26,161,leave.bind(g),UI.WHITE,25,70)
	if g.reminder:
		u.panel(356,26,568,70,GOLD)
		u.text(g.reminder,356,26,568,70,25,INK)
	else:
		for i in 2:
			u.button(["小兔茶会","星灯回声"][i],385+i*261,26,248,turn.bind(g,i),GOLD if tab==i else NIGHT,27,70)
	u.button("Ⅱ",1150,26,97,g.pause_game,NIGHT,26,70,"暂停")
	sprite(u,Stage.FURNITURE,TABLE,306,358,396)
	bunny=sprite(u,Stage.TREATS,BUNNY,306,207,221)
	if done:
		for j in 3:
			u.text("♥",166+j*113,175-(j%2)*40,54,55,39,PINK if not tea else "b94671")
	# Each correct item appears on the tray, even when served out of order.
	for j in picked.size():
		var x=306+(j-(picked.size()-1)*.5)*62
		icon(u,picked[j],x,439,75)
	u.panel(482,150,712,318,NIGHT,41,GOLD,12)
	u.text(SUBTITLES[mode],531,164,338,52,25,PINK,HORIZONTAL_ALIGNMENT_LEFT)
	u.button(SWITCH[mode],932,163,235,turn.bind(g,PAIR[mode]),PINK,22,51)
	var title="照着图配点心，先拿哪份都行" if tea else ("记住图案，再把灯藏起来" if step==Step.LOOK else "从左到右，按刚才的顺序点灯")
	if mode==Mode.MISSING:title="看看小兔的托盘，补上缺的点心"
	if writing:title="排好 2 到 5 盏灯，出题考考家人"
	if done:title="谢谢你，下午茶准备好啦！" if tea else "一盏也没漏，花园亮起来啦！"
	u.text(title,499,214,678,50,33,CREAM)
	var slots=5 if writing else target.size()
	for j in slots:
		var x=838+(j-(slots-1)*.5)*121
		if j>=target.size():
			u.panel(x-53,279,106,101,"60547a",24,GOLD if j==target.size() else "ffffff42")
			u.text("+" if j==target.size() else str(j+1),x-50,279,100,101,38,GOLD if j==target.size() else PINK)
			continue
		var item=target[j]
		var served=picked.count(item)>target.slice(0,j).count(item) if tea else j<picked.size()
		# The player compares two sets. Check marks would reveal the missing piece.
		if mode==Mode.MISSING and not done and not message:served=false
		var reveal=tea or served or step==Step.LOOK or writing
		u.panel(x-53,279,106,101,CREAM if reveal else "60547a",24,GOLD if served else "ffffff42")
		if reveal:icon(u,item,x,328,84)
		else:u.text(str(j+1),x-50,279,100,101,41,GOLD if j==picked.size() else PINK)
		if served:
			u.panel(x+21,350,38,38,"296b65",19,CREAM)
			u.text("✓",x+21,350,38,38,24,UI.WHITE)
	var line=message if message else ("第 %d 轮    ·    %d / %d"%[counts[mode],picked.size(),target.size()])
	if writing and not message:line="点选图案或按 A S D    ·    空格藏灯"
	u.text(line,499,394,678,55,24,GOLD if message else PINK)
	if done:
		u.button("再编一组" if mode==Mode.COMPOSE else "再来一轮",468,543,344,advance.bind(g),GOLD,33,90)
		u.button("试试星灯回声" if tea else "试试小兔茶会",468,653,344,turn.bind(g,Mode.LIGHTS if tea else Mode.TEA),UI.WHITE,26,73)
		return
	if step==Step.LOOK:
		u.button("记好了，藏起来",429,563,422,advance.bind(g),GOLD,32,94)
		u.panel(496,681,288,56,NIGHT,25)
		u.text("也可以按空格",496,681,288,56,24,UI.WHITE)
		return
	for i in 3:
		var x=221+303*i
		var suggest=not writing and message and (picked.count(i)<target.count(i) if tea else target[picked.size()]==i)
		u.button("",x-137,532,274,choose.bind(g,i),GOLD if suggest else CREAM,24,227,NAMES[tab][i])
		if suggest:u.text("✦",x-125,543,54,52,39,INK)
		icon(u,i,x,616,139)
		u.panel(x-103,694,58,51,INK,15)
		u.text("ASD"[i],x-103,694,58,51,30,UI.WHITE)
		u.text(NAMES[tab][i],x-31,694,145,51,26,INK)
	if writing:
		u.button("撤回一个",1009,548,201,undo.bind(g),PINK,23,75)
		u.button("藏起来挑战",1009,646,201,advance.bind(g),GOLD,23,88)
	elif not tea:u.button("再看一次",1010,601,198,advance.bind(g),PINK,26,78)
	else:
		u.panel(1006,587,205,109,NIGHT,27)
		u.text("点选图案",1006,595,205,46,24,UI.WHITE)
		u.text("或按 A S D",1006,633,205,50,24,GOLD)
