class_name Merge
# After the corridor is built: every still mesh that shares a kind of surface is joined with its neighbours, so the card gets far
# fewer draw calls. Plain colours and wall tints move into the vertices; long strips are cut where the cells meet.
const CELL := 420.0
# [key, the colour to put into the vertices or null, a material for the joined mesh]
static func look(m: Material, coloured: bool) -> Array:
	if m is StandardMaterial3D:
		var s := m as StandardMaterial3D; var c := s.albedo_color; var bake: bool = not coloured and not s.vertex_color_use_as_albedo and s.transparency == 0 and maxf(c.r, maxf(c.g, c.b)) <= 1.0; var k := []
		for p in s.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE and not p.name in ["resource_local_to_scene", "resource_name", "resource_path", "script", "albedo_color"]:
				var v: Variant = s.get(p.name)
				if v is float and p.name in ["roughness", "metallic", "metallic_specular"] and not s.albedo_texture: v = snappedf(v, 0.1)
				k.append(v.get_instance_id() if v is Object and v else v)
		return ["s" + str(hash(k)) + ("" if bake else str(c)), c if bake else null]
	if m is ShaderMaterial:
		var s := m as ShaderMaterial; var k := [s.shader.get_instance_id()]; var tint: Variant = null
		for u in s.shader.get_shader_uniform_list():
			var v: Variant = s.get_shader_parameter(u.name)
			if u.name == "tint" and not coloured and s.shader.resource_path.ends_with("facade.gdshader") and v is Color and maxf(v.r, maxf(v.g, v.b)) <= 1.0: tint = v; continue
			k.append(v.get_instance_id() if v is Object and v else v)
		return ["m" + str(hash(k)) + str(s.render_priority), tint]
	return [str(m.get_instance_id()), null]
static func dyed(m: Material) -> Material:   # the same surface, taking its colour from the vertices
	var n: Material = m.duplicate()
	if n is StandardMaterial3D: n.albedo_color = Color.WHITE; n.vertex_color_use_as_albedo = true; n.vertex_color_is_srgb = true
	else: n.set_shader_parameter("tint", Color.WHITE)
	return n
static func run(w: Node3D) -> void:
	var g := {}; var was := 0; var now := 0; var known := {}
	for n in w.get_children():
		if n.get_class() != "MeshInstance3D" or not (n as MeshInstance3D).material_override: continue
		var m := n as MeshInstance3D
		if m.mesh.get_surface_count() != 1 or m.get_child_count(): continue
		var a := m.mesh.surface_get_arrays(0); var coloured: bool = a[Mesh.ARRAY_COLOR] != null and a[Mesh.ARRAY_COLOR].size() > 0; var mk := [m.material_override, coloured]
		if not known.has(mk): known[mk] = look(m.material_override, coloured)
		var q: Array = known[mk]; var b := m.global_transform * m.get_aabb(); var tang: bool = a[Mesh.ARRAY_TANGENT] != null and a[Mesh.ARRAY_TANGENT].size() > 0; var uv: bool = a[Mesh.ARRAY_TEX_UV] != null and a[Mesh.ARRAY_TEX_UV].size() > 0
		var uv2: bool = m.material_override is ShaderMaterial and m.material_override.shader.resource_path.contains("/home")   # their second UV says what each wall is
		if not uv2: a[Mesh.ARRAY_TEX_UV2] = null
		for x in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: a[x] = null
		if not a[Mesh.ARRAY_INDEX] or a[Mesh.ARRAY_INDEX].is_empty(): a[Mesh.ARRAY_INDEX] = PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))   # joined with a mesh that has a list of corners, one without it would silently not be drawn
		if q[1] != null:
			var c := PackedColorArray(); c.resize(a[Mesh.ARRAY_VERTEX].size()); c.fill(q[1] if m.material_override is StandardMaterial3D else (q[1] as Color).srgb_to_linear()); a[Mesh.ARRAY_COLOR] = c
		var long := maxf(b.size.x, maxf(b.size.y, b.size.z)); var end := m.visibility_range_end
		for z in [[5.0, 350.0], [18.0, 800.0], [40.0, 1500.0]]:   # small things stop where they are a few pixels
			if long <= z[0]: end = z[1] if end == 0.0 else minf(end, z[1]); break
		var base := [q[0], end, m.visibility_range_begin, m.cast_shadow, m.gi_mode, coloured, tang, uv, uv2]; was += 1
		var pieces := {}
		if b.size.x <= CELL and b.size.z <= CELL: var e := b.get_center(); pieces[Vector2i(floori(e.x / CELL), floori(e.z / CELL))] = a
		else:   # cut by triangle
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(V.size())); var part := {}; var t := m.global_transform
			for i in range(0, I.size() - 2, 3):
				var e := t * ((V[I[i]] + V[I[i + 1]] + V[I[i + 2]]) / 3.0); var k := Vector2i(floori(e.x / CELL), floori(e.z / CELL))
				if not part.has(k): part[k] = []
				part[k].append_array([I[i], I[i + 1], I[i + 2]])
			for k in part:
				var u := {}; var idx := PackedInt32Array(); var from := PackedInt32Array()
				for i in part[k]:
					if not u.has(i): u[i] = from.size(); from.append(i)
					idx.append(u[i])
				var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_INDEX] = idx
				for x in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
					if a[x] == null or a[x].size() == 0: continue
					var z: Variant = a[x].duplicate(); z.resize(from.size())
					for i in from.size(): z[i] = a[x][from[i]]
					o[x] = z
				if tang:
					var z := PackedFloat32Array(); z.resize(from.size() * 4); var T: Variant = a[Mesh.ARRAY_TANGENT]
					for i in from.size():
						for j in 4: z[i * 4 + j] = T[from[i] * 4 + j]
					o[Mesh.ARRAY_TANGENT] = z
				pieces[k] = o
		for p in pieces:
			var k := base + [p]
			if not g.has(k): g[k] = {"mat": dyed(m.material_override) if q[1] != null else m.material_override, "st": SurfaceTool.new(), "o": Vector3(p.x + 0.5, 0, p.y + 0.5) * CELL}; g[k].st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pieces[p]); g[k].st.append_from(am, 0, Transform3D(Basis.IDENTITY, -g[k].o) * m.global_transform)
		w.remove_child(m); m.free()
	var mats := {}
	for k in g:
		if not mats.has(k[0]): mats[k[0]] = g[k].mat
		var n := MeshInstance3D.new(); n.mesh = g[k].st.commit(); n.material_override = mats[k[0]]; n.position = g[k].o; n.visibility_range_end = k[1] + (CELL * 0.5 if k[1] > 0 else 0.0); n.visibility_range_begin = k[2]; n.cast_shadow = k[3]; n.gi_mode = k[4]; w.add_child(n); now += 1
	print("merged %d meshes into %d, %d kinds of surface" % [was, now, mats.size()])
