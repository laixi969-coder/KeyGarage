extends RefCounted

const UI=preload("res://ui.gd")
const Keyboard=preload("res://keyboard.gd")
const Lesson=preload("res://core/lesson.gd")
const Gowns=preload("res://core/gowns.gd")
const Stage=preload("res://palace_stage.gd")
const ROOMS=["build","dress","make","eat","bed","flowers","rabbit"]
const TITLES=["搭城堡","试衣间","公主彩妆","去餐厅","去卧室","小花房","找小兔"]
const LABELS={"dress":"换裙子","hair":"换发型","crown":"换头饰","cheek":"选腮红","lips":"换唇彩","sticker":"贴花钿"}
const TASKS={"dress":["dress","hair","crown"],"make":["cheek","lips","sticker"]}
const FOODS=["松饼","蛋糕","面包"]
const MEALS=["摆好餐桌","尝一口","再吃一口","收拾餐桌"]
const BEDTIME=["换上睡衣","盖好被子","关灯睡觉","起床"]
const PIECES=["左边的塔楼","右边的塔楼","二楼大厅","左边的塔尖","右边的塔尖","星星钟楼","左边的小塔","右边的小塔","挂上小旗"]
const NAVY="463655f7"
const PINK="f6c6da"
const AQUA="bedff5"
const FLOWERS=["粉玫瑰","紫玫瑰","蓝玫瑰"]
const STARS=["palace","gown","jewel","supper","moon","florist","bunny"]
const JOURNEY=["搭好九块城堡","穿上礼服","完成彩妆","吃完晚餐","关灯睡觉","插好三瓶花","陪小兔吃蛋糕"]
var stage
var answers=0
var data
var quiet=false
var group=""
var task=0
var next_value=-1
var gallery=false
var album=preload("res://lookbook.gd").new()
var theatre=preload("res://theatre.gd").new()
var chosen_look={}
var workshop=preload("res://palace_play.gd").new()
var cursor=0
var look=-1
var question={}
var paused_question={}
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
	workshop.active=false
	album.active=false
	if theatre.active:theatre=theatre.get_script().new()
	if not g.p.has("palace"):g.p.palace={}
	data=g.p.palace
	data.merge({"room":"build","built":0,"roof":0,"dress":0,"hair":0,"crown":0,"cheek":0,"lips":0,"sticker":0,"meal":0,"food":0,"sleep":0,"flowers":[],"hops":0})
	g.world.enter("castle",g.p)
	stage=Stage.new()
	stage.festival=g.p.awards.has("ballroom")
	g.world.scenery.add_child(stage)
	g.mode="castle"
	g.keys.fence()
	visit(g,data.room,true)

func available(g):
	return g.clock.left>180 and g.school.available("symbol")

func sleeping():
	return data.room=="bed" and data.sleep==3

func completed():
	match data.room:
		"build":return data.built==PIECES.size()
		"flowers":return data.flowers.size()==3
		"rabbit":return data.hops==Stage.HOPS.size()-1
	return false

func can_play():
	return not workshop.active and not theatre.active and not sleeping() and not completed()

func replay(g):
	if not completed() or cooldown or g.mode!="castle":return
	g.keys.fence()
	g.voice.stop()
	match data.room:
		"build":data.built=0
		"flowers":data.flowers=[]
		"rabbit":data.hops=0
	task=0
	if not paused_question:group=""
	g.lesson.action(g.p,"new."+data.room)
	stage.show_room(g.world,data,data.room)
	g.voice.fx()
	prepare(g)
	g.save()

func roof(g):
	if data.room!="build" or not completed() or cooldown or g.mode!="castle":return
	data.roof=(int(data.roof)+1)%Stage.GARLAND.size()
	stage.show_room(g.world,data,"build")
	g.voice.fx()
	g.draw_ui()
	g.save()

func activity():
	if look>=0:return "换上"+Gowns.SETS[look].name
	match data.room:
		"build":return "城堡搭好啦" if completed() else PIECES[int(data.built)]
		"flowers":return "花桌布置好啦" if completed() else ["左边","中间","右边"][data.flowers.size()]+"放"+FLOWERS[task]
		"rabbit":return "小兔吃蛋糕" if completed() else "找到小兔   %d / %d"%[data.hops,Stage.HOPS.size()-1]
		"bed":return BEDTIME[int(data.sleep)]
		"eat":return MEALS[int(data.meal)]
		_:return LABELS[TASKS[data.room][task]]

