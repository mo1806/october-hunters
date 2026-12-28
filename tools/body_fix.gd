extends "res://tools/far_fix.gd"
# A lighter body and lighter wheels for the lightest level: the same surfaces in the same order (their materials come from the car itself), without what nobody can see from outside.
# Args after --: names of cars. Kept in assets/light as <car>_body.res, <car>_fl.res ...
func _init() -> void:
	for id in OS.get_cmdline_user_args():
		var n: Node = (load("res://assets/cars/%s.scn" % id) as PackedScene).instantiate()
		if id in ["cerato", "carens"]: load("res://visual/kia.gd").body(n, id)
		for part in [["Body", 42000], ["FL", 2600], ["FR", 2600], ["RL", 2600], ["RR", 2600]]:
			var m := n.get_node(part[0]) as MeshInstance3D; var was := 0
			for k in m.mesh.get_surface_count(): was += m.mesh.surface_get_array_index_len(k) / 3
			if was < part[1] * 1.35: continue
			var o := thin(m.mesh, part[1], part[0] == "Body"); var now := 0
			for k in o.get_surface_count(): now += o.surface_get_array_index_len(k) / 3
			print("BODY ", id, " ", part[0], " ", was, " -> ", now, " save ", ResourceSaver.save(o, "res://assets/light/%s_%s.res" % [id, part[0].to_lower()], ResourceSaver.FLAG_COMPRESS))
		n.free()
	quit()
func thin(mesh: Mesh, goal: int, body: bool) -> ArrayMesh:
	var ars := []; var V := PackedVector3Array(); var I := PackedInt32Array(); var from := []   # everything in one list, to see what hides what; panes hide nothing
	for k in mesh.get_surface_count():
		var ar := mesh.surface_get_arrays(k); ars.append(ar); from.append(I.size())
		if (mesh.surface_get_material(k) as Material).get_meta("kind", "") == "glass": continue
		var at := V.size(); V.append_array(ar[0])
		for j in ar[Mesh.ARRAY_INDEX]: I.append(j + at)
	from.append(I.size()); var keep := PackedByteArray(); keep.resize(I.size() / 3); keep.fill(1)
	if body:
		keep.fill(0); var mark := {}
		var s := seen(V, I); var p := 0   # `seen` keeps the order
		for t in range(0, I.size(), 3):
			if p < s.size() and s[p] == I[t] and s[p + 1] == I[t + 1] and s[p + 2] == I[t + 2]: keep[t / 3] = 1; p += 3
	var best := []
	for cell in [0.005, 0.007, 0.009, 0.011, 0.013, 0.015, 0.018, 0.021, 0.025, 0.03]:
		best = []; var all := 0
		for k in ars.size():
			var ar: Array = ars[k]; var vs: PackedVector3Array = ar[0]; var ns: PackedVector3Array = ar[1]; var uv: Variant = ar[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]; var glass: bool = from[k] == from[k + 1]
			var pos := {}; var key := {}; var to := PackedInt32Array(); to.resize(vs.size()); to.fill(-1); var spot := PackedInt32Array(); spot.resize(vs.size()); var used := PackedInt32Array(); var out := PackedInt32Array(); var had := {}
			for t in range(0, ix.size(), 3):
				if not glass and not keep[(from[k] + t) / 3]: continue
				var q := [0, 0, 0]
				for h in 3:
					var i := ix[t + h]
					if to[i] < 0:
						var c := Vector3i((vs[i] / (0.002 if glass else cell)).round())
						if not pos.has(c): pos[c] = i   # all points of one small cube move to the first of them
						spot[i] = pos[c]; var kk := [c, Vector3i((ns[i] * 1.6).round()), Vector2i((uv[i] * 48.0).round()) if uv else Vector2i.ZERO]
						if not key.has(kk): key[kk] = used.size(); used.append(i)
						to[i] = key[kk]
					q[h] = i
				var a := spot[q[0]]; var b := spot[q[1]]; var c2 := spot[q[2]]
				if a == b or b == c2 or a == c2: continue
				var so := [a, b, c2]; so.sort(); var sk := Vector3i(so[0], so[1], so[2])
				if had.has(sk):   # panels made of two skins, one facing in: the one facing out stays
					var mid := (vs[a] + vs[b] + vs[c2]) / 3.0 - Vector3(0, 0.7 if body else 0.0, 0); mid.z *= 0.45
					if (vs[c2] - vs[a]).cross(vs[b] - vs[a]).dot(mid) > 0.0: var w: int = had[sk]; out[w] = to[q[0]]; out[w + 1] = to[q[1]]; out[w + 2] = to[q[2]]
					continue
				had[sk] = out.size(); out.append(to[q[0]]); out.append(to[q[1]]); out.append(to[q[2]])
			all += out.size() / 3; best.append([used, out, spot])
		if all <= goal: print("   cube ", cell); break
	var o := ArrayMesh.new()
	for k in ars.size():
		var ar: Array = ars[k]; var used: PackedInt32Array = best[k][0]; var out: PackedInt32Array = best[k][1]; var spot: PackedInt32Array = best[k][2]; var nw := []; nw.resize(Mesh.ARRAY_MAX)
		if out.is_empty(): used = PackedInt32Array([0]); out = PackedInt32Array([0, 0, 0])   # the surfaces keep their numbers
		for h in [0, 1, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
			if ar[h] == null: continue
			var src: Variant = ar[h]; var dst: Variant = src.duplicate(); dst.resize(used.size())
			for i in used.size(): dst[i] = src[spot[used[i]] if h == 0 and best[k][1].size() else used[i]]
			nw[h] = dst
		if ar[Mesh.ARRAY_TANGENT] != null:
			var ta: PackedFloat32Array = ar[Mesh.ARRAY_TANGENT]; var td := PackedFloat32Array(); td.resize(used.size() * 4)
			for i in used.size(): for h in 4: td[i * 4 + h] = ta[used[i] * 4 + h]
			nw[Mesh.ARRAY_TANGENT] = td
		nw[Mesh.ARRAY_INDEX] = out; o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, nw, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return o
