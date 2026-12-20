extends SceneTree
# In-engine capture, with synthetic local inputs. Rendered by Godot Movie Maker.
var g
func _initialize():run.call_deferred()
func hold(n):
	for i in n:
		await process_frame
		RenderingServer.force_draw(false)
func run():
	g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	var w=g.world
	await hold(24)
	g.open_garage()
	g.free_key(KEY_A)
	g.free_key(KEY_S)
	g.free_key(KEY_D)
	for i in 75:
		w.orbit=2.42-.87*sin(i/75.*PI)
		await hold(1)
	g.play()
	await hold(39)
	g.attempt("A")
	await hold(67)
	g.garage.select("track")
	g.garage.drive.level=2
	g.garage.decline()
	g.keys.held[KEY_SPACE]=true
	await hold(133)
	g.keys.clear()
	g.garage.select("city")
	g.garage.drive.level=4
	g.garage.decline()
	w.driver.rotation.y=PI
	w.camera_step()
	g.keys.held[KEY_W]=true
	await hold(94)
	g.keys.clear()
	g.garage.select("stunt")
	g.garage.drive.level=2
	g.garage.decline()
	g.keys.held[KEY_SPACE]=true
	await hold(166)
	g.keys.clear()
	g.garage.select("base")
	g.garage.robot("auto")
	await hold(136)
	for i in 66:
		w.orbit=2.85-1.45*sin(i/66.*PI)
		await hold(1)
	g.garage.robot("auto")
	await hold(127)
	assert(w.car.fraction==0 and not w.car.mech.visible)
	print("Returned to car at ",Engine.get_process_frames())
	g.quit()
