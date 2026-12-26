extends RefCounted
const Plan=preload("res://core/plan.gd")
const CHOICES=["字母车牌","大小写","基准键","十指练习","听音找键","英语单词","拼音加油","汉字车站","小电脑","松开按键","变形口令","复习车队"]
const TYPES=["symbol","case","home","finger","sound","word","pinyin","han","computer","release","assembly","review"]
const LETTERS="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const WORDS=preload("res://core/vocabulary.gd").WORDS
const MEANINGS=["汽车","公共汽车","红色","太阳","星星","面包车","地图","出发","停","蓝色","树","道路","自行车","车轮","钥匙","山丘","月亮","小船","喷气机","雨","快","转弯","灯","绿色","桥","机器人"]
const PINYIN=preload("res://core/vocabulary.gd").PINYIN
const HAN=["车","马","路","山","云","桥","树","河","灯","飞","风","雨","天","水","木","门","花","星","月","船","红","蓝","跑","火","人","手"]
const TONES=["chē","mǎ","lù","shān","yún","qiáo","shù","hé","dēng","fēi","fēng","yǔ","tiān","shuǐ","mù","mén","huā","xīng","yuè","chuán","hóng","lán","pǎo","huǒ","rén","shǒu"]
var releasing=false
var sound_id=0
var sound_wait=0.
var book_page=0
var han_draft=""
const LABELS={"coast":"环岛车手","loop":"环道飞人","release":"轻轻松开","review":"复习车队","assembly":"机械口令","lamp":"点灯贴纸","wheel":"装轮达人","first_wall":"撞墙轮毂","solo":"独立寻键","lap":"风速车手","park":"泊车能手","robot":"机械伙伴","jump":"飞跃车手","startrack":"赛道之星","starcity":"城市之星","starstunt":"飞行之星","han":"汉字车站","computer":"小电脑","first_word":"单词车手","first_py":"拼音加油","home":"基准键","case":"大小写","finger":"十指练习","sound":"听音找键","symbol":"字母车牌","plan":"小任务"}
var g
var u
var sequence=""
var pos=0
var kind=""
var page=0
var index=0
var entry
var desk=0
var mission={}

func setup(game):
	g=game
	u=g.ui

func accepting():
	return g.clock.left>180 and not g.p.settings.get("no_class",false)

func rest_menu():
	if accepting():return false
	u.panel(292,220,696,335,u.NAVY,30)
	u.text("练习先歇一歇",300,267,680,65,36,u.SUN)
	u.text("回车库再玩一会儿吧",300,333,680,56,26)
	u.button("返回" if g.mode in ["letters","library"] else "回车库",505,420,270,g.open_garage,u.SUN)
	return true

func open():
	if not accepting():
		if g.mode in ["letters","library"]:g.open_garage()
		return
	g.note=""
	g.show_mode("school","选一个小游戏")

func available(skill):
	return not g.p.settings.get("no_class",false) and skill not in g.p.settings.get("hidden",[]) and (skill!="assembly" or g.garage.allowed("base"))

func menu():
	if rest_menu():return
	u.panel(80,137,1120,525,"071d36ee",34,"89accc")
	for i in CHOICES.size():
		if not available(TYPES[i]):continue
		var x=114+i%4*267
		var y=168+int(i/4)*158
		var mark=["A B C","a ↔ A","F   J","ASDF","♪","CAR","chē","车","▣","↓  ↑","K 7","★"][i]
		u.button("",x,y,248,choose.bind(i),"1e4060",29,138,CHOICES[i])
		u.text(mark,x,y+10,248,61,34,[u.SUN,u.SKY,"a7efa4","ffc495"][i%4])
		u.text(CHOICES[i],x,y+70,248,53,25)
	u.button("回车库",46,690,176,g.open_garage,u.WHITE)
	u.button("首周  ·  第 %d 站"%(int(g.p.get("week",0))%7+1),472,686,336,weekly,u.SUN,26,72,"首周小任务")
	if can_resume():u.button("接着玩",975,685,273,resume_course,u.SUN)

