extends SceneTree
func _initialize():
	print("THEORA ",ClassDB.class_exists("VideoStreamTheora"))
	for id in ["cerato","carens"]:
		var car=Car.model(id,Color.RED).node
		print(id,car.get_meta("size"),car.get_meta("wheels"))
		for key in ["Body","FL","Far"]:
			var m=car.get_node(key)
			print(key," ",m.get_aabb())
			for i in m.mesh.get_surface_count():
				var mat=m.get_active_material(i)
				var a=m.mesh.surface_get_arrays(i)
				var v=a[0]
				var box=AABB(v[0],Vector3.ZERO)
				for pt in v: box=box.expand(pt)
				print(i," ",mat.get_meta("kind","")," ",mat.shader.resource_path.get_file()," ",mat.get_shader_parameter("col")," ",v.size()," ",box)
		car.free()
	quit()
