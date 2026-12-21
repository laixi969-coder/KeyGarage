extends SceneTree
var failed=false
func check(ok,label):
	if not ok:failed=true
	print("PASS " if ok else "FAIL ",label)
func _initialize():
	run.call_deferred()

func run():
	var game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	var g=game.garage
	var w=game.world
	var c=w.car
	game.p.actions=[KEY_A,KEY_S,KEY_D]
	g.select("base")
	var inside=true
	var clear=true
	var arches=[c.joints.ArchL,c.joints.ArchR]
	var panels=[]
	for arch in arches:panels.append(arch.mesh.get_faces())
	var radius=c.wheels[0].get_node("Turbine").get_aabb().size.y*.5
	for i in range(101):
		c.pose(i*.01)
		if i>0:
			for j in 2:
				var local=c.wheels[j].transform.affine_inverse()*arches[j].transform
				for v in panels[j]:
					var p=local*v
					if Vector2(p.y,p.z).length()<radius:
						clear=false
						break
		for node in c.joints.values():
			var bounds=node.transform*node.get_aabb()
			if bounds.end.y>5.1 or bounds.position.y<-.095:inside=false
	check(clear,"front shoulder guards clear both tyre radii throughout the transformation")
	check(inside,"all posed joints inside ground and head limits across 101 samples")
	c.pose(0.)
	for on in [true,false]:
		c.lamp(on)
		c.pose(.65)
		var before=c.eyes.emission_energy_multiplier
		c.pose(c.STOPS[4])
		var helmet=c.joints.Head.position.y
		c.pose(1.)
		check(absf(helmet-c.joints.Head.position.y)<.1,"helmet clears the chest before the last step")
		var lit=c.eyes.emission_energy_multiplier
		c.pose(0.)
		check(before==0. and lit>0. and c.eyes.emission_energy_multiplier==0. and c.lights_on==on,"eyes dim and original headlights return after unfolding")
	var dim=c.headlights.emission_energy_multiplier
	c.lamp(true)
	check(c.headlights.emission_energy_multiplier>dim,"lighting raises lens brightness above running lights")
	c.lamp(false)
	var ok=true
	for i in 10:
		c.slow=i%2==1
		c.destination=1
		for j in 105:c.morph(.1)
		ok=ok and c.eyes.emission_energy_multiplier>0. and c.fraction==1.
		c.destination=0
		for j in 105:c.morph(.1)
		for node in c.fixed_pose:
			ok=ok and node.transform.is_equal_approx(c.fixed_pose[node])
		c.destination=1
		g.robot("end")
		ok=ok and c.fraction==1.
		c.destination=0
		g.robot("end")
	check(ok,"10 complete reversible cycles and snaps")
	for i in 2:
		for length in [1.59,2.01]:
			var root_point=c.exhaust(i,Vector3(.18,.18,length))*Vector3(0,0,-.5)
			check(root_point.distance_to(c.to_global(Vector3(-.231+.462*i,.337,2.4345)))<.015,"car boost begins on its exhaust throughout the pulse")
	game.p.settings.no_class=true
	g.select("track")
	g.change(1)
	for i in 1600:await physics_frame
	check(g.drive.lap>0,"L2 circuit lap")
	for i in 3:g.change(1)
	check(g.drive.level==5,"L5")
	for i in 4:g.change(-1)
	check(g.drive.level==1,"L1")
	w.driver.position=Vector3(120,-2,0)
	await physics_frame
	check(w.driver.position.length()<65,"rescue")
	g.select("stunt")
	g.change(1)
	var height=0.
	for i in 265:
		await physics_frame
		height=maxf(height,w.driver.position.y)
	check(height>4.0,"take off")
	g.select("city")
	g.change(1)
	g.change(1)
	g.change(1)
	var e=InputEventKey.new()
	e.physical_keycode=KEY_A
	e.pressed=true
	game._input(e)
	game.p.settings.no_class=false
	g.letters.present(game)
	game._input(e)
	check(g.letters.first==null and g.letters.stopped(),"wait for steering release")
	e.pressed=false
	game._input(e)
	e.physical_keycode=g.letters.target.unicode_at(0)
	e.pressed=true
	game._input(e)
	check(game.mode=="free" and not g.letters.stopped(),"return to free")
	quit(int(failed))
