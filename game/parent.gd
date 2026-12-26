extends RefCounted
var game
var ui
var guard=preload("res://core/guard.gd").new()
var idle=0.
var family=preload("res://family.gd").new()
var tab=0
var msg=""
# Only editable game settings belong here. Passwords and profile data never
# enter the draft, and a replacement profile (even a restore) starts clean.
var draft={}
var fields={}
var settings_owner=null
var unlocked=false:
	set(value):
		unlocked=value
		if not value:
			draft.clear()
			fields.clear()
			settings_owner=null
			msg=""
var days=1

func setup(host):
	game=host
	family.g=host
	ui=game.ui
	if game.qa:guard.file=game.db.root+"guardian.json"

func enter(extend=false):
	if extend and (game.mode!="review" or game.clock.left>0 or not guard.exists()):return
	if game.p and not game.bad_key and not game.save():return
	calibration=""
	game.voice.stop()
	game.keys.clear()
	game.mode="parent"
	idle=0
	unlocked=false
	login(extend)

func shell(title):
	if unlocked:
		var current=game.p.get("settings")
		if not is_same(current,settings_owner):
			draft.clear()
			settings_owner=current
		elif fields:read_draft()
		fields.clear()
	ui.clear(true)
	ui.panel(0,0,1280,800,"07152ce9",0)
	ui.panel(73,52,1134,696,"142e4f",35,"5e7797")
	ui.text(title,117,80,715,56,32,ui.WHITE,0)
	ui.button("返回首页",991,78,165,exit_page,ui.WHITE,21,59)

func login(extend=false):
	shell("家长加时   /   "+("星光城堡" if game.p.get("theme")=="castle" else "小小车库") if extend else "家长空间")
	var create=not guard.exists()
	ui.text("首次设置家长口令" if create else "输入家长口令",300,185,680,70,31)
	var entry=ui.field("4 到 32 个字符",415,292,450,true)
	entry.max_length=32
	var confirm=ui.field("再输一次",415,373,450,true)
	confirm.visible=create
	if extend:ui.text("仅本次加 5 分钟，验证后继续玩。每日时长保持不变。",176,367,928,56,22,ui.SKY)
	var error=ui.text("",225,437,830,54,22,ui.SUN)
	var go=func():
		if game.mode!="parent" or not entry.is_inside_tree():return
		if create and entry.text!=confirm.text:
			error.text="两次口令不同"
			return
		if guard.create(entry.text) if create else guard.verify(entry.text):
			if extend:
				if game.clock.date==Time.get_date_string_from_system():
					game.clock.grant_five(game.p)
				else:game.activate()
				if game.save():game.open_garage()
				return
			unlocked=true
			page(4 if game.bad_key else 0)
		else:
			error.text="请检查口令，稍后再试"
			entry.clear()
	ui.button("设置并进入" if create else ("确认加 5 分钟" if extend else "进入"),415,507,450,go,ui.SUN)
	entry.text_submitted.connect(func(_a):
		if create:confirm.grab_focus()
		else:go.call())
	confirm.text_submitted.connect(func(_a):go.call())
	if not create:ui.button("用恢复码重设",431,604,416,password.bind(true),ui.WHITE,21,53)
	entry.grab_focus()

func password(rescue=false):
	if not rescue and not unlocked:return
	shell("用恢复码重设" if rescue else "修改口令与离线恢复")
	ui.text("重设后原恢复码失效。没有恢复码时，请使用原家长口令。",123,166,1032,52,21,ui.SKY)
	var old=ui.field("已保存的恢复码" if rescue else "原口令",388,245,504,true)
	var first=ui.field("新口令，4 到 32 个字符",388,325,504,true)
	var again=ui.field("再次输入新口令",388,403,504,true)
	first.max_length=32
	again.max_length=32
	var label=ui.text("",176,470,928,52,21,ui.SUN)
	ui.button("返回",277,541,286,login if rescue else page.bind(4),ui.WHITE,22,58)
	ui.button("确认修改",583,541,409,func():
		if first.text!=again.text or first.text.strip_edges().length()<4:
			label.text="请两次输入相同的新口令，至少四个字符"
			return
		var secret=old.text.strip_edges().to_lower() if rescue else old.text
		if not guard.verify(secret,rescue) or not guard.replace(first.text):
			label.text="无法修改，请检查输入或稍后再试"
			return
		unlocked=true
		msg="口令已更新，请重新生成恢复码"
		page(4),ui.SUN,21,58)
	if not rescue:
		ui.button("生成新恢复码",388,626,504,func():
			if not unlocked or not guard.verify(old.text):
				label.text="请先填入原口令，稍后再试"
				return
			var token=guard.issue()
			if not token:label.text="生成失败";return
			shell("请单独保管这次显示的恢复码")
			ui.text(token,163,301,954,92,39,ui.SUN)
			ui.text("之前的恢复码已经失效。请抄写在孩子接触不到的地方。",159,408,958,56,21)
			ui.button("我已记下",437,546,406,page.bind(4),ui.SKY),ui.SKY,21,52)
	old.grab_focus()

