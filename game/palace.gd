extends RefCounted

const UI=preload("res://ui.gd")
const Keyboard=preload("res://keyboard.gd")
const Lesson=preload("res://core/lesson.gd")
const Stage=preload("res://palace_stage.gd")
const ROOMS=["build","dress","make","eat","bed"]
const TITLES=["搭城堡","试衣间","公主彩妆","去餐厅","去卧室"]
const LABELS={"dress":"换裙子","hair":"换发型","crown":"换头饰","cheek":"选腮红","lips":"换唇彩","sticker":"贴花钿"}
const TASKS={"dress":["dress","hair","crown"],"make":["cheek","lips","sticker"]}
const FOODS=["松饼","蛋糕","面包"]
const MEALS=["摆好餐桌","尝一口","再吃一口","收拾餐桌"]
const BEDTIME=["换上睡衣","盖好被子","关灯睡觉","起床"]
const PIECES=["左边的塔楼","右边的塔楼","二楼大厅","左边的塔尖","右边的塔尖","星星钟楼","左边的小塔","右边的小塔","挂上小旗"]
const NAVY="463655f7"
const PINK="f6c6da"
const AQUA="bedff5"
var stage
var data
var quiet=false
var group=""
var task=0
var next_value=-1
var look=""
var question={}
var hint=0
var age=0.
var first=null
var latency=0
var started=0
var first_at=0
var heard=0
var cooldown=0.
var praise=""
var pending_voice=false
var base=0

func open(g):
	if not g.p.has("palace"):g.p.palace={}
	data=g.p.palace
	data.merge({"room":"build","built":0,"roof":0,"dress":0,"hair":0,"crown":0,"cheek":0,"lips":0,"sticker":0,"meal":0,"food":0,"sleep":0})
	g.world.enter("castle")
	stage=Stage.new()
	g.world.scenery.add_child(stage)
	question={}
	g.mode="castle"
	g.keys.fence()
	visit(g,data.room)

func available(g):
	return g.clock.left>180 and g.school.available("symbol")

func sleeping():
	return data.room=="bed" and data.sleep==3

func activity():
	if look:return "换上"+look
	match data.room:
		"build":return PIECES[int(data.built)] if data.built<9 else "换屋顶颜色"
		"bed":return BEDTIME[int(data.sleep)]
		"eat":return MEALS[int(data.meal)]
		_:return LABELS[TASKS[data.room][task]]

func visit(g,room):
	if room==data.room and question:
		repeat(g)
		return
	if sleeping() and room!="bed":data.sleep=0
	data.room=room
	task=0
	look=""
	next_value=-1
	cooldown=0.
	praise=""
	stage.show_room(g.world,data,room)
	g.lesson.action(g.p,"visit."+room)
	g.voice.stop()
	if not sleeping():g.voice.say(TITLES[ROOMS.find(room)])
	# Changing rooms keeps the first attempt on the current question.
	if question and not sleeping() and available(g):
		pending_voice=true
		g.draw_ui()
	else:prepare(g)
	g.schedule_save()

func prepare(g):
	age=0.
	first=null
	heard=0
	first_at=0
	question={}
	if not quiet and available(g) and not sleeping():
		if not group:
			group=Lesson.focus_group(g.p)
			base=Lesson.baseline(g.p,group)
		var now=int(Time.get_unix_time_from_system())
		question=g.lesson.choose(g.p,now,[],group)
		if question:
			var forced=g.p.settings.get("guide",0)
			hint=int(forced if forced else question.get("hint",0))
			started=now
			pending_voice=true
	g.draw_ui()

func toggle(g):
	quiet=not quiet
	g.voice.stop()
	praise=""
	cooldown=0.
	g.voice.say("自由玩" if quiet else "边玩边学")
	prepare(g)

