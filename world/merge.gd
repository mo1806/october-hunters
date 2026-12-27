class_name Merge
# After the corridor is built: joins small still meshes that share a look, so the card gets far fewer draw calls.
const CELL := 260.0
static func look(m: Material) -> String:
	if m is StandardMaterial3D:
		var s := m as StandardMaterial3D
		if s.albedo_texture == null: return "f%s%.3f%.3f%.3f%d%d%d%s" % [s.albedo_color, s.roughness, s.metallic, s.metallic_specular, s.cull_mode, s.transparency, int(s.emission_enabled), s.emission if s.emission_enabled else ""]
	return str(m.get_instance_id())
static func run(w: Node3D) -> void:
	var g := {}
	for n in w.get_children():
		if n.get_class() != "MeshInstance3D" or not (n as MeshInstance3D).material_override: continue
		var m := n as MeshInstance3D
		if m.mesh.get_surface_count() != 1 or m.get_child_count(): continue
		var b := m.global_transform * m.get_aabb()
		if b.size.x > CELL * 1.6 or b.size.z > CELL * 1.6: continue
		var c := b.get_center(); var all := Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV; var f: int = (m.mesh as ArrayMesh).surface_get_format(0) & all if m.mesh is ArrayMesh else Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV
		var k := [look(m.material_override), floori(c.x / CELL), floori(c.z / CELL), m.visibility_range_end, m.visibility_range_begin, m.cast_shadow, m.gi_mode, f]
		if not g.has(k): g[k] = []
		g[k].append(m)
	var was := 0; var now := 0
	for k in g:
		var a: Array = g[k]
		if a.size() < 2: continue
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var o := Vector3(k[1] + 0.5, 0, k[2] + 0.5) * CELL
		for m: MeshInstance3D in a: st.append_from(m.mesh, 0, Transform3D(Basis.IDENTITY, -o) * m.global_transform)
		var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = a[0].material_override; n.position = o; n.visibility_range_end = k[3] + (CELL * 0.5 if k[3] > 0 else 0.0); n.visibility_range_begin = k[4]; n.cast_shadow = k[5]; n.gi_mode = k[6]; w.add_child(n)
		was += a.size(); now += 1
		for m: MeshInstance3D in a: w.remove_child(m); m.free()
	print("merged %d meshes into %d" % [was, now])