func exit_page():
	family.preview={}
	family.pending={}
	calibration=""
	unlocked=false
	if game.bad_key:
		game.recovery()
		return
	game.activate()
	game.home()

func page(which):
	if not unlocked:return
	idle=0.
	if game.bad_key:
		tab=4
		shell("家长恢复")
		ui.text("原档已保留。可选择其他车手、新建或从副本导入。",113,152,1050,66,24,ui.SKY)
		family.show(self)
		ui.text(msg,110,679,1060,47,19,ui.SUN)
		msg=""
		return
	tab=which
	shell("家长空间   /   "+game.p.nickname)
	for i in tabs().size():
		ui.button(tabs()[i],118+173*i,158,159,page.bind(i),ui.SKY if tab==i else ui.NAVY,21,54)
	if tab==0:controls(ui.text(msg,110,679,1060,47,19,ui.SUN))
	else:
		if tab==1:report()
		else:more()
		ui.text(msg,110,679,1060,47,19,ui.SUN)
	msg=""

func tabs():return ["游戏设置","学习报告","区域与奖励","安排任务","存档管理","练习明细"]

func more():family.show(self)

func read_draft():
	var saved={"昵称":game.p.nickname,"时长":str(int(game.p.settings.get("minutes",15))),"自选字母":game.p.settings.get("letters","")}
	draft.clear()
	for key in fields:
		if fields[key].text!=saved[key]:draft[key]=fields[key].text

func status_text(saved=""):
	if not draft:return saved
	return (saved+"，" if saved else "")+"、".join(draft.keys())+"尚未保存"

func controls(feedback):
	var s=game.p.settings
	var name_field=ui.field("昵称",120,249,279)
	name_field.text=draft.get("昵称",game.p.nickname)
	name_field.max_length=10
	ui.button("保存昵称",414,249,155,func():
		var nickname=name_field.text.strip_edges()
		if not nickname:
			feedback.text="请填写昵称"
			name_field.grab_focus()
			return
		game.p.nickname=nickname
		name_field.text=nickname
		write("昵称已保存"),ui.WHITE,20,55)
	ui.text("每日分钟",612,248,141,57,23)
	var mins=ui.field("15",760,248,130)
	mins.text=draft.get("时长",str(int(s.get("minutes",15))))
	ui.button("保存时长",900,248,232,func():
		if not mins.text.is_valid_int() or int(mins.text) not in range(1,181):
			feedback.text="每日时长请输入 1 到 180 之间的整数"
			mins.grab_focus()
			return
		s.minutes=int(mins.text)
		mins.text=str(s.minutes)
		game.p.usage[game.clock.date].erase("cap")
		write("时长已保存"),ui.SUN,21,55)
	ui.button("语音  "+("开" if s.get("voice",true) else "关"),120,338,218,toggle.bind("voice",true,"语音"),ui.WHITE,23,60)
	ui.button("试听",351,338,155,func():game.voice.say("你好，一起去车库吧"),ui.SKY,22,60)
	ui.button("低动态  "+("开" if s.get("low",false) else "关"),519,338,260,toggle.bind("low",false,"低动态"),ui.WHITE,22,60)
	ui.button("提示等待  %d 秒"%s.get("wait",6),792,338,340,cycle.bind("wait",[6,10,15,4],"提示等待"),ui.WHITE,22,60)
	var letters=ui.field("自选字母，留空开启 26 字母闯关",120,434,519)
	letters.text=draft.get("自选字母",s.get("letters",""))
	letters.max_length=26
	ui.button("应用",659,434,135,func():
		var value=letters.text.to_upper()
		for ch in value:
			if ch not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
				feedback.text="自选字母请只填写 A 到 Z"
				letters.grab_focus()
				return
		if value and game.p.checkpoint.get("target","") not in value:game.p.checkpoint={}
		s.letters=value
		letters.text=value
		write("自选字母已应用"),ui.SUN,21,56)
	var ratio=s.get("ratio",0)
	ui.button("学习邀请  "+("自适应" if ratio==0 else str(int(ratio))+"%"),812,434,320,cycle.bind("ratio",[0,10,20,30,40,50],"学习邀请"),ui.WHITE,21,56)
	ui.button("今天加 5 分钟",120,529,262,func():
		game.clock.grant_five(game.p)
		write("今天已加 5 分钟"),ui.SKY,21,60)
	ui.button("今天提前休息",399,529,261,func():
		game.clock.end_early(game.p)
		unlocked=false
		game.end_day(),ui.WHITE,21,60)
	ui.button("打开本地存档目录",677,529,455,func():OS.shell_open(OS.get_user_data_dir()),ui.WHITE,21,60)
	var ids=[""]
	var names=["小车手童声"]
	for v in game.voice.mandarin():
		ids.append(v.id)
		names.append(v.name)
	var n=maxi(0,ids.find(s.get("speaker","")))
	if ids.size()>1:
		ui.button("普通话  ·  "+names[n],121,614,332,func():s.speaker=ids[(n+1)%ids.size()];write("普通话声音已保存"),ui.WHITE,20,51)
	else:ui.text("普通话  ·  小车手童声",121,614,343,50,19,ui.SUN)
	ui.button("检查 A / F / J",483,614,271,calibrate,ui.WHITE,20,51)
	ui.button("观察记录",784,614,348,observe,ui.WHITE,20,51)
	fields={"昵称":name_field,"时长":mins,"自选字母":letters}
	feedback.text=status_text(msg)
	for field in fields.values():
		field.text_changed.connect(func(_value):
			read_draft()
			feedback.text=status_text())