func tick(g,dt):
	stage.advance(dt)
	if question and not available(g):
		question={}
		g.draw_ui()
		return
	if cooldown>0:
		cooldown=maxf(0.,cooldown-dt)
		if not cooldown:
			g.lesson.action(g.p,"palace.finish")
			praise=""
			prepare(g)
		return
	if not question:return
	age+=dt
	if pending_voice and not g.voice.speaking() and not g.reminder:
		pending_voice=false
		repeat(g)
	if not pending_voice and not g.voice.speaking() and not heard:heard=int(Time.get_unix_time_from_system())
	if age>=g.p.settings.get("wait",6) and hint<2:
		hint=2
		g.draw_ui()

func repeat(g):
	if question:g.voice.say("找一找 "+question.target)

func choose(g,index):
	if cooldown>0:return
	if data.room=="eat":
		data.food=index
		g.schedule_save()
	else:
		look=""
		task=index
		next_value=-1
	g.draw_ui()
	if question:repeat(g)
	elif data.room!="eat":perform(g)

func outfit(g,label):
	if cooldown or data.room!="dress":return
	look=label
	next_value=-1
	if question:
		g.draw_ui()
		repeat(g)
	else:perform(g)

func swatch(g,index):
	if cooldown>0:return
	look=""
	next_value=index
	if question:
		g.draw_ui()
		repeat(g)
	else:perform(g)

func key(g,k):
	if cooldown>0:return
	if not question:
		if k==KEY_SPACE:perform(g)
		return
	if k<KEY_A or k>KEY_Z or not available(g):return
	var letter=String.chr(k)
	var now=int(Time.get_unix_time_from_system())
	if first==null:
		first=letter
		latency=int(age*1000)
		first_at=now
	if letter!=question.target:
		hint=maxi(2,hint)
		g.draw_ui()
		repeat(g)
		return
	var solo=first==letter and hint==0
	g.lesson.action(g.p,"letter."+letter)
	g.lesson.record(g.p,{"skill":"symbol."+letter,"day":g.clock.date,"shown":started,"first_at":first_at,"speech_end":heard,"latency":latency,"target":letter,"first_key":first,"hint":hint,"result":"independent" if solo else "assisted","zone":"castle."+data.room,"id":g.db.id(),"at":now})
	if g.p.checkpoint.get("target","")==letter:g.p.checkpoint={}
	if solo:g.Rewards.earn(g.p,"solo",0)
	question={}
	perform(g)

func perform(g):
	if question or cooldown>0:return
	var line="找对啦"
	var before=activity()
	match data.room:
		"build":
			if data.built<9:
				data.built+=1
				if data.built==9:
					line="城堡搭好啦"
					g.Rewards.earn(g.p,"palace")
			else:data.roof=(int(data.roof)+1)%3
		"dress","make":
			if look:
				var snow=look=="冰雪公主"
				data.dress=2 if snow else 0
				data.hair=data.dress
				data.crown=0 if snow else 1
				data.sticker=1 if snow else 0
				look=""
			else:
				var field=TASKS[data.room][task]
				data[field]=next_value if next_value>=0 else (int(data[field])+1)%3
			next_value=-1
			task=(task+1)%3
		"eat":
			data.meal=(int(data.meal)+1)%4
			line=["找对啦","摆好餐桌","尝一口","吃饱啦"][data.meal]
		"bed":
			data.sleep=(int(data.sleep)+1)%4
			line=["早上好","换上睡衣","盖好被子","晚安，做个好梦"][data.sleep]
	g.lesson.action(g.p,"palace."+data.room)
	stage.show_room(g.world,data,data.room,true)
	if not g.reminder:
		g.voice.fx()
		if line!="找对啦" or (available(g) and not quiet):g.voice.say(line)
	praise=before+"  ✓" if line=="找对啦" else line
	cooldown=1.28
	g.schedule_save()
	g.draw_ui()