func visit(g,room,opening=false):
	if not opening and room==data.room:
		repeat(g)
		return
	if sleeping() and room!="bed":data.sleep=0
	answers=0
	gallery=false
	data.room=room
	task=data.flowers.size()%3 if room=="flowers" else 0
	look=-1
	next_value=-1
	cooldown=0.
	praise=""
	stage.show_room(g.world,data,room)
	g.lesson.action(g.p,"visit."+room)
	g.voice.stop()
	if not sleeping():g.voice.say(TITLES[ROOMS.find(room)])
	prepare(g)
	g.schedule_save()

func prepare(g):
	# Keep the first attempt intact when looking at a finished castle, or
	# changing rooms. A suspended question cannot earn time or place pieces.
	pending_voice=false
	if group and group not in Lesson.groups(g.p):
		group=""
		question={}
		paused_question={}
	if not available(g):
		question={}
		paused_question={}
	elif quiet or not can_play():
		if question:paused_question=question
		question={}
	else:
		if paused_question:
			question=paused_question
			paused_question={}
		if question:
			pending_voice=true
			g.draw_ui()
			return
		age=0.
		first=null
		heard=0
		first_at=0
		if not group or Lesson.baseline(g.p,group)>base:
			group=Lesson.focus_group(g.p)
			base=Lesson.baseline(g.p,group)
		var now=int(Time.get_unix_time_from_system())
		question=g.lesson.choose(g.p,now,[],group)
		if question:
			var forced=g.p.settings.get("guide",0)
			hint=int(forced if forced else question.get("hint",0))
			var attempt=question.get("attempt",{})
			started=int(attempt.get("shown",now))
			if g.p.checkpoint.get("target")==question.target:
				hint=maxi(hint,question.get("hint",0))
			if attempt:
				first=attempt.key
				first_at=int(attempt.at)
				latency=int(attempt.latency)
			pending_voice=true
	g.draw_ui()

func toggle(g):
	if cooldown or not can_play():return
	quiet=not quiet
	# A request waiting for a letter belongs to learning mode only.
	look=-1
	next_value=-1
	g.voice.stop()
	praise=""
	cooldown=0.
	g.voice.say("自由玩" if quiet else "边玩边学")
	prepare(g)

func tick(g,dt):
	if theatre.active:
		theatre.tick(g,dt)
		return
	if workshop.active:
		workshop.tick(dt)
		return
	# The album displays the reminder in place and keeps the child's draft.
	if gallery and g.reminder and not album.active:
		gallery=false
		g.keys.fence()
		g.draw_ui()
	if question and not available(g):
		question={}
		look=-1
		next_value=-1
		g.draw_ui()
		return
	if gallery:
		if album.active and album.slot==1:stage.sway_lamps(album.props,dt)
		return
	stage.advance(dt)
	if cooldown>0:
		cooldown=maxf(0.,cooldown-dt)
		if not cooldown:
			g.lesson.action(g.p,"palace.finish")
			praise=""
			var last_group=group
			prepare(g)
			if question and g.typing.automatic(g,answers,last_group):
				pending_voice=false
		return
	if not question:return
	if g.reminder or g.voice.speaking():return
	if pending_voice:
		pending_voice=false
		repeat(g)
		return
	if not heard:heard=int(Time.get_unix_time_from_system())
	age+=dt
	if age>=g.p.settings.get("wait",6) and hint<2:
		hint=2
		remember_prompt(g)
		g.draw_ui()

func remember_prompt(g):
	# A revealed keyboard is help even when no letter has been pressed yet.
	Lesson.remember(question,hint,first,started,first_at,age)
	g.p.checkpoint=question
	g.schedule_save()

func repeat(g):
	if question:g.voice.say("找一找 "+question.target)

func choose(g,index):
	if cooldown>0:return
	if data.room=="eat":
		data.food=index
		g.schedule_save()
	else:
		look=-1
		task=index
		next_value=-1
	g.draw_ui()
	if question:repeat(g)

func toggle_gallery(g):
	if theatre.active:
		theatre.leave(g)
		return
	if cooldown or data.room!="dress" or g.mode!="castle":return
	if album.active:album.close(g)
	else:gallery=not gallery
	cursor=look if look>=0 else int(data.dress)
	g.keys.fence()
	g.voice.stop()
	g.draw_ui()
	if not gallery and question:repeat(g)