func write(saved="已保存"):
	if not game.save():return
	game.activate()
	msg=saved
	page(tab)

func cycle(k,values,label=""):
	var s=game.p.settings
	s[k]=values[(values.find(s.get(k,values[0]))+1)%values.size()]
	write(label+"已保存")

func toggle(k,value,label=""):
	game.p.settings[k]=not game.p.settings.get(k,value)
	write(label+("已开启" if game.p.settings[k] else "已关闭") if label else "已保存")

func report():
	var p=game.p
	var period=game.lesson.dates(game.clock.date,days)
	var today=p.trials.filter(func(t):return t.get("day") in period)
	var stats=game.lesson.usage(p,game.clock.date,days)
	var r=game.lesson.summary(today)
	ui.text("玩了 %d 分钟    独立 %d    辅助 %d    跳过 %d    计分 %d"%[stats.total/60,r.independent,r.assisted,r.skip,r.valid],115,235,716,48,21,ui.WHITE,0)
	for i in 3:
		var span=[1,7,30][i]
		ui.button(["今天","7 天","30 天"][i],827+i*108,234,99,func():days=span;page(1),ui.SUN if days==span else ui.WHITE,18,46)
	var caption="尚无计分练习" if r.valid==0 else "少于五题，暂只列次数"
	if r.valid>=5:caption="首次准确率 %.0f%%    独立率 %.0f%%    提示占比 %.0f%%    反应中位 %d ms"%[100.*r.correct/r.valid,100.*r.independent/r.valid,100.*r.help/r.valid,r.median]
	ui.text(caption,115,286,1020,48,22,ui.SKY,0)
	ui.text("字母掌握等级    0 未见  ·  1 示范  ·  2 帮助  ·  3 独立  ·  4 稳定  ·  5 跨场景",115,349,1060,44,21,ui.WHITE,0)
	for i in 26:
		var k=String.chr(KEY_A+i)
		var lv=int(p.skills.get("symbol."+k,{}).get("level",0))
		var x=116+i%13*79
		var y=410+int(i/13)*78
		ui.panel(x,y,69,65,["203e62","2e5980","33749a","257f93","148783","168657"][lv],13)
		ui.text(k+" "+str(lv),x,y,69,65,20)
	var keys=game.lesson.review_keys(p,int(Time.get_unix_time_from_system()))
	ui.text("建议复习    "+("、".join(keys) if keys else "暂无到期字母"),115,557,682,48,22,ui.SUN,0)
	if keys and p.theme=="comet":
		ui.button("预览复习任务",825,558,306,func():
			family.preview=family.Plan.parse("今天在车库复习"+"、".join(keys),p)
			page(3),ui.SKY,21,51)
	ui.text("时段内练习 %.1f 分钟，占 %.0f%%。掌握等级按累计记录计算。手指图仅作示范。"%[stats.practice/60,stats.percent],115,621,1054,45,20,ui.SKY,0)
	ui.text("连打累计    送出 %d 行    一次打对 %d 行    使用退格 %d 次"%[p.get("typed",0),p.get("clean_typing",0),p.get("edits",0)],115,658,708,36,19,ui.WHITE,0)
	ui.button("打字与复习",825,659,306,typing_report,ui.SKY,20,53)

