class_name Merge
# After the corridor is built: every still mesh that shares a kind of surface is joined with its neighbours, so the card gets far
# fewer draw calls. Plain colours and wall tints move into the vertices; long strips are cut where the cells meet.
const CELL := 420.0
static func cell(m: Material) -> float:   # house fronts in bigger pieces, fewer draw calls where the processor is slow. Not what street lamps light: phones light one piece with at most eight of them
	return 1100.0 if Prefs.d.quality == 0 and m is ShaderMaterial and m.shader.resource_path.get_file().get_basename() in ["facade", "homes", "home_trim", "home_rail", "poster", "panels", "glass"] else CELL
# [key, the colour to put into the vertices or null, a material for the joined mesh]
static func look(m: Material, coloured: bool, uniforms: Dictionary) -> Array:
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
		if not uniforms.has(s.shader): uniforms[s.shader] = s.shader.get_shader_uniform_list()
		for u in uniforms[s.shader]:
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
static func arrays_of(m: MeshInstance3D, shapes: Dictionary) -> Array:          # corners of the ready-made shapes, by their sizes: asking the card for them is slow
	if m.has_meta("arrays"): return m.get_meta("arrays")
	if not m.mesh is PrimitiveMesh:
		if not shapes.has(m.mesh): shapes[m.mesh] = m.mesh.surface_get_arrays(0)
		return (shapes[m.mesh] as Array).duplicate()
	var k := m.mesh.get_class()
	for p in m.mesh.get_property_list(): if p.usage & PROPERTY_USAGE_STORAGE and not p.name in ["resource_local_to_scene", "resource_name", "resource_path", "script", "material", "_surfaces", "custom_aabb"]: k += str(m.mesh.get(p.name)) + ","
	if not shapes.has(k): shapes[k] = m.mesh.surface_get_arrays(0)
	return (shapes[k] as Array).duplicate()
static func run(w: Node3D) -> void:
	# Per-piece caches release mesh arrays as soon as this merge ends.
	var shapes := {}
	var uniforms := {}
	var g := {}; var was := 0; var now := 0; var known := {}
	for n in w.get_children():
		if n.get_class() != "MeshInstance3D": continue
		var m := n as MeshInstance3D; var fresh: bool = m.has_meta("arrays")
		if not fresh and (not m.mesh or not m.material_override or m.mesh.get_surface_count() != 1 or m.get_child_count()): continue
		var a := arrays_of(m, shapes); if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_VERTEX].is_empty(): w.remove_child(m); m.free(); continue
		var coloured: bool = a[Mesh.ARRAY_COLOR] != null and a[Mesh.ARRAY_COLOR].size() > 0; var mk := [m.material_override, coloured]
		if not known.has(mk): known[mk] = look(m.material_override, coloured, uniforms)
		var q: Array = known[mk]; var tang: bool = a[Mesh.ARRAY_TANGENT] != null and a[Mesh.ARRAY_TANGENT].size() > 0; var uv: bool = a[Mesh.ARRAY_TEX_UV] != null and a[Mesh.ARRAY_TEX_UV].size() > 0
		var uv2: bool = m.material_override is ShaderMaterial and m.material_override.shader.resource_path.contains("/home")   # their second UV says what each wall is
		if m.material_override is StandardMaterial3D:   # plain colours read no picture, and pictures laid on by the place in the world need no UV
			var sm: StandardMaterial3D = m.material_override; var bare := not sm.albedo_texture and not sm.normal_enabled and not sm.roughness_texture and not sm.ao_enabled and not sm.emission_texture
			if bare or sm.uv1_triplanar: uv = false; tang = false
		# everything into the piece's own frame, and into plain triangles without a list of corners
		var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var T: Variant = a[Mesh.ARRAY_TANGENT] if tang else null; var U: Variant = a[Mesh.ARRAY_TEX_UV] if uv else null; var U2: Variant = a[Mesh.ARRAY_TEX_UV2] if uv2 else null; var C: Variant = a[Mesh.ARRAY_COLOR] if coloured else null
		if m.transform != Transform3D.IDENTITY:
			V = m.transform * V; var turn := Transform3D(m.transform.basis.inverse().transposed(), Vector3.ZERO); N = turn * N
			if m.transform.basis.get_scale() != Vector3.ONE: for i in N.size(): N[i] = N[i].normalized()
			if tang: for i in V.size(): var x := (m.transform.basis * Vector3(T[i * 4], T[i * 4 + 1], T[i * 4 + 2])).normalized(); T[i * 4] = x.x; T[i * 4 + 1] = x.y; T[i * 4 + 2] = x.z
		var I: Variant = a[Mesh.ARRAY_INDEX]
		if I != null and I.size():
			V = _deal(V, I); N = _deal(N, I); U = _deal(U, I); U2 = _deal(U2, I); C = _deal(C, I); T = _deal4(T, I)
		if q[1] != null: C = PackedColorArray(); C.resize(V.size()); C.fill(q[1] if m.material_override is StandardMaterial3D else (q[1] as Color).srgb_to_linear())
		var b := AABB(V[0], Vector3.ZERO); for i in range(0, V.size(), 1 if V.size() < 600 else 3): b = b.expand(V[i])
		var long := maxf(b.size.x, maxf(b.size.y, b.size.z)); var end := m.visibility_range_end
		for z in [[5.0, 350.0], [18.0, 800.0], [40.0, 1500.0]]:   # small things stop where they are a few pixels
			if long <= z[0]: end = z[1] if end == 0.0 else minf(end, z[1]); break
		var base := [q[0], end, m.visibility_range_begin, m.cast_shadow, m.gi_mode, coloured, tang, uv, uv2]; was += 1; var parts := {}
		var CL := cell(m.material_override)
		if b.size.x <= CL and b.size.z <= CL: var e := b.get_center(); parts[Vector2i(floori(e.x / CL), floori(e.z / CL))] = [[0, V.size()]]
		else:   # cut where the cells meet: runs of triangles that follow each other in one cell
			var last := Vector2i(1 << 30, 0); var from := 0
			for i in range(0, V.size() + 1, 3):
				var k := Vector2i(1 << 30, 1)
				if i < V.size(): var e := (V[i] + V[i + 1] + V[i + 2]) / 3.0; k = Vector2i(floori(e.x / CL), floori(e.z / CL))
				if k == last: continue
				if i > from:
					if not parts.has(last): parts[last] = []
					parts[last].append([from, i])
				last = k; from = i
		for p: Vector2i in parts:
			var k := base + [p]
			if not g.has(k): g[k] = {"mat": dyed(m.material_override) if q[1] != null else m.material_override, "o": Vector3(p.x + 0.5, 0, p.y + 0.5) * CL, "V": PackedVector3Array(), "N": PackedVector3Array(), "C": PackedColorArray(), "U": PackedVector2Array(), "U2": PackedVector2Array(), "T": PackedFloat32Array()}
			var o: Dictionary = g[k]
			for r: Array in parts[p]:
				var all: bool = r[0] == 0 and r[1] == V.size(); o.V.append_array(V if all else V.slice(r[0], r[1])); o.N.append_array(N if all else N.slice(r[0], r[1]))
				if C != null: o.C.append_array(C if all else C.slice(r[0], r[1]))
				if uv: o.U.append_array(U if all else U.slice(r[0], r[1]))
				if uv2: o.U2.append_array(U2 if all else U2.slice(r[0], r[1]))
				if tang: o.T.append_array(T if all else T.slice(r[0] * 4, r[1] * 4))
		w.remove_child(m); m.free()
	# Each job owns one cell's arrays. Keep scene objects and uploads on this
	# thread, in the original order. Limit concurrent SurfaceTool scratch buffers.
	var mats := {}
	for k in g:
		if not mats.has(k[0]): mats[k[0]] = g[k].mat
		g[k].erase("mat")
	var groups := g.values()
	# Two jobs only behind the loading screen: the pool ignores this thread's low priority and would take time from the driving.
	prepare(groups, w.world.hold and OS.get_processor_count() >= 6 and groups.size() >= 64)
	for k in g:
		var o: Dictionary = g[k]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o.arrays, [], {}, o.flags)
		o.clear()
		var CL := cell(mats[k[0]]); var n := MeshInstance3D.new(); n.mesh = am; n.material_override = mats[k[0]]; n.position = Vector3(k[-1].x + 0.5, 0, k[-1].y + 0.5) * CL; n.visibility_range_end = k[1] + (CL * 0.5 if k[1] > 0 else 0.0); n.visibility_range_begin = k[2]; n.cast_shadow = k[3]; n.gi_mode = k[4]; w.add_child(n); now += 1
	print("merged %d meshes into %d, %d kinds of surface" % [was, now, mats.size()])