func panel(g):
	var u=g.ui
	var room=data.room
	var color=AQUA if praise else "ffdfaa"
	u.button("回首页",27,26,148,g.home,UI.WHITE,24,66)
	g.typing.invitation(g)
	if not sleeping() and g.typing.allowed(g):u.button("连打练习",193,26,160,g.typing.open.bind(g),AQUA,23,66)
	if not sleeping() and available(g):u.button("边玩边学" if quiet else "自由玩",981,26,151,toggle.bind(g),PINK,23,66)
	u.button("Ⅱ",1149,26,99,g.pause_game,NAVY,30,66,"暂停")
	if g.reminder:
		u.panel(407,34,469,59,UI.SUN,19)
		u.text(g.reminder,407,34,469,59,23,UI.INK)
	u.panel(30,158,240,100,NAVY,25)
	u.text(TITLES[ROOMS.find(room)],34,166,232,43,29,PINK)
	u.text(activity(),32,210,236,40,22,UI.WHITE)
	if room=="dress" and not g.reminder:
		for i in 2:
			var label=["玫瑰公主","冰雪公主"][i]
			u.button(("✓  " if look==label else "")+label,378+i*351,26,174,outfit.bind(g,label),[PINK,AQUA][i],24,66)
	if room in TASKS:
		var field=TASKS[room][task]
		for j in 3:
			u.button(LABELS[TASKS[room][j]],30,278+j*82,240,choose.bind(g,j),color if task==j else NAVY,24,66)
		var palette={"dress":Stage.PARTY,"hair":Stage.HAIR,"crown":["f0cd99","e598b6","c4a7de"],"cheek":["ffefe7","e68880","c57896"],"lips":Stage.TINT,"sticker":["ffefe7","f0cd99","f7c5db"]}[field]
		u.panel(30,538,240,102,NAVY,21)
		for i in 3:
			var glyph="✓" if i==(next_value if next_value>=0 else data[field]) else ""
			if field=="sticker":glyph=["清","★","✿"][i]+glyph
			elif field=="cheek" and i==0:glyph="清"+glyph
			u.button(glyph,44+i*73,556,64,swatch.bind(g,i),palette[i],20,63)
	elif room=="build":
		u.panel(30,278,240,89,NAVY,21)
		u.text("搭好了  %d / 9"%data.built,35,285,230,38,21)
		for i in 9:u.panel(49+i*23,332,18,16,AQUA if i<data.built else "67577c",6)
	elif room=="eat" and data.meal==0:
		for i in 3:u.button(FOODS[i],30,277+i*84,240,choose.bind(g,i),color if i==data.food else NAVY,24,66)
	if question:
		var show=hint>=2
		var height=[228,285,335,376][hint]
		u.panel(946,158,303,height,NAVY,28,color,7)
		u.button("",962,179,115,repeat.bind(g),color,24,116)
		u.text(question.target,962,176,115,115,75,UI.INK)
		u.text("再试试" if first!=null else "找一找",1082,188,148,49,29,color)
		u.text("点字母重听",1083,240,147,38,19,PINK)
		for j in group.length():
			var x=1097-group.length()*32+j*64
			var k=group[j]
			var count=Lesson.finds(g.p,k)-base
			u.panel(x,310,56,57,color if k==question.target else "67577c",13)
			var ink=UI.INK if k==question.target else UI.WHITE
			u.text(k,x,309,56,42,26,ink)
			for dot in 3:u.panel(x+9+14*dot,352,10,7,ink if dot<count else "00000046",3)
		if show:
			u.letter_keys(question.target,966,389)
		if hint in [1,3]:
			for i in Keyboard.GROUPS.size():
				if question.target in Keyboard.GROUPS[i]:
					var hand="左边" if i<5 else "右边"
					u.text(Keyboard.FINGERS[i] if show else hand,958,474 if show else 380,279,41,23,AQUA)
					break
	elif praise:
		u.panel(946,170,304,83,NAVY,22)
		u.text(praise,948,171,300,81,25,AQUA)
	else:
		u.button(activity()+"  ▶",957,179,288,perform.bind(g),color,26,84)
		u.panel(1010,274,183,46,NAVY,20)
		u.text("空 格 键",1010,274,183,46,20,UI.WHITE)
	for i in ROOMS.size():
		u.button(TITLES[i],30+i*246,699,232,visit.bind(g,ROOMS[i]),PINK if ROOMS[i]==room else NAVY,25,74)