func typing_report():
	if not unlocked:return
	shell("打字与复习   /   "+game.p.nickname)
	var book=game.p.get("notebook",{})
	var notes=preload("res://core/notes.gd")
	var count=notes.due(game.p,game.clock.date).size()
	ui.text("累计送出   ·   本档案",116,164,990,50,24,ui.SKY,0)
	for i in 3:
		var x=116+i*351
		ui.panel(x,237,326,136,ui.NAVY,24)
		ui.text(["无提示练习","英文短句","拼音词句"][i],x,245,326,52,24,ui.SKY)
		ui.text("%d 次"%book.get(notes.TYPES[i],0),x,298,326,55,33)
	ui.text("今天待复习  %d 项     ·     累计复习  %d 次     ·     其中独立完成  %d 次"%[count,book.get("review",0),book.get("recalled",0)],110,406,1060,63,25,ui.SUN)
	ui.text("复习时，答案藏好后一次打对且没有查看提示，才算独立完成。",118,497,1030,48,22)
	ui.text("首次完成后隔天再练。借助提示或改错后，第二天再来。",118,546,1030,48,22)
	ui.button("返回学习报告",392,630,496,page.bind(1),ui.WHITE,23,61)

var calibration=""
func calibrate():
	calibration="AFJ"
	next_key()

func next_key():
	shell("实体键位检查")
	ui.text("按下  "+calibration[0]+"  键" if calibration else "三个键都能正常识别",151,270,978,121,40,ui.SUN)
	ui.button("返回设置",432,552,411,func():calibration="";page(0),ui.WHITE)

func courses():
	if not unlocked:return
	shell("练习室内容与提示")
	var settings=game.p.settings
	if not settings.has("hidden"):settings.hidden=[]
	ui.text("连打练习也控制电台和纸条。英语单词、拼音加油、复习车队分别控制对应内容。",116,165,1046,52,22,ui.SKY,0)
	for i in game.school.TYPES.size():
		var skill=game.school.TYPES[i]
		var off=skill in settings.hidden
		ui.button(game.school.CHOICES[i]+("  ·  关" if off else "  ·  开"),118+i%4*261,241+int(i/4)*82,246,func():
			if off:settings.hidden.erase(skill)
			else:settings.hidden.append(skill)
			game.save()
			courses(),ui.NAVY if off else ui.SKY,21,61)
	ui.text("起始提示",116,502,167,58,22)
	for i in 4:
		ui.button(["自动渐退","左右分区","亮目标键","手指示范"][i],301+i*211,504,198,func():
			settings.guide=i
			game.save()
			courses(),ui.SUN if int(settings.get("guide",0))==i else ui.WHITE,21,55)
	var typing_off="typing" in settings.hidden
	ui.button("连打练习  ·  "+("关" if typing_off else "开"),118,614,246,func():
		if typing_off:settings.hidden.erase("typing")
		else:settings.hidden.append("typing")
		game.save()
		courses(),ui.NAVY if typing_off else ui.SKY,21,60)
	ui.button("返回区域与奖励",389,614,496,page.bind(2),ui.WHITE,21,60)
	if game.info:ui.text(game.info,156,679,966,44,20,ui.SUN)

func observe():
	shell("家长观察 · 不计入学习成绩")
	ui.text("在空白文本页练习后，手动记录三个键的表现。只保存在本机。",115,176,1040,63,23)
	for i in 3:
		var value=game.p.get("transfer",{}).get(str(i),["","未观察"])
		var e=ui.field("键",144,271+i*90,119)
		e.max_length=1
		e.text=value[0]
		for j in 3:
			var label=["独立","提示","跳过"][j]
			ui.button(label,302+j*274,271+i*90,245,func():
				var k=e.text.to_upper()
				if k.length()==1 and k in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":
					if not game.p.has("transfer"):game.p.transfer={}
					game.p.transfer[str(i)]=[k,label]
					game.save()
					observe(),ui.SUN if label==value[1] else ui.WHITE,21,56)
	ui.button("返回设置",425,592,431,page.bind(0),ui.SKY)
