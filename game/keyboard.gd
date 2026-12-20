extends Control
const GROUPS=["QAZ","WSX","EDC","RFVTGB"," "," ","YHNUJM","IK","OL","P"]
const FINGERS=["左手小指","左手无名指","左手中指","左手食指","左手拇指","右手拇指","右手食指","右手中指","右手无名指","右手小指"]
const ROWS=["esc F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 ◉","~ 1 2 3 4 5 6 7 8 9 0 - = delete","tab Q W E R T Y U I O P [ ] ＼","caps A S D F G H J K L ； ’ return","shift Z X C V B N M ， 。 / shift","fn ⌃ ⌥ ⌘ space ⌘ ⌥ ← ↕ →"]
var target="A"
var level=3
var t=0.0
var font=SystemFont.new()
var low=false
func _init():
	mouse_filter=MOUSE_FILTER_IGNORE
	font.font_names=["PingFang SC","Arial"]
	font.font_weight=650
	size=Vector2(1280,800)

func finger(k):
	for i in 10:
		if k in GROUPS[i]:return i
	return -1

func _process(dt):
	if level==3 and not low:
		t+=dt
		queue_redraw()

func box(at,dims,bg,r):
	var b=StyleBoxFlat.new()
	b.set_corner_radius_all(r)
	b.bg_color=Color(bg)
	draw_style_box(b,Rect2(at,dims))

func _draw():
	var idx=finger(target)
	var spot=Vector2.ZERO
	box(Vector2(262,514),Vector2(756,274),"0b2038f6",23)
	for j in 6:
		var x=277.
		var y=525+j*42
		var row=ROWS[j].split(" ")
		for k in row:
			var units=1.
			match k:
				"delete":units=2.
				"tab","＼":units=1.5
				"caps":units=1.75
				"return":units=2.25
				"shift":units=2.5
				"space":units=5.5
				"⌘":units=1.25
			var w=48.6*units-4
			var lit=k==target and level>=2
			var half=level==1 and finger(k)>=0 and (finger(k)<5)==(idx<5)
			var c="ffd24b" if lit else ("32a2be" if half else "37506c")
			if lit:box(Vector2(x-3,y-3),Vector2(w+6,43),"ffffed",11)
			box(Vector2(x,y),Vector2(w,37),c,8)
			var sz=22 if k.length()==1 else 14
			draw_string(font,Vector2(x,y+26),"空格" if k=="space" else k,HORIZONTAL_ALIGNMENT_CENTER,w,sz,Color("112441") if lit else Color.WHITE)
			if k in ["F","J"]:draw_line(Vector2(x+w*.35,y+33),Vector2(x+w*.65,y+33),Color.WHITE,2)
			if lit:spot=Vector2(x+w/2,y+18)
			x+=w+4
	if level<3 or idx<0:return
	for hand in 2:
		var base=Vector2(138+1000*hand,712)
		box(base-Vector2(53,41),Vector2(106,79),"ffc288",30)
		for i in 5:
			var n=hand*5+i
			var x=base.x+24*(i-2)
			var y=base.y-[73,96,110,98,42][i if hand==0 else 4-i]
			if n==idx:y+=7*(1-cos(4*t))
			var warm="ffcb93" if n!=idx else "ffe045"
			draw_line(Vector2(x,base.y),Vector2(x,y),Color(warm),19)
			draw_circle(Vector2(x,y),9.5,Color(warm))
			if n==idx:
				draw_arc(Vector2(x,y),15,0,TAU,20,Color.WHITE,3)
				draw_string(font,base+Vector2(-104,67),FINGERS[n],HORIZONTAL_ALIGNMENT_CENTER,208,21,Color.WHITE)
	draw_arc(spot,22+4*cos(t*4),0,TAU,36,Color("fffddc"),3)
