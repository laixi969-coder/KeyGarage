extends SceneTree
const Display=preload("res://display.gd")
# Deterministic viewpoints with regular user profiles, HUD and vehicle physics.
func _initialize():run.call_deferred()

func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await g.capture("frontdoor")
	g.p.actions=[KEY_A,KEY_S,KEY_D]
	g.p.paint=2
	g.p.wardrobe={"rim":2,"fin":0}
	var w=g.world
	for bike in [false,true]:
		g.p.bike={"selected":bike,"paint":5,"rim":2}
		g.open_garage()
		g.show_mode("catalog")
		var suffix="_moto" if bike else "_car"
		await g.capture("duo"+suffix)
		var sample=g.ui.get_children().filter(func(n):return n is Display)[0]
		await inspect_rig(g,sample,suffix)
		g.open_garage()
		await g.capture("motor" if bike else "super")
		g.garage.select("base")
		w.orbit=2.90
		g.garage.robot("end")
		await g.capture("finish_moto" if bike else "finish_car")
		w.orbit=2.59
		await g.capture("spark" if bike else "bot")
		g.open_garage()
		g.garage.select("track",true)
		g.set_physics_process(false)
		for i in 8:
			if bike and i!=0:continue
			w.coast.distance=w.coast.length*(i+[.464,.34,.47,.405,.582,.45,.32,.415][i])/8.
			w.coast.recenter(w)
			w.coast.advance(w,g.garage.drive,0.,0.)
			g.garage.road_info()
			await g.capture("ride" if bike else "sky"+str(i))
		g.set_physics_process(true)
	g.p.bike.selected=false
	g.open_garage()
	for zone in ["blocks","track","city","stunt"]:
		g.garage.select(zone)
		await g.capture("world_"+zone)
		g.open_garage()
	print("PASS car and motorcycle, both transformations and eight sectors rendered")
	print("PASS scenery complete")
	g.quit()

# Engineering turntable. Each axis is aligned to the local lens ray.
func inspect_rig(g,showroom,suffix):
	var w=showroom.w
	var left=w.car
	var right=showroom.right
	# The catalogue freezes after four rendered frames. Wait for it before
	# taking control, even when the first frame takes longer than capture().
	for i in 5:await RenderingServer.frame_post_draw
	left.scale=Vector3.ONE
	var seen=[]
	showroom.view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if w.mirror:w.mirror.get_parent().render_target_update_mode=SubViewport.UPDATE_ALWAYS
	for name in ["front","side","back","face","profile"]:
		if name in ["face","profile"]:
			left.hide()
			right.position=Vector3.ZERO
			right.rotation.y=.292 if name=="face" else 1.24
			w.cam.position=Vector3(0,4.193,-2.87)
			w.cam.look_at(Vector3(0,4.219,-.14))
			w.cam.fov=26.
		else:
			var turn={"front":0.,"side":PI*.5,"back":PI}[name]
			left.position.z=.86 if name=="side" else .31
			right.position.x=-2.41 if name=="side" else -2.02
			for actor in [left,right]:
				actor.rotation.y=turn+atan2(actor.position.x,actor.position.z-w.cam.position.z)
			w.cam.fov=51.
		w.reflect_camera()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		await g.capture(name+suffix)
		var frame=Image.load_from_file("user://"+name+suffix+".png")
		var signature=frame.get_region(Rect2i(frame.get_size()/4,frame.get_size()/2)).get_data()
		if seen.has(signature):
			printerr("FAIL duplicated turntable view ",name+suffix)
			quit(1)
			return
		seen.append(signature)
	print("PASS five distinct turntable views ",suffix)
