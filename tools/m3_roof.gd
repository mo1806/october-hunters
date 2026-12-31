extends SceneTree
# The M3's own roof is a carbon panel that ends in rags far from both windows. The F30 is the same shell with a whole roof: it is taken from there, in the M3's measures.
# godot --headless -s tools/m3_roof.gd  → assets/cabin/f80_roof.res (visual/bmw_kit.gd, roof)
func _init() -> void:
	var P: Dictionary = preload("res://visual/bmw_kit.gd").PLACE; var n: Node3D = load("res://assets/cars/f30.scn").instantiate(); var m: ArrayMesh = n.get_node("Body").mesh; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := 0; var box := AABB()
	for s in m.get_surface_count():
		if m.surface_get_name(s) != "paint": continue
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[0]; var u: PackedVector3Array = a[1]; var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in v.size(): v[i] = (v[i] / P.f30[0] + P.f30[1] - P.f80[1]) * P.f80[0]
		for i in range(0, t.size(), 3):
			var mid := (v[t[i]] + v[t[i + 1]] + v[t[i + 2]]) / 3.0
			if mid.y < 1.17 or absf(mid.x) > 0.565 or u[t[i]].y + u[t[i + 1]].y + u[t[i + 2]].y < 1.8: continue
			for k in 3: st.set_normal(u[t[i + k]]); st.set_uv(Vector2.ZERO); st.add_vertex(v[t[i + k]])
			box = AABB(mid, Vector3.ZERO) if c == 0 else box.expand(mid); c += 1
	st.index(); var o := st.commit(); print("ROOF ", c, " ", box, " ", ResourceSaver.save(o, "res://assets/cabin/f80_roof.res", ResourceSaver.FLAG_COMPRESS)); quit()
