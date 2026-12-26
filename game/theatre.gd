extends RefCounted

const Stage=preload("res://palace_stage.gd")
const Gowns=preload("res://core/gowns.gd")
const LAMP=Rect2(414,789,401,434)
const RABBIT=Rect2(818,783,432,469)
const GIFTS=[LAMP,Stage.ROSES,Stage.FOOD[1]]
const TITLES=["第一幕   心愿","第二幕   送礼","第三幕   庆祝"]
const CHOICES=[["星星灯","玫瑰花","草莓蛋糕"],["星灯快车","蹦蹦花桥","小兔接力"],["星河流光","花开满园","兔兔舞会"]]
const COLORS=["ffdfa2","ffc1d4","c7eafa"]
const PLUM="38213df7"
const GOLD="ffe1a4"
const KEYS=[KEY_A,KEY_S,KEY_D]
const SECONDS=[3.6,3.8,4.1]
enum Mode { EDIT, PLAY, END }
var active=false
var mode=Mode.EDIT
var play={}
var wardrobe=[]
var act=0
var time=0.
var props
var gift
var friend
var ensemble=[]
var fx

# Side curtains frame the actual stage. All motion follows the palace clock,
# including the curtain reveal, so pause and reduced motion need no tweens.
class Apron extends Control:
	var opening=1.
	var point=Vector2.ZERO
	var phase=0.
	func _draw():
		for side in [1,-1]:
			draw_set_transform(Vector2(0 if side==1 else 1280,0),0,Vector2(side,1))
			var edge=PackedVector2Array()
			for j in 25:
				var y=j*34.
				var width=38.+180.*pow(maxf(0.,1.-y/472.),1.8)+35.*smoothstep(478.,780.,y)
				edge.append(Vector2(lerpf(652.,width,opening),y))
			for k in 9:
				var band=PackedVector2Array()
				var colors=PackedColorArray()
				for j in 25:
					var p=edge[j]
					band.append(Vector2(p.x*k/9.,p.y))
					colors.append(Color("471835"))
				for j in range(24,-1,-1):
					var p=edge[j]
					band.append(Vector2(p.x*(k+1)/9.,p.y))
					colors.append(Color("b84665"))
				draw_polygon(band,colors)
			draw_polyline(edge,Color("5c243e"),10.,true)
			draw_polyline(edge,Color("e9b463"),5.,true)
		draw_set_transform(Vector2.ZERO)
		for j in 9:
			var angle=j*TAU/9.+phase
			var p=point+Vector2.from_angle(angle)*(78.+12.*sin(phase*4+j*5.))
			var r=5.+3.*sin(phase*5.+j*1.7)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r*.48,0),p+Vector2(0,r),p-Vector2(r*.48,0)]),Color("fff1b4"))

func enter(g):
	if active or g.paused or g.palace.cooldown or g.reminder:return
	var palace=g.palace
	var data=palace.data
	var current={}
	for field in Gowns.FIELDS:current[field]=int(data[field])
	wardrobe=[current]
	for style in data.get("looks",[]):
		if style and not style in wardrobe:wardrobe.append(style)
	if wardrobe.size()==1:
		for dress in [7,5,2]:
			var gown=Gowns.SETS[dress]
			var style={"dress":dress,"hair":1 if dress==7 else gown.hair,"crown":gown.crown,"cheek":1,"lips":0,"sticker":1}
			if not style in wardrobe:wardrobe.append(style)
	play=data.get("show",{"acts":[2,1,0],"costume":current}).duplicate(true)
	if not play.costume in wardrobe:wardrobe.append(play.costume)
	active=true
	palace.gallery=true
	g.voice.stop()
	g.keys.fence()
	palace.prepare(g)
	var stage=palace.stage
	stage.show_room(g.world,data,"dress")
	stage.mural.albedo_texture=Stage.PLATES.build
	stage.doll.mesh.size=Vector2(.75,1.)*4.98
	stage.doll.position=Vector3(-1.72,4.33,0)
	props=Node3D.new()
	stage.add_child(props)
	direct(g,0)

func leave(g):
	active=false
	g.voice.stop()
	g.keys.fence()
	props.free()
	ensemble.clear()
	var palace=g.palace
	palace.gallery=false
	palace.stage.show_room(g.world,palace.data,palace.data.room)
	palace.prepare(g)

func direct(g,index):
	mode=Mode.EDIT
	g.voice.stop()
	scene(g,index)

func choose(g,index):
	play.acts[act]=index
	g.voice.fx()
	scene(g,act)

func costume(g):
	play.costume=wardrobe[(wardrobe.find(play.costume)+1)%wardrobe.size()]
	Stage.apply_outfit(g.palace.stage.costume,play.costume)
	g.voice.fx()
	g.draw_ui()

func start(g):
	mode=Mode.PLAY
	g.keys.fence()
	scene(g,0)

