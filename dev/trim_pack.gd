extends Node
# Turns user://outline/trim.json (tools/cabin_trim.py) into assets/cabin/<id>_trim.res: sides, rubber, print on the glass, lining.
func mesh(V: PackedVector3Array, I: PackedInt32Array, N := PackedVector3Array()) -> Array:
	if N.is_empty():
		N.resize(V.size())
		for t in range(0, I.size(), 3): var n := (V[I[t + 2]] - V[I[t]]).cross(V[I[t + 1]] - V[I[t]]); for k in 3: N[I[t + k]] += n
		for k in N.size(): N[k] = N[k].normalized()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_INDEX] = I; return a
func _ready() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://outline/trim.json"))
	for id in J:
		var q: Dictionary = J[id]; var V := PackedVector3Array(); var I := PackedInt32Array(); var RV := PackedVector3Array(); var RI := PackedInt32Array(); var n: int = q.v.size()
		for e in [-1.0, 1.0]:   # the left side and its mirror image
			var b := V.size()
			for p in q.v: V.append(Vector3(p[0] * e, p[1], p[2]))
			for t in range(0, q.i.size(), 3):
				var c := [int(q.i[t]) + b, int(q.i[t + 1]) + b, int(q.i[t + 2]) + b]; var no := (V[c[2]] - V[c[0]]).cross(V[c[1]] - V[c[0]])
				if no.x * e > 0: var h: int = c[1]; c[1] = c[2]; c[2] = h
				I.append_array(PackedInt32Array(c))
			for r in q.rim:   # from the edge of the opening out to the glass, seen from both sides
				var p0: Vector3 = V[b + int(r[0])]; var p1: Vector3 = V[b + int(r[1])]; var o := Vector3(e * (q.out + 0.004), 0, 0); var k := RV.size(); RV.append_array(PackedVector3Array([p0, p1, p1 + o, p0 + o, p0, p1, p1 + o, p0 + o])); RI.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3, k + 4, k + 6, k + 5, k + 4, k + 7, k + 6]))
		if q.skin:   # models with pieces of these pillars missing: a black outer face
			var b := RV.size()
			for p in V: RV.append(p + Vector3(signf(p.x) * 0.012, 0, 0))
			for t in range(0, I.size(), 3): RI.append_array(PackedInt32Array([I[t] + b, I[t + 2] + b, I[t + 1] + b]))
		var L := PackedVector3Array(); var LI := PackedInt32Array()
		for p in q.lv: L.append(Vector3(p[0], p[1], p[2]))
		for t in range(0, q.li.size(), 3):
			var c := [int(q.li[t]), int(q.li[t + 1]), int(q.li[t + 2])]
			if ((L[c[2]] - L[c[0]]).cross(L[c[1]] - L[c[0]])).y > 0: var h: int = c[1]; c[1] = c[2]; c[2] = h
			LI.append_array(PackedInt32Array(c))
		var run: Array = []
		for p in q.band + [null]:
			if p != null: run.append(p); continue
			for k in run.size():
				var a: Array = run[k]; var b: Array = run[(k + 1) % run.size()]
				if absf(a[0][0] - b[0][0]) > 0.45: continue
				var w := RV.size()
				for s in 2: for z in [a[0], b[0], b[1], a[1]]: RV.append(Vector3(z[0], z[1], z[2]))
				RI.append_array(PackedInt32Array([w, w + 1, w + 2, w, w + 2, w + 3, w + 4, w + 6, w + 5, w + 4, w + 7, w + 6]))
			run = []
		if id == "carens":   # nothing of the lining comes through its new windscreen or back window (tools/carens_glass.gd)
			var g = preload("res://tools/carens_glass.gd").new(); g.fit = JSON.parse_string(FileAccess.get_file_as_string("res://data/carens_glass.json"))
			for a: PackedVector3Array in [V, RV, L]:
				for k in a.size():
					var p := a[k]; g.kind = "wind" if p.z < 0.0 else "rear"
					if p.y < 1.14 or absf(p.x) > (0.80 if p.z < 0.0 else 0.70) or p.y > 1.63: continue
					var z: float = g.val(p.x, p.y); if p.z < 0.0 and p.z < z + 0.022: a[k].z = z + 0.022
					elif p.z > 1.4 and p.z > z - 0.022: a[k].z = z - 0.022
			g.free()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh(V, I)); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh(L, LI)); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh(RV, RI)); m.set_meta("edge", q.edge); m.set_meta("hol", q.hol); m.set_meta("base", PackedVector3Array(q.base.map(func(p): return Vector3(p[0], p[1], p[2]))))
		if q.pane.size() == 2:   # a window the model never had
			var G := PackedVector3Array(); var GI := PackedInt32Array()
			for p in q.pane[0]: G.append(Vector3(p[0], p[1], p[2]))
			for t in range(0, q.pane[1].size(), 3): var c := [int(q.pane[1][t]), int(q.pane[1][t + 1]), int(q.pane[1][t + 2])]; GI.append_array(PackedInt32Array(c if (G[c[2]] - G[c[0]]).cross(G[c[1]] - G[c[0]]).z > 0 else [c[0], c[2], c[1]]))
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh(G, GI))
		ResourceSaver.save(m, "res://assets/cabin/%s_trim.res" % id, ResourceSaver.FLAG_COMPRESS)
	print("PACK ", J.size()); get_tree().quit()