func weekly():
	if not accepting():return
	mission=g.lesson.week[int(g.p.get("week",0))%7]
	var z=mission.zone if g.garage.allowed(mission.zone) else "garage"
	g.world.enter(z,g.p)
	if mission.day==7:
		kind="week"
		g.show_mode("choose_week",mission.say)
	else:
		start("week","".join(mission.keys))

func choice_wall():
	if rest_menu():return
	var seen=mission.keys.filter(func(k):return g.p.skills.has("symbol."+k))
	if not seen:seen=["A"]
	for i in seen.size():
		var k=seen[i]
		u.button(k,640-68*seen.size()+136*i,505,117,start.bind("week",k),u.SUN,46,112,k)
	u.button("回车库",46,690,176,g.open_garage,u.WHITE)

func choose(i):
	if not accepting() or not available(TYPES[i]):return
	kind=TYPES[i]
	if kind in ["word","pinyin"] and g.p.get("course",{}).get("kind")==kind and can_resume():
		resume_course()
		return
	index=int(g.p.get(kind+"_index",0))%(WORDS.size() if i==5 else HAN.size())
	match i:
		0,1,4:
			kind=["symbol","case","","","sound"][i]
			g.show_mode("letters","选个字母")
		2:start("home","FJ")
		3:start("finger",["ASDF","JKL","FJ","GHTY","QWERTY","UIOP","ZXCVB","NM"][int(g.p.get("finger_index",0))%8])
		5:start("word",WORDS[index])
		6:start("pinyin",PINYIN[index])
		7:open_han()
		8:
			desk=0
			g.show_mode("computer","双击文件夹")

		9:start("release","FJ")
		10:
			g.world.enter("base",g.p)
			start("assembly","ASDFJ")
		11:
			var due=g.lesson.review_keys(g.p,int(Time.get_unix_time_from_system()))
			if not due:
				var pool=g.p.settings.get("letters","")
				due=[pool[0] if pool else "F"]
			start("review","".join(due))

func open_han():
	han_draft=""
	g.show_mode("han","输入这个汉字")

func library():
	if not accepting():return
	book_page=int(index/8)
	g.show_mode("library","选一张卡片")

func book():
	if rest_menu():return
	var en=kind=="word"
	var total=WORDS.size() if en else HAN.size()
	u.panel(88,141,1104,510,"0a203ef5",30)
	for j in mini(8,total-8*book_page):
		var i=book_page*8+j
		var x=122+j%4*265
		var y=179+int(j/4)*222
		var label=WORDS[i] if en else HAN[i]
		u.button("",x,y,239,card.bind(i),"214566",25,194,label if not en else MEANINGS[i])
		u.text(label,x,y+24,239,73,38,u.SUN)
		u.text(MEANINGS[i] if en else TONES[i],x,y+103,239,60,27)
	u.button("返回",45,682,181,open,u.WHITE)
	if book_page>0:u.button("上一页",401,682,197,turn.bind(-1),u.WHITE)
	if book_page*8+8<total:u.button("下一页",686,682,197,turn.bind(1),u.SKY)

func turn(amount):
	book_page+=amount
	g.draw_ui()

func card(i):
	if not accepting():return
	index=i
	if kind=="han":open_han()
	else:start(kind,WORDS[index] if kind=="word" else PINYIN[index])

func letters():
	if rest_menu():return
	u.panel(109,148,1060,489,"0a203ef5",32)
	for i in 26:
		var k=LETTERS[i]
		u.button(k,147+i%9*110,189+int(i/9)*144,98,start.bind(kind,k),u.WHITE,36,105,k)
	u.button("返回",54,689,168,open,u.SKY)
	if kind=="sound":u.button("听音挑战",957,680,277,random_sound,u.SUN)

func random_sound():
	start("sound",LETTERS[randi()%26])

func listen():
	sound_wait=0.
	sound_id=g.voice.listen(g.target)
	if not sound_id:g.show_mode("sound_fallback","看字母也能练")