func key(g,k):
	if mode==Mode.PLAY:return
	if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:start(g)
	elif k in [KEY_LEFT,KEY_RIGHT]:direct(g,posmod(act+(1 if k==KEY_RIGHT else -1),3))
	elif k in KEYS:
		if mode==Mode.END:direct(g,0)
		choose(g,KEYS.find(k))

func line():
	var wish=CHOICES[0][play.acts[0]]
	match act:
		0:return "小兔许了个愿，“我想要"+["一盏","一束","一块"][play.acts[0]]+wish+"！”"
		1:return ["两盏星灯手拉手，一起飞向小兔！" if play.acts[0]==0 else "星灯升起来，带着"+wish+"飞向小兔。",wish+"跳过花桥，一、二、三！","跑呀，跳呀！小帮手送来了"+wish+"。"][play.acts[1]]
		_:return ["小兔收下"+wish+"，点亮了整片星空！","小兔抱着"+wish+"，满园玫瑰都开了！","有了"+wish+"，小兔请朋友们来跳舞！"][play.acts[2]]

func scene(g,index):
	act=index
	time=0.
	var stage=g.palace.stage
	Stage.apply_outfit(stage.costume,play.costume)
	for child in props.get_children():child.free()
	ensemble.clear()
	var finale=play.acts[2]
	for side in [-1,1]:
		stage.prop(props,Stage.TREATS,Stage.ROSES,640+side*473,665,221,43)
		stage.prop(props,Stage.TREATS,Stage.ROSES,640+side*557,695,151,65)
		stage.prop(props,Stage.TREATS,LAMP,640+side*449,255,112,20)
		stage.prop(props,Stage.TREATS,LAMP,640+side*340,184,73,21)
	stage.prop(props,Stage.FURNITURE,Rect2(629,775,623,305),866,656,239,1)
	friend=stage.prop(props,Stage.TREATS,RABBIT,866,604,180,61)
	gift=stage.prop(props,Stage.TREATS,GIFTS[play.acts[0]],640,420,126,104)
	if act==1:
		match play.acts[1]:
			0:ensemble.append(stage.prop(props,Stage.TREATS,LAMP,620,300,108,90))
			1:
				for i in 3:ensemble.append(stage.prop(props,Stage.TREATS,Stage.ROSES,590+i*63,584,97,40+i))
			2:ensemble.append(stage.prop(props,Stage.TREATS,RABBIT,620,590,121,89))
	elif act==2:
		for side in [-1,1]:
			for i in [7,4,2][finale]:
				var x=640+side*[56+i*64,303+i*66,339+i*128][finale]
				var size=[40+i*6,142+i*14,123+i*23][finale]
				var rect=[LAMP,Stage.ROSES,RABBIT][finale]
				var depth=[-50,25,78][finale]+i
				ensemble.append(stage.prop(props,Stage.TREATS,rect,x,648,size,depth))
	g.draw_ui()
	if mode==Mode.PLAY and not g.reminder:g.voice.say(line())

# All routes start with the same wish and deliver it to the same place.
# A flight, three ballistic hops and a running courier have distinct timing.
func pose(g):
	var stage=g.palace.stage
	var moving=mode==Mode.PLAY and not g.world.low
	var t=time/SECONDS[act] if moving else [1.,.5,1.][act]
	var dusk=smoothstep(0.,.67,t) if act==2 else 0.
	stage.mural.albedo_color=Color.WHITE.lerp(Color(["514889","ffd1cf","a093d9"][play.acts[2]]),dusk)
	var x=621.
	var y=368.
	var hop=0.
	gift.scale=Vector3.ONE
	if act==0:
		var reveal=smoothstep(.23,.69,t)
		gift.scale=Vector3.ONE*maxf(.001,reveal)
		y+=80.*(1.-reveal)
		hop=sin(PI*clampf((t-.61)/.3,0.,1.))
	elif act==1:
		var u=smoothstep(.03,.96,t)
		x=lerpf(621.,752.,u)
		y=lerpf(368.,558.,u)
		var bounce=fposmod(u*3.,1.)
		match play.acts[1]:
			0:
				y-=164.*sin(PI*u)
				ensemble[0].position=Vector3(x-640.,800.-y+114.,90)*.01
				ensemble[0].rotation.z=.17*sin(TAU*u)
			1:
				y-=468.*bounce*(1.-bounce)
				for i in 3:
					var bloom=ensemble[i]
					bloom.position.y=bloom.get_meta("rest")+.18*sin(PI*clampf(u*3.-i,0.,1.))
			2:
				var jump=4.*bounce*(1.-bounce)
				var carry=sin(PI*u)
				y-=76.*jump
				ensemble[0].position=Vector3(lerpf(-130.,30.,u),230.+jump*64.+45.*carry,89)*.01
				ensemble[0].rotation.z=-.14*sin(TAU*u*3.)
		hop=sin(PI*clampf((t-.74)/.26,0.,1.))
	else:
		x=752.
		y=558.
		hop=absf(sin(3.*PI*t))
		for i in ensemble.size():
			var item=ensemble[i]
			var u=smoothstep(.03,.77,t-.026*(i%5))
			var side=signf(item.position.x)
			match play.acts[2]:
				0:
					item.position.y=lerpf(1.5,6.8-(i%7)*.44,u)+.1*sin(t*TAU*2.+i)
					item.rotation.z=.16*sin(t*TAU+i)
				1:
					item.position.y=item.get_meta("rest")-(1.-u)*item.mesh.size.y*.5
					item.rotation.z=side*.12*sin(PI*u)
				2:
					item.position.y=item.get_meta("rest")+.84*absf(sin(t*PI*5.+i*PI*.5))
					item.rotation.z=.18*sin(t*PI*5.+i)
			item.scale=Vector3.ONE*maxf(.001,u)
	friend.position.y=friend.get_meta("rest")+.38*hop
	gift.position=Vector3(x-640.,800.-y,104)*.01
	fx.point=Vector2(x,y)
	fx.opening=smoothstep(0.,.24,t) if act==0 else 1.
	fx.phase=t*2.4
	fx.queue_redraw()

