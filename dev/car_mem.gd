extends SceneTree
# What every traffic car holds in memory: pictures (with their format) and triangles, of the whole file and of its light pieces. Run headless.
func bytes(m: Mesh) -> int:
	var o := 0
	for k in m.get_surface_count():
		var d := RenderingServer.mesh_get_surface(m.get_rid(), k)
		for q in ["vertex_data", "attribute_data", "skin_data", "index_data"]: o += (d.get(q, PackedByteArray()) as PackedByteArray).size()
		for l in d.get("lods", []): o += (l.index_data as PackedByteArray).size()
	return o
func _init() -> void:
	var G := load("res://vehicles/garage.gd"); var tot := [0, 0, 0, 0]; var fm := {}
	for id: String in G.TRAFFIC:
		var t0 := Time.get_ticks_usec(); var p: PackedScene = load("res://assets/cars/%s.scn" % id); var n: Node = p.instantiate(); var ms := (Time.get_ticks_usec() - t0) / 1000.0; var tex := {}; var full := 0; var lite := 0; var tri := 0
		for m in n.get_children():
			if not m is MeshInstance3D: continue
			var b := bytes(m.mesh); full += b; var f := "res://assets/light/%s_%s.res" % [id, m.name.to_lower()]; lite += bytes(load(f)) if ResourceLoader.exists(f) else b
			for k in m.mesh.get_surface_count():
				tri += m.mesh.surface_get_array_index_len(k) / 3; var a: Material = m.mesh.surface_get_material(k)
				if a is ShaderMaterial:
					for u in a.shader.get_shader_uniform_list(): var v: Variant = a.get_shader_parameter(u.name); if v is Texture2D: tex[v] = u.name
		var tb := 0; var say := []
		for x: Texture2D in tex: var im := x.get_image(); var s := im.get_data_size(); tb += s; say.append("%s %s %dx%d f%d %.1f" % [tex[x], x.get_class(), im.get_width(), im.get_height(), im.get_format(), s / 1e6]); fm[im.get_format()] = fm.get(im.get_format(), 0) + s
		tot[0] += full; tot[1] += lite; tot[2] += tb; tot[3] += int(ms)
		print("CAR %-10s full %.1f MB light %.1f MB pictures %.1f MB  tris %dk  open %d ms  %s" % [id, full / 1e6, lite / 1e6, tb / 1e6, tri / 1000, ms, " | ".join(say)]); n.free()
	print("ALL full %.0f light %.0f pictures %.0f MB open %d ms formats %s" % [tot[0] / 1e6, tot[1] / 1e6, tot[2] / 1e6, tot[3], fm]); quit()