func heard():
	return sound_id>0 and g.voice.finished==sound_id and g.voice.canceled!=sound_id

func waiting_for_sound(dt):
	if heard():return false
	sound_wait+=dt
	if g.voice.canceled==sound_id or sound_wait>=6.0:
		g.voice.stop()
		g.show_mode("sound_fallback","看字母也能练")
	return true

func sound_fallback():
	if rest_menu():return
	u.panel(215,206,850,367,u.NAVY,32)
	u.text("这次没有完整听到字母",240,248,800,68,34,u.SUN)
	var visual=available("symbol")
	u.text("可以看着字母找键，这次不计听音成绩。" if visual else "这次不计听音成绩，先回车库吧。",240,324,800,57,23)
	u.button("回车库",298 if visual else 505,423,269,g.open_garage,u.WHITE)
	if visual:u.button("看字母练习",619,423,353,start.bind("symbol",g.target),u.SUN)

func can_resume():
	var c=g.p.get("course",{})
	if not c or not accepting() or not available(c.kind):return false
	if c.kind!="plan":return true
	var item=Plan.current(g.p)
	return item and item.targets[int(item.progress)]==c.sequence

func do_plan(saved={}):
	var item=Plan.current(g.p)
	if not item or not accepting() or not available("plan"):return
	mission=item
	g.world.enter(item.zone,g.p)
	start("plan",item.targets[int(item.progress)],0,saved)

func resume_course():
	if not can_resume():return
	var c=g.p.course
	if c.kind=="assembly":
		g.world.enter("base",g.p)
		g.world.car.destination=g.world.car.STOPS[int(c.pos)]
		g.world.car.pose(g.world.car.destination)
	if c.kind=="week":
		mission=g.lesson.week[int(g.p.get("week",0))%7]
		g.world.enter(mission.zone if g.garage.allowed(mission.zone) else "garage",g.p)
	elif c.kind=="plan":
		do_plan(c)
		return
	index=c.index
	start(c.kind,c.sequence,int(c.pos),c)

func start(skill,letters_text,offset=0,saved={}):
	if not accepting() or not available(skill):return
	# Choosing the unfinished exercise again is the same action as “接着玩”.
	var pending=g.p.get("course",{})
	if not saved and pending.get("kind")==skill and pending.sequence==letters_text and can_resume():
		resume_course()
		return
	kind=skill
	sequence=letters_text
	pos=offset
	advance(saved)

func advance(saved={}):
	releasing=false
	var k=sequence[pos]
	if kind=="sound" and not g.voice.can_listen(k):
		g.target=k
		sound_id=0
		g.show_mode("sound_fallback","看字母也能练")
		return
	var id=("symbol" if kind in ["week","plan","review","assembly"] else kind)+"."+k
	if kind in ["word","pinyin"]:id=kind+"."+sequence+"."+str(pos)
	g.p.course={"kind":kind,"sequence":sequence,"pos":pos,"index":index}
	g.target=k
	g.hint=0 if kind in ["case","sound","plan","symbol"] else maxi(0,g.p.skills.get(id,{}).get("last_hint",4)-1)
	if kind=="symbol" and g.p.checkpoint.get("target")==k and not saved.has("attempt"):
		saved=g.p.checkpoint
	if kind=="week":
		var last=g.p.skills.get(id,{}).get("last_hint",4)
		g.hint=mini(g.lesson.HINTS[mission.assist],maxi(0,last-1))
		if g.world.zone=="blocks":
			g.world.target.text=k
			g.world.target.show()
	if kind=="review":g.hint=maxi(0,g.p.skills.get(id,{}).get("last_hint",1)-1)
	if kind!="sound" and g.p.settings.get("guide",0)>0:g.hint=int(g.p.settings.guide)
	g.reset_prompt(saved)
	if saved.has("attempt"):g.p.course.attempt=saved.attempt
	g.p.course.hint=g.hint
	g.save()
	var line="找一找 "+k
	if kind=="week":line=mission.say
	elif kind=="case":line="匹配小写 "+k.to_lower()
	elif kind=="home":line="摸摸 "+k+" 键的凸点"
	elif kind=="word":line="拼出 "+sequence
	elif kind=="pinyin":line="拼出「"+HAN[index]+"」"
	elif kind=="sound":line="听音找键"
	elif kind=="release":line="按住 "+k+" 键"
	elif kind=="assembly":line="按 "+k+" 变形"
	elif kind=="review":line="找一找 "+k
	g.show_mode("course",line)
	if kind=="week" and g.hint<=1: g.voice.say("找一找 "+k)
	if kind=="word":g.voice.say(sequence.to_lower(),true)
	elif kind=="sound" and not g.info:listen()