static func prepare(groups: Array, parallel: bool) -> void:
	if parallel and not groups.is_empty():
		var job := WorkerThreadPool.add_group_task(_prepare_cell.bind(groups), groups.size(), 2, false, "Road vertices")
		WorkerThreadPool.wait_for_group_task_completion(job)
	else:
		for i in groups.size(): _prepare_cell(i, groups)

static func _prepare_cell(i: int, groups: Array) -> void:
	var o: Dictionary = groups[i]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY, -o.o) * (o.V as PackedVector3Array)
	a[Mesh.ARRAY_NORMAL] = o.N
	if o.C.size(): a[Mesh.ARRAY_COLOR] = o.C
	if o.U.size(): a[Mesh.ARRAY_TEX_UV] = o.U
	if o.U2.size(): a[Mesh.ARRAY_TEX_UV2] = o.U2
	if o.T.size(): a[Mesh.ARRAY_TANGENT] = o.T
	o.clear()
	o.arrays = indexed(a)
	o.flags = compression(o.arrays)

# Long road UVs need the original precision.
static func compression(a: Array) -> int:
	for channel in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[channel] == null: continue
		var uv: PackedVector2Array = a[channel]
		for coord in uv:
			if absf(coord.x) >= 140.0 or absf(coord.y) >= 140.0: return 0
	return Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
static func _deal(a: Variant, I: PackedInt32Array) -> Variant:
	if a == null: return null
	var o: Variant = a.duplicate(); o.resize(I.size())
	for i in I.size(): o[i] = a[I[i]]
	return o
static func _deal4(a: Variant, I: PackedInt32Array) -> Variant:
	if a == null: return null
	var o := PackedFloat32Array(); o.resize(I.size() * 4)
	for i in I.size(): for j in 4: o[i * 4 + j] = a[I[i] * 4 + j]
	return o

# Index after splitting so visibility and triangle order stay unchanged.
# Bound SurfaceTool scratch space and require savings even at 12 bytes/vertex.
static func indexed(a: Array) -> Array:
	var count: int = a[Mesh.ARRAY_VERTEX].size()
	if count < 96 or count > 65535 or a[Mesh.ARRAY_INDEX] != null: return a
	var tool := SurfaceTool.new()
	tool.create_from_arrays(a)
	tool.index()
	var compact := tool.commit_to_arrays()
	if compact[Mesh.ARRAY_VERTEX].size() * 6 > count * 5: return a
	return compact