func tick(g,dt):
	if mode!=Mode.PLAY:return
	time+=dt
	if time<SECONDS[act]:
		if not g.world.low:pose(g)
		return
	if act<2:
		scene(g,act+1)
		return
	mode=Mode.END
	pose(g)
	# A partial performance never replaces the child's finished play.
	g.palace.data.show=play.duplicate(true)
	if not g.save():return
	if not g.reminder:g.voice.chime()
	g.draw_ui()

func panel(g):
	var u=g.ui
	fx=Apron.new()
	fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	u.place(fx,0,0,1280,800)
	if props and is_instance_valid(props):pose(g)
	var editing=mode==Mode.EDIT
	var title="花园剧场" if editing else (TITLES[act] if mode==Mode.PLAY else "谢幕啦")
	u.button("回城堡",30,26,159,leave.bind(g),u.WHITE,24,65)
	u.panel(447,25,386,66,PLUM,33,GOLD,6)
	u.text(g.reminder if g.reminder else "✦    "+title+"    ✦",449,25,382,66,23 if g.reminder else 28,GOLD)
	u.button("Ⅱ",1151,26,98,g.pause_game,PLUM,29,65,"暂停")
	if editing:
		u.panel(28,155,241,443,PLUM,30,"ffe3ae99",7)
		u.text("我的三幕戏",33,169,231,51,26,GOLD)
		for i in 3:
			var y=234+i*114
			var tint=COLORS[i] if i==act else "5d405b"
			u.button(TITLES[i]+"\n"+CHOICES[i][play.acts[i]],46,y,205,direct.bind(g,i),tint,21,96)
		u.panel(1011,155,241,443,PLUM,30,"ffe3ae99",7)
		u.text(["许什么愿？","怎么送去？","怎样庆祝？"][act],1017,169,229,51,26,GOLD)
		for i in 3:
			var y=234+i*114
			var on=play.acts[act]==i
			var option=u.button(CHOICES[act][i],1029,y,205,choose.bind(g,i),COLORS[act] if on else "5d405b",22,96)
			for state in ["normal","hover","pressed"]:option.get_theme_stylebox(state).content_margin_left=48
			var icon=TextureRect.new()
			var tile=AtlasTexture.new()
			tile.atlas=Stage.TREATS
			tile.region=GIFTS[i] if act==0 or i!=2 else RABBIT
			tile.filter_clip=true
			icon.texture=tile
			icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
			u.place(icon,1038,y+12,55,63)
			u.text("ASD"[i],1038,y+68,55,25,16,u.INK if on else GOLD)
		u.button("换戏服",954,26,178,costume.bind(g),COLORS[1],23,65)
	elif mode==Mode.PLAY:
		u.button("改剧本",954,26,178,direct.bind(g,act),u.WHITE,23,65)
	u.panel(29,670,1222,105,PLUM,29,"ffe3ae88",7)
	if editing:
		u.text(line(),44,675,950,50,25,GOLD)
		u.text("← →  选幕      A S D  选故事      空格  开演      演完自动保存",44,723,950,40,20,u.WHITE)
		u.button("开演  ▶",997,687,232,start.bind(g),GOLD,28,71)
	elif mode==Mode.PLAY:
		u.text(line(),45,680,1190,80,30,GOLD)
	else:
		u.text("你的三幕戏已保存",43,690,590,65,27,GOLD)
		u.button("改编故事",664,687,266,direct.bind(g,0),COLORS[1],25,71)
		u.button("再演一遍",955,687,274,start.bind(g),GOLD,25,71)
