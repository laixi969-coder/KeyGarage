extends Control
const NAVY = "112441"
const INK = "122440"
const SUN = "ffcf43"
const SKY = "61e6f5"
const WHITE = "f6fbff"
var font = SystemFont.new()
var speak:Callable
var hover_text=""
var keyboard_controls=false
var delay=0.
func _process(dt):
	if hover_text:
		delay-=dt
		if delay<=0 and speak.call(hover_text):hover_text=""

func _init():
	font.font_names=["PingFang SC","Heiti SC","Arial"]
	font.font_weight=650
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func clear(navigate=false):
	# During play, letter and space events belong to the game.
	keyboard_controls=navigate
	hover_text=""
	for c in get_children():
		remove_child(c)
		c.queue_free()

func rect(x,y,w,h,color,r=23,border="",shadow=0):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(color)
	style.set_corner_radius_all(r)
	style.corner_detail=12
	if border!="":
		style.set_border_width_all(2)
		style.border_color=Color(border)
	style.shadow_color=Color("04163266")
	style.shadow_size=shadow
	style.shadow_offset=Vector2(0,shadow*.6)
	return style

func place(c,x,y,w,h):
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)
	add_child(c)
	return c

func panel(x,y,w,h,color=NAVY,r=24,border="",shadow=0):
	var c=Panel.new()
	c.mouse_filter=MOUSE_FILTER_IGNORE
	c.add_theme_stylebox_override("panel",rect(x,y,w,h,color,r,border,shadow))
	return place(c,x,y,w,h)

func text(t,x,y,w,h,sz=26,col=WHITE,align=HORIZONTAL_ALIGNMENT_CENTER):
	var c=Label.new()
	c.text=str(t)
	c.add_theme_font_override("font",font)
	c.add_theme_font_size_override("font_size",sz)
	c.add_theme_color_override("font_color",Color(col))
	c.horizontal_alignment=align
	c.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	c.mouse_filter=MOUSE_FILTER_IGNORE
	c.clip_text=true
	return place(c,x,y,w,h)

func button(t,x,y,w,action,bg=NAVY,sz=25,h=68,read=""):
	var c=Button.new()
	c.text=t
	c.focus_mode=FOCUS_ALL if keyboard_controls else FOCUS_NONE
	c.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	c.add_theme_font_override("font",font)
	c.add_theme_font_size_override("font_size",sz)
	var fg=Color(INK) if Color(bg).get_luminance()>.39 else Color(WHITE)
	for key in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]: c.add_theme_color_override(key,fg)
	var base=rect(x,y,w,h,bg,mini(24,h/2),"ffffff33",6)
	c.add_theme_stylebox_override("normal",base)
	var bright=base.duplicate()
	bright.bg_color=Color(bg).lightened(.14)
	bright.border_color=Color("fff3ac")
	c.add_theme_stylebox_override("hover",bright)
	var press=base.duplicate()
	press.bg_color=Color(bg).darkened(.15)
	press.shadow_size=0
	c.add_theme_stylebox_override("pressed",press)
	if keyboard_controls:
		var ring=rect(x,y,w,h,"00000000",mini(24,h/2),SUN)
		ring.set_border_width_all(4)
		ring.set_expand_margin_all(4)
		c.add_theme_stylebox_override("focus",ring)
	c.pressed.connect(action)
	if speak.is_valid():
		var say_this=read if read else t
		c.mouse_entered.connect(func():
			hover_text=say_this
			delay=.72)
		c.mouse_exited.connect(func():hover_text="")
	return place(c,x,y,w,h)

func field(t,x,y,w,secret=false):
	var c=LineEdit.new()
	c.secret=secret
	c.placeholder_text=t
	c.add_theme_font_override("font",font)
	c.add_theme_font_size_override("font_size",23)
	c.add_theme_color_override("font_color",Color(INK))
	c.add_theme_color_override("font_placeholder_color",Color("576e88"))
	c.add_theme_color_override("caret_color",Color(INK))
	var s=rect(x,y,w,56,WHITE,14)
	s.content_margin_left=16
	s.content_margin_right=16
	c.add_theme_stylebox_override("normal",s)
	return place(c,x,y,w,56)

func buddy(x,y,color=SKY):
	panel(x,y,79,68,color,27,"c9faff",4)
	panel(x+6,y+10,67,45,"071932",19)
	for dx in [21,49]:
		panel(x+dx,y+21,9,17,SKY,5)
	panel(x+34,y+42,11,4,WHITE,2)
	match color:
		SUN:
			panel(x+11,y-6,57,14,SUN,8)
			for i in 3:panel(x+12+i*22,y-11,10,14,SUN,5)
		"fb8db2":
			panel(x+49,y-2,19,19,"ff81ad",8)
			panel(x+70,y-2,19,19,"ff81ad",8)
			panel(x+63,y+2,12,11,WHITE,6)
		"a7fc76":
			for i in [x-6,x+69]:panel(i,y+20,16,29,"a7fc76",7,"152539")
			panel(x+62,y+41,7,21,WHITE,4)
			panel(x+47,y+54,19,8,WHITE,4)

func letter_keys(key,left,top):
	var rows=["QWERTYUIOP","ASDFGHJKL","ZXCVBNM"]
	for j in rows.size():
		var row=rows[j]
		for i in row.length():
			var x=left+j*12+i*26
			var y=top+j*26
			var lit=row[i]==key
			panel(x,y,24,24,SUN if lit else "2a4563",6)
			text(row[i],x,y-1,24,24,16,INK if lit else WHITE)
