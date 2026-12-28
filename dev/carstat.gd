extends SceneTree
# Every car: triangles near and far, vertices, pictures inside. Run headless.
func _init() -> void:
	for f in DirAccess.get_files_at("res://assets/cars"):
		if not f.ends_with(".scn"): continue
		var n: Node = load("res://assets/cars/" + f).instantiate(); var line := f; var seen := {}
		for x in n.find_children("*", "MeshInstance3D", true, false):
			var tri := 0; var vs := 0; var l := ""
			for s in x.mesh.get_surface_count():
				var i: int = x.mesh.surface_get_array_index_len(s); tri += (i if i else x.mesh.surface_get_array_len(s)) / 3; vs += x.mesh.surface_get_array_len(s)
				var su: Dictionary = RenderingServer.mesh_get_surface(x.mesh.get_rid(), s); if x.name in [&"Body", &"Far"] and s == 0: l = str(su.get("lods", []).size())
				var mt: Material = x.mesh.surface_get_material(s)
				if mt: for p in RenderingServer.get_shader_parameter_list(mt.shader.get_rid()) if mt is ShaderMaterial else []: var t = mt.get_shader_parameter(p.name); if t is Texture2D: seen[t] = "%dx%d/%d" % [t.get_width(), t.get_height(), t.get_format() if t.has_method("get_format") else -1]
			if x.name in [&"Body", &"Far", &"Shade", &"FL"]: line += "  %s %dk(%d parts, %dk v, lods %s)" % [x.name, tri / 1000, x.mesh.get_surface_count(), vs / 1000, l]
		print("CAR ", line, " PICS ", seen.values().size(), " ", seen.values().slice(0, 8)); n.free()
	quit()
