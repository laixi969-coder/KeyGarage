extends TextureRect
# Only the garage can mutate a child's outfit. Both copies in the showroom
# take an independent snapshot of the same paint, parts and rig.
var view:SubViewport
var w
var right

func present(profile,home,low):
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	if DisplayServer.get_name()=="headless":return
	view=SubViewport.new()
	view.own_world_3d=true
	view.size=Vector2i(800,500) if home else Vector2i(1280,800)
	view.msaa_3d=Viewport.MSAA_DISABLED if low else Viewport.MSAA_4X
	add_child(view)
	texture=view.get_texture()
	w=preload("res://world.gd").new()
	w.low=low
	view.add_child(w)
	var spec=profile.duplicate(true)
	if home:spec.bike.selected=false
	w.enter("garage",spec)
	right=preload("res://vehicle.gd").new()
	w.scenery.add_child(right)
	if home:spec.bike.selected=true
	right.style(spec)
	right.enter_zone("garage")
	if not home:
		right.reset_parts()
		right.pose(1.)
	for m in right.find_children("*","GeometryInstance3D",true,false):m.layers=2
	right.shadow.layers=4
	var left=w.car
	left.position=Vector3(1.95 if home else 2.17,0,.37)
	right.position=Vector3(-2.02,0,.06)
	w.cam.position=Vector3(0,1.51 if home else 1.36,-7.96)
	w.cam.look_at(Vector3(0,1.03 if home else 2.36,0))
	w.cam.fov=39. if home else 48.7
	left.rotation.y=.985 if left.biking else .957
	right.rotation.y=-.985 if home else .182
	if not home and left.biking:
		left.scale=Vector3.ONE*1.245
		left.position.z=.16
	w.reflect_camera()
	# Let the planar reflection and the probe settle. A static menu needs no
	# more frames until the next change of vehicle, outfit or profile.
	for i in 4:
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if w.mirror:w.mirror.get_parent().render_target_update_mode=SubViewport.UPDATE_DISABLED
