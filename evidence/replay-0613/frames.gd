extends SceneTree
var g
func _initialize():run.call_deferred()
func key(k):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)
func click(x,y):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=Vector2(x,y)
		e.global_position=e.position
		e.button_index=1
		e.pressed=down
		root.push_input(e,true)
	await process_frame
func tick(n):
	for i in n:await physics_frame
func frame(tag):
	g.set_physics_process(false)
	for i in 6: await RenderingServer.frame_post_draw
	var buttons=[]
	var focusable=0
	for c in g.ui.get_children():
		if c is Button:
			buttons.append(c.text)
			if c.focus_mode!=Control.FOCUS_NONE:focusable+=1
		if c is Label and c.text and c.get_theme_font("font").get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,c.get_theme_font_size("font_size")).x>c.size.x+1:
			print("CLIPPED ",tag," ",c.text," w=",c.size.x)
	var img=root.get_texture().get_image()
	var path="user://"+tag+".jpg"
	var err=img.save_jpg(path,.93)
	print("SCREEN ",tag," mode=",g.mode," size=",img.get_size()," buttons=",buttons.size()," focusable=",focusable," labels=",buttons," save=",err)
	g.set_physics_process(true)
func run():
	var tmp=OS.get_environment("KEYGARAGE_TEMP")
	if tmp.is_empty() or not OS.get_user_data_dir().begins_with(tmp+"/"):
		quit(1)
		return
	print("Build ",ProjectSettings.get_setting("application/config/version"),"  ",OS.get_user_data_dir())
	g=load("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await tick(18)
	await frame("home")
	key(KEY_LEFT)
	await tick(18)
	await frame("garage")
	key(KEY_TAB)
	key(KEY_RIGHT)
	print("GARAGE after Tab + Right focus=",root.gui_get_focus_owner()," mode=",g.mode)
	key(KEY_A)
	key(KEY_S)
	key(KEY_D)
	await click(1165,214)
	await frame("map")
	key(KEY_LEFT)
	key(KEY_TAB)
	key(KEY_SPACE)
	print("MAP after Left,Tab,Space focus=",root.gui_get_focus_owner()," mode=",g.mode)
	await click(217,183)
	await tick(167)
	await frame("coast")
	await tick(90)
	await frame("letter")
	key(KEY_A)
	await tick(28)
	await frame("won")
	await click(103,727)
	key(KEY_SPACE)
	await tick(3)
	await frame("wall")
	key(g.target.unicode_at(0))
	await tick(73)
	await frame("crash")
	g.open_garage()
	g.p.settings.no_class=true
	g.p.level=2
	for r in [1,2,3]:
		g.garage.select("track",r)
		await tick(361)
		await frame("road"+str(r))
		g.open_garage()
	for z in ["city","track","stunt","base","blocks"]:
		g.garage.select(z)
		if z=="base":key(KEY_SPACE)
		await tick(52 if z!="base" else 280)
		await frame(z)
		g.open_garage()
	g.p.settings.no_class=false
	await click(1158,470)
	await tick(22)
	await frame("bike")
	g.garage.select("track",3)
	await tick(147)
	await frame("bike_road")
	g.open_garage()
	g.home()
	key(KEY_RIGHT)
	await tick(42)
	await frame("castle")
	for room in ["dress","flowers","rabbit","eat"]:
		g.palace.visit(g,room)
		await tick(30)
		await frame(room)
		if room=="dress":
			await click(464,61)
			await frame("gallery")
			key(KEY_ESCAPE)
	print("END capture")
	g.quit()