func browse(g,k):
	if theatre.active:
		theatre.key(g,k)
		return
	if album.active:
		album.key(g,k)
		return
	match k:
		KEY_LEFT,KEY_RIGHT:
			cursor=posmod(cursor+(1 if k==KEY_RIGHT else -1),Gowns.SETS.size())
		KEY_UP,KEY_DOWN:
			cursor=(cursor%6) if cursor>=6 else mini(cursor+6,Gowns.SETS.size()-1)
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
			outfit(g,cursor)
			return
		_:return
	g.draw_ui()

func outfit(g,index,style={}):
	if cooldown or data.room!="dress" or g.mode!="castle":return
	gallery=false
	g.keys.fence()
	task=0
	look=index
	chosen_look=style
	next_value=-1
	if question:
		g.draw_ui()
		repeat(g)
	else:perform(g)

func swatch(g,index):
	if cooldown>0:return
	look=-1
	next_value=index
	if question:
		g.draw_ui()
		repeat(g)
	else:perform(g)

func key(g,k):
	if workshop.active:
		workshop.key(g,k)
		return
	if cooldown>0 or completed():return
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
		if not question.has("attempt"):
			remember_prompt(g)
		g.draw_ui()
		repeat(g)
		return
	var solo=first==letter and hint==0
	answers+=1
	g.lesson.action(g.p,"letter."+letter)
	g.lesson.record(g.p,{"skill":"symbol."+letter,"day":g.clock.date,"shown":started,"first_at":first_at,"speech_end":heard,"latency":latency,"target":letter,"first_key":first,"hint":hint,"result":"independent" if solo else "assisted","zone":"castle."+data.room,"id":g.db.id(),"at":now})
	if g.p.checkpoint.get("target","")==letter:g.p.checkpoint={}
	if solo:g.Rewards.earn(g.p,"solo",0)
	question={}
	perform(g)

func collected(g):
	return STARS.filter(func(id):return g.p.awards.has(id)).size()

func next_room(g):
	if cooldown or sleeping() or g.mode!="castle":return
	for i in STARS.size():
		if not g.p.awards.has(STARS[i]):
			visit(g,ROOMS[i])
			return
	visit(g,"build")

func perform(g):
	if question or cooldown>0 or completed():return
	var line="找对啦"
	var before=activity()
	match data.room:
		"build":
			data.built+=1
			if completed():
				line="城堡搭好啦"
				g.Rewards.earn(g.p,"palace")
		"flowers":
			data.flowers.append(task)
			task=(task+1)%3
			if completed():
				line="花桌布置好啦"
				g.Rewards.earn(g.p,"florist")
		"rabbit":
			data.hops+=1
			if completed():
				line="小兔吃蛋糕"
				g.Rewards.earn(g.p,"bunny")
		"dress","make":
			if look>=0:
				var chosen=Gowns.SETS[look]
				data.dress=look
				data.hair=chosen.hair
				data.crown=chosen.crown
				data.merge(chosen_look,true)
				chosen_look={}
				look=-1
			else:
				var field=TASKS[data.room][task]
				var count=Gowns.SETS.size() if field=="dress" else 3
				data[field]=next_value if next_value>=0 else (int(data[field])+1)%count
			next_value=-1
			if not quiet and available(g):task=(task+1)%3
		"eat":
			data.meal=(int(data.meal)+1)%4
			line=["找对啦","摆好餐桌","尝一口","吃饱啦"][data.meal]
		"bed":
			data.sleep=(int(data.sleep)+1)%4
			line=["早上好","换上睡衣","盖好被子","晚安，做个好梦"][data.sleep]
	# Finished activities survive a replay. Free exploration never pays twice.
	if data.room in ["dress","make"] or (data.room=="bed" and data.sleep==3) or (data.room=="eat" and data.meal==3):
		g.Rewards.earn(g.p,STARS[ROOMS.find(data.room)],0)
	if collected(g)==STARS.size():
		g.Rewards.earn(g.p,"ballroom",0)
		stage.festival=true
	g.lesson.action(g.p,"palace."+data.room)
	stage.show_room(g.world,data,data.room,true)
	if not g.reminder:
		g.voice.fx()
		if line!="找对啦" or (available(g) and not quiet):g.voice.say(line)
	praise=before+"  ✓" if line=="找对啦" else line
	cooldown=.36 if quiet and data.room in TASKS else 1.28
	g.schedule_save()
	g.draw_ui()