func course():
	if kind=="assembly":
		u.panel(47,185,168,183,u.NAVY,25)
		u.text(g.target,47,192,168,109,65,u.SUN)
		u.text("%d / 5"%(pos+1),47,296,168,51,24)
		if g.hint>0:g.board()
		u.button("回车库",38,423,193,g.open_garage,u.WHITE)
		u.button("提示",869,423,167,g.help,u.WHITE)
		u.button("跳过",1054,423,181,record.bind("skip"),u.SKY)
		return
	var shown=g.target.to_lower() if kind=="case" else g.target
	if kind=="sound" and g.hint<2:shown="?"
	if kind=="week" and g.world.zone=="blocks":
		if g.hint>0:g.board()
		u.button("回车库",38,423,193,g.open_garage,u.WHITE)
		u.button("提示",869,423,167,g.help,u.WHITE)
		u.button("跳过",1054,423,181,record.bind("skip"),u.SKY)
		return
	u.panel(472,150,336,154,"09203eeb",28,"b9e4ed")
	if kind in ["word","pinyin"]:
		if accepting():u.button("选卡片",866,163,187,library,u.SKY,24)
		var title=sequence+"  "+MEANINGS[index] if kind=="word" else TONES[index]+"  "+HAN[index]
		u.text(title,475,153,330,54,31)
		u.text(sequence.substr(0,pos)+"  [ "+shown+" ]",477,204,326,86,43,u.SUN)
	elif kind=="release" and releasing:u.text("↑   "+shown,473,151,334,147,65,u.SKY)
	else:u.text(shown,473,151,334,147,82,u.SUN)
	if g.hint>0:g.board()
	u.button("回车库",38,423,193,g.open_garage,u.WHITE)
	u.button("提示",869,423,167,g.help,u.WHITE)
	u.button("跳过",1054,423,181,record.bind("skip"),u.SKY)

func key(letter):
	if g.mode!="course" or releasing or (kind=="sound" and not heard()):return
	if g.first==null:g.first=letter;g.reaction=g.timer;g.first_at=int(Time.get_unix_time_from_system())
	if letter!=g.target:
		g.wrong+=1
		g.hint=3 if g.wrong>=2 else mini(3,g.hint+1)
		g.remember_prompt()
		g.draw_ui()
		return
	if kind=="release":
		releasing=true
		g.show_mode("course","松开 "+letter+" 键")
		return
	record("independent" if not g.hint else "assisted")

func release_key(code):
	if kind=="release" and releasing and code==g.target.unicode_at(0):
		releasing=false
		record("independent" if not g.hint else "assisted")

