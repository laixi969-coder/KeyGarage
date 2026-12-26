extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=preload("res://main.tscn").instantiate()
	g.qa=true
	root.add_child(g)
	await process_frame
	g.open_garage()
	g.p.settings.lock=2
	g.set_physics_process(false)
	for back in [false,true]:
		g.garage.select("track",4,3 if back else 0,back)
		var w=g.world
		var trip=w.coast
		await RenderingServer.frame_post_draw
		var grid={}
		var envelope=AABB(Vector3(-6.8,.29,-.5),Vector3(13.6,4.3,1.))
		for i in ceili(trip.length):
			var t=trip.frame(i)
			var key=Vector2i(floori(t.origin.x/10.),floori(t.origin.z/10.))
			if not grid.has(key):grid[key]=[]
			grid[key].append([t.affine_inverse(),i])
		var count=0
		var hits=0
		for batch in w.scenery.get_children():
			if not batch is MultiMeshInstance3D:continue
			var mm=batch.multimesh
			if mm.mesh is QuadMesh:continue
			var box=mm.mesh.get_aabb()
			for j in mm.instance_count:
				var xf=mm.get_instance_transform(j)
				var bounds=xf*box
				count+=1
				var collision=false
				for x in range(floori((bounds.position.x-8.)/10),1+floori((bounds.end.x+8.)/10)):
					for z in range(floori((bounds.position.z-8.)/10),1+floori((bounds.end.z+8.)/10)):
						var frames=grid.get(Vector2i(x,z))
						if not frames:continue
						for row in frames:
							if envelope.intersects((row[0]*xf)*box):
								collision=true
								if hits<8:print("Hit near ",row[1]," ",xf.origin," ",xf.basis.get_scale()," AABB ",box)
								break
						if collision:break
					if collision:break
				if collision:hits+=1
		print("SAMPLED reverse=",back," instances=",count," probes=",ceili(trip.length)," candidates=",hits)
		g.open_garage()
	quit()
