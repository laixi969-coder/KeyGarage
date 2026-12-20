extends SceneTree
func _initialize():run.call_deferred()

# Render both home illustrations from the same assets used during play.
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	g.ui.clear()
	var w=g.world
	w.cam.fov=36.5
	var side=w.cam.basis.x
	w.cam.position+=side*.31
	w.driver.position=-1.02*side
	var bike=preload("res://motorcycle.gd").new()
	w.scenery.add_child(bike)
	bike.rider.hide()
	bike.style({"rim":1,"wings":true},Color("03d7ff"))
	w.car.swap(bike,"Paint",bike.paint)
	w.car.swap(bike,"MotoRim",bike.rims)
	bike.position=side*1.94+w.cam.basis.z*.57
	bike.rotation.y=.27
	await g.capture("cars")
	w.scenery.free()
	w.scenery=Node3D.new()
	w.add_child(w.scenery)
	var scene=preload("res://palace_stage.gd").new()
	w.scenery.add_child(scene)
	scene.show_room(w,{"built":9,"roof":0,"meal":1,"food":1,"sleep":0,"dress":0,"hair":0,"crown":0,"cheek":1,"lips":0,"sticker":1},"build")
	scene.doll.show()
	scene.doll.scale=Vector3.ONE*.85
	scene.doll.position=Vector3(-3.65,.13,2.73)
	scene.doll.rotation.y=.21
	await g.capture("castle")
	quit()
