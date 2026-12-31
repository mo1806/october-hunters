extends SceneTree
# Pieces of the body around the exhausts. godot --headless -s tools/pipe_list.gd -- ids…
func _init() -> void:
	for id: String in OS.get_cmdline_user_args():
		var m: ArrayMesh = preload("res://visual/bmw_kit.gd").placed("f80", id) if id.begins_with("rear") else load("res://assets/cars/%s.scn" % id).instantiate().get_node("Body").mesh; print("CAR ", id)
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[0]; var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var up := PackedInt32Array(); up.resize(v.size()); var seen := {}; var tri := {}
			for i in v.size(): var k := (v[i] * 2000.0).round(); up[i] = seen.get(k, i); if up[i] == i: seen[k] = i
			var root := func(i: int) -> int:
				while up[i] != i: up[i] = up[up[i]]; i = up[i]
				return i
			for i in range(0, t.size(), 3): var r: int = root.call(t[i]); up[root.call(t[i + 1])] = r; up[root.call(t[i + 2])] = r
			var box := {}
			for i in range(0, t.size(), 3):
				if t[i] == t[i + 1] or t[i] == t[i + 2]: continue
				var r: int = root.call(t[i]); tri[r] = tri.get(r, 0) + 1
				for h in 3: var b: AABB = box.get(r, AABB(v[t[i + h]], Vector3.ZERO)); box[r] = b.expand(v[t[i + h]])
			for r in box: var b: AABB = box[r]; if b.position.z > 1.6 and b.end.z > 2.0 and b.end.y < 0.46 and minf(absf(b.position.x), absf(b.end.x)) > 0.1 and maxf(absf(b.position.x), absf(b.end.x)) < 0.75 and b.size.length() > 0.05: print("  %s tris %d x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f" % [m.surface_get_name(s), tri[r], b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z])
	quit()
