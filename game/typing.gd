extends RefCounted
# The buffer is temporary. Store only completed lines and edit counts.
const UI=preload("res://ui.gd")
const Lesson=preload("res://core/lesson.gd")
const WORDS=["CAR","CAT","SUN","DOG","BUS","BED","RED CAR","MY CAT","GO HOME","A STAR"]
var line=""
var buffer=""
var clean=true
var edits=0
var wait=0.
var success=0.
var group=""
var show_hint=false

func allowed(g):
	return g.clock.left>180 and g.school.available("symbol") and g.school.available("typing")

func open(g):
	if not allowed(g):return
	g.voice.stop()
	g.keys.fence()
	g.mode="typing"
	group=Lesson.focus_group(g.p)
	next(g)

func next(g):
	var number=int(g.p.get("typed",0))
	var practice=group+group+group
	var start=number%group.length()
	var trio=practice.substr(start,3)
	line=[trio.left(2),trio.left(3),trio.left(2)+" "+trio.right(2),trio+" "+trio.reverse()][mini(3,number)]
	if number>=3 and not g.p.settings.get("letters","") and Lesson.total(g.p)==26:
		line=WORDS[(number-3)%WORDS.size()]
	success=0.
	buffer=""
	clean=true
	edits=0
	cue(g)

func wanted():
	if not line.begins_with(buffer):return "delete"
	if buffer==line:return "return"
	var k=line[buffer.length()]
	return "space" if k==" " else k

func cue(g):
	wait=0.
	show_hint=g.p.get("typed",0)<2 or wanted().length()>1
	g.draw_ui()
	if not g.reminder:repeat(g)

func repeat(g):
	if success or g.reminder:return
	var k=wanted()
	g.voice.say({"delete":"按退格键改一改","return":"按回车键送出","space":"按一下空格"}.get(k,"找一找 "+k))

func tick(g,dt):
	if not allowed(g):
		g.open_garage()
		return
	if success:
		success=maxf(0.,success-dt)
		if not success:next(g)
		return
	wait+=dt
	if not show_hint and wait>=g.p.settings.get("wait",6):
		show_hint=true
		g.draw_ui()

func key(g,k):
	if success or not allowed(g):return
	if k in [KEY_ENTER,KEY_KP_ENTER]:
		if buffer!=line:
			repeat(g)
			return
		g.p.typed=g.p.get("typed",0)+1
		if clean:g.p.clean_typing=g.p.get("clean_typing",0)+1
		g.p.edits=g.p.get("edits",0)+edits
		g.schedule_save()
		success=1.55
		g.voice.fx()
		if not g.reminder:g.voice.say("找对啦")
		g.draw_ui()
		return
	if k==KEY_BACKSPACE:
		if not buffer:return
		buffer=buffer.left(-1)
		edits+=1
		clean=false
	elif (k>=KEY_A and k<=KEY_Z) or k==KEY_SPACE:
		if wanted() in ["delete","return"]:return
		buffer+=" " if k==KEY_SPACE else String.chr(k)
		if not line.begins_with(buffer):clean=false
	else:return
	cue(g)

func panel(g):
	var u=g.ui
	var k=wanted()
	var current=buffer.length()-int(k=="delete")
	u.panel(0,0,1280,800,"0e1c39e8",0)
	u.button("回城堡" if g.p.theme=="castle" else "回车库",32,38,155,g.open_garage,UI.WHITE,24,68)
	u.text("连打练习",292,35,696,62,38)
	u.text("已送出  %d  行"%g.p.get("typed",0),861,40,287,62,23,UI.SKY)
	u.button("Ⅱ",1151,38,95,g.pause_game,UI.NAVY,26,68,"暂停")
	u.panel(198,137,884,331,UI.NAVY,32,"7184ac",8)
	var msg={"delete":"按退格键，擦掉这一个","return":"按回车键送出","space":"按一下长长的空格键"}.get(k,"从左往右，照着打")
	if success:msg="★   送出啦！" if clean else "★   自己改对啦！"
	if g.reminder:msg=g.reminder
	u.text(msg,213,151,854,55,28,UI.SUN)
	var width=91
	for i in line.length():
		var x=640+width*(i-line.length()*.5)
		var focus=i==current and not success
		var accent=UI.SUN if focus else UI.WHITE
		u.panel(x,227,80,84,accent,15)
		u.text(line[i] if line[i]!=" " else "空格",x,226,80,84,43 if line[i]!=" " else 24,UI.INK)
		var wrong=k=="delete" and focus
		u.panel(x,329,80,78,"ff91a1" if wrong else ("72eac6" if i<buffer.length() else "2d486b"),15)
		if i<buffer.length():u.text(buffer[i] if buffer[i]!=" " else "空格",x,328,80,78,40 if buffer[i]!=" " else 23,UI.INK)
		elif focus:u.panel(x+21,385,38,5,UI.SUN,2)
	if not success:
		u.button("重听",1102,232,143,repeat.bind(g),UI.SKY,23,65)
		var board=preload("res://keyboard.gd").new()
		board.target=k
		board.level=2 if show_hint else 0
		board.low=g.world.low
		u.add_child(board)