func record(result):
	if g.mode!="course" or (kind=="sound" and result!="skip" and not heard()):return
	var key_id=("symbol" if kind in ["week","plan","review","assembly"] else kind)+"."+g.target
	if kind in ["word","pinyin"]:key_id=kind+"."+sequence+"."+str(pos)
	g.lesson.record(g.p,{"skill":key_id,"target":g.target,"first_key":g.first,"day":g.clock.date,"hint":g.hint,"latency":int(1000*g.reaction),"result":result,"shown":g.shown_at,"speech_end":g.speech_end,"first_at":g.first_at,"zone":g.world.zone,"id":g.db.id(),"at":int(Time.get_unix_time_from_system())})
	if kind=="plan":
		if result=="skip":
			mission.skips=mission.get("skips",0)+1
			mission.skipped_on=g.clock.date
		else:
			mission.progress+=1
			mission.erase("skipped_on")
	if result!="skip":
		if kind=="symbol" and g.p.checkpoint.get("target")==g.target:g.p.checkpoint={}
		g.world.car.lamp(true)
		g.voice.fx()
		pos+=1
		if kind=="assembly":
			g.world.car.destination=g.world.car.STOPS[pos]
			if not g.p.has("actions"):g.p.actions=[]
			var code=g.target.unicode_at(0)
			if code in [KEY_A,KEY_S,KEY_D] and code not in g.p.actions:g.p.actions.append(code)
		if pos<sequence.length():
			advance()
			return
		if kind=="week":
			g.p.week=g.p.get("week",0)+1
			g.Rewards.earn(g.p,"week."+mission.reward)
			if mission.day==4:g.world.car.lift=true
			if mission.day==6:
				if not g.p.has("actions"):g.p.actions=[]
				for code in [KEY_A,KEY_S,KEY_D]:
					if not g.p.actions.has(code):g.p.actions.append(code)
		if kind in ["word","pinyin"]:g.p[kind+"_index"]=index+1
		if kind=="finger":g.p.finger_index=g.p.get("finger_index",0)+1
		if kind=="word":g.Rewards.earn(g.p,"first_word",0)
		if kind=="pinyin":g.Rewards.earn(g.p,"first_py",0)
		if kind!="week":g.Rewards.earn(g.p,kind+"."+sequence if kind in ["word","pinyin","symbol","plan"] else kind)
		if sequence not in g.p.album:g.p.album.append(sequence)
		if result=="independent":g.Rewards.earn(g.p,"solo",0)
	g.p.erase("course")
	g.save()
	if result=="skip":g.open_garage()
	elif kind=="assembly":
		g.show_mode("robot","看它变身")
	elif kind=="week" and mission.day==6 and g.garage.allowed("base"):
		g.garage.select("base")
		g.garage.robot("auto")
	elif kind in ["plan","week"] and g.world.zone=="blocks":
		g.world.target.hide()
		g.world.auto_run=true
		g.show_mode("drive","出发啦")
	elif kind=="plan" and g.world.zone in ["track","city"]:
		g.garage.select(g.world.zone)
		g.garage.drive.nitro=1.1
	else:
		if g.world.zone!="garage":g.world.enter("garage",g.p)
		g.world.car.spin=20
		g.world.car.lift=true
		g.note="已收藏 "+sequence
		g.show_mode("garage","点亮摩托啦" if g.world.car.biking else "点亮跑车啦")

func han():
	u.panel(288,159,704,450,"112645f8",30)
	u.text(HAN[index],353,179,580,131,77,u.SUN)
	u.text(TONES[index]+"    "+PINYIN[index].to_lower(),355,304,577,55,31)
	entry=u.field("用中文输入法选字",417,379,447)
	entry.max_length=8
	entry.text=han_draft
	entry.text_changed.connect(func(t):han_draft=t)
	if accepting():u.button("选卡片",1022,245,186,library,u.SKY)
	entry.grab_focus()
	u.button("送到车站",459,474,366,submit_han,u.SUN)
	u.button("回车库",44,676,175,g.open_garage,u.WHITE)

func submit_han():
	if entry.text.strip_edges()!=HAN[index]:
		g.voice.say("再选一选")
		return
	g.Rewards.earn(g.p,"han")
	g.p.han_index=index+1
	if HAN[index] not in g.p.album:g.p.album.append(HAN[index])
	g.note=HAN[index]+" 到站啦"
	g.save()
	g.open_garage()

func work_title():
	var c=g.world.car
	return "疾风 07" if c.biking else ("闪电 07" if c.rally else "彗星 07")