func gallery_panel(g):
	var u=g.ui
	u.panel(0,0,1280,800,"352240dc",0)
	u.panel(33,23,1214,754,"412d50f5",37,"ffdbeb",7)
	u.text("礼服图册",73,47,245,57,39,"fff0e3",HORIZONTAL_ALIGNMENT_LEFT)
	u.text("共 %d 套   ·   挑一件喜欢的礼服"%Gowns.SETS.size(),340,47,600,57,25,PINK)
	u.button("返回试衣间",1022,46,188,toggle_gallery.bind(g),UI.WHITE,23,60)
	for i in Gowns.SETS.size():
		var chosen=Gowns.SETS[i]
		var row=i/6
		var count=mini(6,Gowns.SETS.size()-row*6)
		var x=640-count*96+(i%6)*192+7
		var y=129+row*261
		var tint="ffdfac" if i==cursor else ("fae2ee" if chosen.side==0 else "e3eeff")
		var tile=u.button(chosen.name,x,y,178,outfit.bind(g,i),tint,22,241)
		for state in ["normal","hover","pressed"]:
			tile.get_theme_stylebox(state).content_margin_top=187
		var cut=AtlasTexture.new()
		cut.atlas=Stage.SHEETS[chosen.sheet]
		cut.region=Gowns.region(chosen)
		cut.filter_clip=true
		var icon=TextureRect.new()
		icon.texture=cut
		icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var width=184.*cut.region.size.x/cut.region.size.y
		u.place(icon,x+89-width*.5,y+8,width,184)
		if i==int(data.dress):
			u.panel(x+7,y+7,49,30,NAVY,13)
			u.text("已穿",x+7,y+7,49,30,15,UI.WHITE)
		if cursor==i:
			u.panel(x+149,y+10,18,18,"944166",9,"fff1bf")
	u.text("← → 选礼服     空格选定     回到试衣间按对字母再穿上" if question else "← → 选礼服     空格穿上",95,665,1090,68,23,UI.WHITE)

