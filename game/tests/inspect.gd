extends SceneTree
func _initialize():
	for source in ["comet","wheel","hangar"]:
		var scene=load("res://assets/comet/"+source+".glb").instantiate()
		for child in scene.find_children("*","MeshInstance3D",true,false):
			var mats=[]
			for i in child.mesh.get_surface_count(): mats.append(child.mesh.surface_get_material(i).resource_name)
			print(child.name," ",child.position," ",mats)
		scene.free()
	quit()