func computer():
	u.panel(225,159,830,461,"175577",24,"81ccd8")
	u.panel(245,179,789,54,u.NAVY,15)
	u.text("我的小电脑",378,177,524,58,23)
	if desk==0:
		u.panel(522,331,90,53,u.SUN,9)
		u.panel(522,350,235,149,"ffe088",15)
		u.text("打开作品" if g.p.has("work") else "车库",522,363,235,109,30,u.INK)
	else:
		var c=g.world.car
		u.text(work_title(),401,269,478,76,39)
		u.panel(485,354,310,62,c.active_paint().albedo_color,19)
		u.text(c.model_name(),485,354,310,62,26,u.WHITE)
		if g.p.has("work"):
			u.text("上次保存   "+g.p.work,421,530,403,51,21)
			var saved=g.p.get("work_paint",0)
			var tint="0badcf" if g.p.work=="闪电 07" and saved==0 else c.COLORS[int(saved)]
			u.panel(783,540,32,32,tint,16,u.WHITE)
		u.button("保存",485,454,310,save_item,u.SUN)
	u.button("回车库",44,676,175,g.open_garage,u.WHITE)

func save_item():
	g.p.work=work_title()
	g.p.work_paint=g.world.car.paint_slot(g.p)
	g.Rewards.earn(g.p,"computer")
	if g.save():g.note="作品已保存"
	g.open_garage()

func album():
	u.panel(103,149,1074,490,"0a203bf4",33)
	var items=[]
	for k in g.p.awards:
		if LABELS.has(k):items.append(LABELS[k])
		elif k.begins_with("tour."):
			var route=int(k.get_slice(".",1))
			if route>0 and route<g.garage.Coast.TITLES.size():items.append(g.garage.Coast.TITLES[route]+"邮差")
		elif k.begins_with("stage."):
			var stage_id=int(k.get_slice(".",1))-1
			if stage_id>=0 and stage_id<g.lesson.NAMES.size():items.append(g.lesson.NAMES[stage_id]+"徽章")
		elif k.begins_with("week."):
			items.append({"lamp":"探照灯","wheel":"风火轮","gate":"开门高手","wing":"飞翼","stripe":"归位条纹","visor":"护目镜","album":"七站纪念"}.get(k.get_slice(".",1),"首周小任务"))
	for bike in [false,true]:
		for route in range(1,g.garage.Coast.TITLES.size()):
			if g.p.awards.has(g.garage.Coast.lead_id(route,bike)):
				items.append(g.garage.Coast.TITLES[route]+("摩托领跑" if bike else "汽车领跑"))
	for k in g.p.album:items.append(k)
	if g.p.get("gift",""):items.append(g.p.gift+(" ✓" if g.p.get("redeemed",false) else ""))
	u.text("成长博物馆     ·     %d 金币"%g.p.coins,147,169,978,62,31,u.SUN)
	if not items:u.text("按 A 点灯，收集第一张贴纸",225,338,822,67,30)
	for i in mini(12,items.size()-page*12):
		var x=141+i%4*251
		var y=252+int(i/4)*114
		u.panel(x,y,232,98,"214565",19)
		u.text("★",x,y+1,232,44,26,u.SUN)
		u.text(items[page*12+i],x,y+41,232,47,22)
	u.button("回车库",46,690,176,g.open_garage,u.WHITE)
	if items.size()>12:u.button("翻页",252,690,175,func():page=(page+1)%ceili(items.size()/12.);g.draw_ui(),u.SKY)
	if g.p.awards.has("lap") or g.p.awards.has("coast") or g.p.awards.has("robot"):
		u.button("换车   "+("彗星" if g.p.wardrobe.get("rally",false) else "闪电"),920,681,301,switch_car,u.SUN)
	else:u.text("变形后解锁新车",844,684,378,69,24)

func switch_car():
	g.garage.prior={}
	if g.p.has("bike"):g.p.bike.selected=false
	g.p.wardrobe.rally=not g.p.wardrobe.get("rally",false)
	g.save()
	g.open_garage()