func panel(g):
	if theatre.active:
		theatre.panel(g)
		return
	if workshop.active:
		workshop.panel(g)
		return
	if gallery:
		if album.active:album.panel(g)
		else:gallery_panel(g)
		return
	var u=g.ui
	var room=data.room
	var color=AQUA if praise else "ffdfaa"
	u.button("回首页",27,26,148,g.home,UI.WHITE,24,66)
	g.typing.invitation(g)
	if not sleeping() and g.typing.allowed(g):u.button("连打练习",193,26,160,g.typing.open.bind(g),AQUA,23,66)
	if can_play() and not cooldown and available(g):u.button("边玩边学" if quiet else "自由玩",981,26,151,toggle.bind(g),PINK,23,66)
	u.button("Ⅱ",1149,26,99,g.pause_game,NAVY,30,66,"暂停")
	if g.reminder:
		u.panel(407,34,469,59,UI.SUN,19)
		u.text(g.reminder,407,34,469,59,23,UI.INK)
	u.panel(30,158,240,100,NAVY,25)
	u.text(TITLES[ROOMS.find(room)],34,166,232,43,29,PINK)
	u.text(activity(),32,210,236,40,22,UI.WHITE)
	if room in ["build","flowers","rabbit"] and not g.reminder and not cooldown:
		u.button("小兔工坊",414,26,213,workshop.enter.bind(g),"ffdfaa",25,66)
		u.button("花园剧场",645,26,213,theatre.enter.bind(g),PINK,25,66)
	if room=="dress" and not g.reminder:
		u.button("礼服图册",366,26,161,toggle_gallery.bind(g),PINK,23,66)
		u.button("我的搭配",804,26,162,album.enter.bind(g),"ffdfaa",23,66)
		var shown=look if look>=0 else int(data.dress)
		u.panel(539,26,253,66,NAVY,24)
		u.text(("待换  " if look>=0 else "")+Gowns.SETS[shown].name+"   %d/%d"%[shown+1,Gowns.SETS.size()],539,26,253,66,21,UI.WHITE)
	if room in TASKS:
		var field=TASKS[room][task]
		for j in 3:
			u.button(LABELS[TASKS[room][j]],30,278+j*82,240,choose.bind(g,j),color if task==j else NAVY,24,66)
		if field=="dress":
			var current=look if look>=0 else int(data.dress)
			u.button("上一套",30,552,113,outfit.bind(g,posmod(current-1,Gowns.SETS.size())),UI.WHITE,22,68)
			u.button("下一套",155,552,115,outfit.bind(g,(current+1)%Gowns.SETS.size()),PINK,22,68)
		else:
			var palette={"hair":Stage.HAIR,"crown":["f0cd99","e598b6","c4a7de"],"cheek":["ffefe7","e68880","c57896"],"lips":Stage.TINT,"sticker":["ffefe7","f0cd99","f7c5db"]}[field]
			u.panel(30,538,240,102,NAVY,21)
			for i in 3:
				var glyph="✓" if i==(next_value if next_value>=0 else data[field]) else ""
				if field=="sticker":glyph=["清","★","✿"][i]+glyph
				elif field=="cheek" and i==0:glyph="清"+glyph
				u.button(glyph,44+i*73,556,64,swatch.bind(g,i),palette[i],20,63)
	elif room=="build":
		u.panel(30,278,240,89,NAVY,21)
		u.text("搭好了  %d / %d"%[data.built,PIECES.size()],35,285,230,38,21)
		for i in PIECES.size():u.panel(49+i*23,332,18,16,AQUA if i<data.built else "67577c",6)
	elif room=="flowers" and not completed():
		for i in 3:
			var prefix="✓  " if task==i else ""
			u.button(prefix+FLOWERS[i],30,277+i*84,240,choose.bind(g,i),Stage.PARTY[i],24,66)
	elif room=="rabbit" and question:
		var slot=Stage.HOPS[int(data.hops)]
		var letters=group if group.length()==3 else question.target
		for i in 3:
			var x=370+i*218
			var found=i==slot
			var letter=letters[posmod(letters.find(question.target)+i-slot,letters.length())] if found or letters.length()>1 else "✦"
			u.panel(x,580,94,82,"ffdfaa" if found else NAVY,28)
			u.text(letter,x,580,94,82,43,UI.INK if found else UI.WHITE)
	elif room=="eat" and data.meal==0:
		for i in 3:u.button(FOODS[i],30,277+i*84,240,choose.bind(g,i),color if i==data.food else NAVY,24,66)
	if not sleeping() and not cooldown:
		var count=collected(g)
		var next=STARS.size()
		for i in STARS.size():
			if not g.p.awards.has(STARS[i]):
				next=i
				break
		# The festival badge survives a rebuild, but the lights need all nine pieces.
		var festival_ready=stage.festival and data.built==PIECES.size()
		var goal=JOURNEY[next] if next<STARS.size() else ("星光灯会" if festival_ready else "继续搭城堡")
		if room=="build":
			u.panel(30,388,240,98,NAVY,18)
			u.text("星光收集    %d / 7"%count,30,390,240,40,22,UI.SUN)
			u.text(goal,30,431,240,45,23,UI.WHITE)
		if next<STARS.size() and ROOMS[next]!=room:
			u.button("%d/7   %s  ▶"%[count,TITLES[next]],30,504 if room=="build" else 98,240,next_room.bind(g),AQUA,21,53)
		elif stage.festival and room!="build":
			u.button("7/7   去看灯会  ▶" if festival_ready else "7/7   继续搭城堡  ▶",30,98,240,next_room.bind(g),AQUA,21,53)
		elif room!="build":
			u.panel(30,103,240,47,NAVY,17)
			u.text("星光    %d / 7"%count,30,103,240,47,21,UI.SUN)
	if completed() and not cooldown:
		var titles={"build":["城堡完工","再搭一座"],"flowers":["花艺小能手","再插一桌花"],"rabbit":["小兔好朋友","再找一次"]}[room]
		u.panel(946,158,304,288 if room=="build" else 195,NAVY,27,PINK,6)
		u.text("★  "+titles[0]+"  ★",951,169,294,58,28,UI.SUN)
		u.button(titles[1],968,243,260,replay.bind(g),PINK,28,78)
		if room=="build":u.button("换屋顶颜色",968,345,260,roof.bind(g),AQUA,23,70)
	elif question:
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
		u.button(TITLES[i],28+i*176,699,166,visit.bind(g,ROOMS[i]),PINK if ROOMS[i]==room else NAVY,23,74)
