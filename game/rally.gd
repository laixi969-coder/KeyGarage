extends RefCounted

const Lesson=preload("res://core/lesson.gd")
const UI=preload("res://ui.gd")

var current=-1
var cleared=false
var group=""
var base=0

func available(g):
	return g.clock.left>180 and g.school.available("symbol") and not g.p.settings.get("letters","")

func open(g):
	if g.mode=="home":g.open_garage()
	if g.mode not in ["garage","drive"] or not available(g):return
	g.voice.stop()
	g.note=""
	g.show_mode("rally","选一关试试" if Lesson.total(g.p)==26 else "字母闯关")

func start(g):
	if g.mode!="rally":return
	if not available(g):
		g.open_garage()
		return
	g.play()

func revisit(g,i):
	if g.mode!="rally" or not available(g) or i>=Lesson.stage(g.p):return
	g.world.enter("garage")
	g.school.start("symbol",Lesson.STAGES[i])

func begin(g):
	current=-1
	cleared=false
	if g.garage.invite_return or not available(g):return
	current=Lesson.stage_of(g.target)
	group=Lesson.focus_group(g.p)
	base=Lesson.baseline(g.p,group)
	if current>=0:g.world.wall_colors(current)

func keys(g,i,x,y,w,active=false):
	var u=g.ui
	var row=Lesson.STAGES[i]
	var offset=0
	if active:
		if g.mode=="garage":row=Lesson.focus_group(g.p)
		else:
			row=group
			offset=base
	var left=x+(w-row.length()*46)/2
	for j in row.length():
		var k=row[j]
		var count=Lesson.finds(g.p,k)-offset
		var got=count>=Lesson.REPEATS
		var focus=active and g.mode=="ask" and g.target==k
		var color=UI.SUN if focus else ("71ebbe" if got else "314d6e")
		u.panel(left+j*46+2,y,40,42,color,11,"ffffff" if focus else "",3)
		u.text(k,left+j*46+2,y-3,40,37,23,UI.INK if focus or got else "dce9fc")
		for dot in Lesson.REPEATS:
			var ink=UI.INK if focus or got else "71ebbe"
			u.panel(left+j*46+9+dot*9,y+32,7,5,ink if dot<count else ("d69722" if focus else "54739a"),2)

func hud(g,i):
	if i<0:return
	var u=g.ui
	u.panel(522,28,409,76,"102440f7",26,"ffffff36",4)
	var all_done=not cleared and Lesson.stage(g.p)==Lesson.STAGES.size()
	u.text("复习挑战" if all_done else "第 %d 关  /  %d"%[i+1,Lesson.STAGES.size()],540,35,164,28,19,UI.SKY)
	u.text("每个找三次" if not cleared else Lesson.NAMES[i],540,61,164,33,24,UI.WHITE)
	keys(g,i,710,44,201,true)

func card(g,i,at):
	var u=g.ui
	var x=111+(i%4)*269
	var y=241+int(i/4)*184
	var accent=Lesson.COLORS[i]
	var active=i==at
	var done=i<at
	var state="已通关" if done else ("进行中" if active else "待解锁")
	var text_color=UI.WHITE if active or done else "93adc9"
	if active or done:
		u.button("",x,y,250,start.bind(g) if active else revisit.bind(g,i),"1c4a68" if active else "1c3854",20,165,"继续闯关" if active else "复习挑战")
	else:u.panel(x,y,250,165,"142c46",24)
	if active:u.panel(x,y,250,165,"00000000",24,UI.SUN,2)
	u.panel(x+18,y+15,48,32,accent if active or done else "304963",11)
	u.text("%02d"%(i+1),x+18,y+14,48,32,20,UI.INK if active or done else text_color)
	u.text(("★  " if done else "")+state,x+110,y+14,130,33,19,"71ebbe" if done else (UI.SUN if active else text_color))
	u.text(Lesson.NAMES[i],x+7,y+49,236,43,28,text_color)
	keys(g,i,x,y+100,250)

func menu(g):
	var u=g.ui
	var at=Lesson.stage(g.p)
	var count=Lesson.total(g.p)
	u.panel(76,141,1128,498,"071b33f9",34,"5a86ab",8)
	u.text("字母大奖赛",116,157,292,58,36,UI.WHITE,0)
	u.text("已点亮   %d / 26"%count,903,160,255,49,24,UI.SUN,2)
	for j in 26:
		u.panel(425+j*17,181,13,15,"71ebbe" if j<count else "2d4966",5)
	for i in Lesson.STAGES.size():card(g,i,at)
	u.button("回车库",76,672,198,g.open_garage,UI.WHITE,25,76)
	var next="复习挑战" if at==Lesson.STAGES.size() else "第 %d 关    ▶"%(at+1)
	u.button(next,468,658,344,start.bind(g),UI.SUN,32,88,"复习挑战" if count==26 else "继续闯关")
	u.text("空 格 键",490,755,300,28,18)

func result(g):
	var u=g.ui
	var finished=Lesson.stage(g.p)==Lesson.STAGES.size()
	if cleared:
		u.panel(354,176,572,138,"091e39f5",32,UI.SUN,7)
		u.text("★  26 个字母全部点亮  ★" if finished else "★  第 %d 关通过  ★"%(current+1),365,189,550,58,36,UI.SUN)
		u.text("%s徽章    +5 金币"%Lesson.NAMES[current],370,251,540,38,24)
	var label="复习挑战" if finished else ("下一关" if cleared else "下一个字母")
	u.button(label+"   ▶",929,666,309,g.play,UI.SUN,30,90,label)
	u.text("空 格 键",940,761,284,27,17)
	if available(g):u.button("字母闯关",245,685,180,open.bind(g),UI.SKY,24,70)
