extends SceneTree
# The models of the 340i and the M3 carry two exhausts one inside the other: their own chrome pipes and the black ones of a kit. The black ones go. Run once on assets/cars/f30.scn, f80.scn and
# their light bodies: godot --headless -s tools/bmw_pipes.gd   (triangles are folded to nothing, as in tools/wheel_fix.gd; running it again changes nothing)
func _init() -> void:
	for id: String in ["f30", "f80"]:
		var f := "res://assets/cars/%s.scn" % id; var n: Node3D = (ResourceLoader.load(f, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate(); var b: MeshInstance3D = n.get_node("Body"); b.mesh = clean(id, b.mesh)
		var ps := PackedScene.new(); ps.pack(n); print("SAVED ", id, " ", ResourceSaver.save(ps, f, ResourceSaver.FLAG_COMPRESS)); var l := "res://assets/light/%s_body.res" % id
		if ResourceLoader.exists(l): print("  light ", ResourceSaver.save(clean(id, ResourceLoader.load(l, "", ResourceLoader.CACHE_MODE_IGNORE)), l, ResourceSaver.FLAG_COMPRESS))
	quit()
func clean(id: String, m: ArrayMesh) -> ArrayMesh:
	var all: Array = m.get("_surfaces"); var o := ArrayMesh.new()
	for s in all.size():
		var thick: bool = m.surface_get_name(s) == "chrome"   # of the M3: a third one, wide, across both, and on the left once more, crooked
		if m.surface_get_name(s) != "black" and not thick: continue
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[0]; var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var up := PackedInt32Array(); up.resize(v.size()); var seen := {}
		for i in v.size(): var k := (v[i] * 2000.0).round(); up[i] = seen.get(k, i); if up[i] == i: seen[k] = i
		var root := func(i: int) -> int:
			while up[i] != i: up[i] = up[up[i]]; i = up[i]
			return i
		for i in range(0, t.size(), 3): var r: int = root.call(t[i]); up[root.call(t[i + 1])] = r; up[root.call(t[i + 2])] = r
		var box := {}; var go := PackedByteArray(); go.resize(v.size()); var c := 0
		for i in v.size(): var r: int = root.call(i); var b: AABB = box.get(r, AABB(v[i], Vector3.ZERO)); box[r] = b.expand(v[i])
		for i in v.size():
			var b: AABB = box[root.call(i)]; var x := absf(b.get_center().x)
			if thick:
				if id == "f80" and x > 0.28 and x < 0.36 and b.size.x > 0.13 and b.size.x < 0.25 and b.position.y > 0.20 and b.end.y < 0.39 and b.end.z > 2.25 and b.end.z < 2.36: go[i] = 1; c += 1
				continue
			if x > 0.24 and x < 0.42 and b.size.x < 0.13 and b.size.x > 0.05 and b.position.y > 0.24 and b.end.y < 0.37 and b.position.z > 2.05 and b.end.z < 2.34: go[i] = 1; c += 1
		print("  ", id, " vertices folded ", c)
		if all[s].has("index_data"): all[s].index_data = fold(all[s].index_data, go, v.size())
		if all[s].has("lods"):
			var l: Array = all[s].lods
			for h in l.size():
				if l[h] is PackedByteArray: l[h] = fold(l[h], go, v.size())
	o.set("_surfaces", all); for q in m.get_meta_list(): o.set_meta(q, m.get_meta(q))
	return o
func fold(d: PackedByteArray, go: PackedByteArray, count: int) -> PackedByteArray:
	var w := 2 if count <= 65536 else 4
	for t in range(0, d.size() - w * 3 + 1, w * 3):
		var i := []; for h in 3: i.append(d.decode_u16(t + h * w) if w == 2 else d.decode_u32(t + h * w))
		if not (go[i[0]] and go[i[1]] and go[i[2]]): continue
		for h in [1, 2]:
			if w == 2: d.encode_u16(t + h * w, i[0])
			else: d.encode_u32(t + h * w, i[0])
	return d
