extends SceneTree
# Some cars come with a wing of their own. When the workshop puts another one on, the old one goes (visual/kit_panels.gd, bare). This finds its pieces and the boot lid under it.
# godot --headless -s tools/spoiler_find.gd  → data/spoilers.json: for each body [vertices of the surface, first, last, first, last …], and where new feet stand
const AT := {"evo9": [1.04, 1.78], "lancermid": [0.92, 1.83], "lacetti": [0.957, 1.965]}   # no part of the wing is lower or further forward
func pieces(m: ArrayMesh, id: String) -> Array:
	var out := {}; var rest := []
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[0]; var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var up := PackedInt32Array(); up.resize(v.size()); var seen := {}
		for i in v.size(): var k := (v[i] * 2000.0).round(); up[i] = seen.get(k, i); if up[i] == i: seen[k] = i
		var root := func(i: int) -> int:
			while up[i] != i: up[i] = up[up[i]]; i = up[i]
			return i
		for i in range(0, t.size(), 3): var r: int = root.call(t[i]); up[root.call(t[i + 1])] = r; up[root.call(t[i + 2])] = r
		var box := {}
		for i in v.size(): var r: int = root.call(i); var b: AABB = box.get(r, AABB(v[i], Vector3.ZERO)); box[r] = b.expand(v[i])
		var go := {}
		for r in box: var b: AABB = box[r]; if b.position.y > AT[id][0] and b.position.z > AT[id][1] and not (id == "lacetti" and m.surface_get_name(s) != "Material.006"): go[r] = true
		var list := []; var on := false
		for i in v.size():
			var g: bool = go.has(root.call(i))
			if g != on: list.append(i if g else i - 1); on = g
		if on: list.append(v.size() - 1)
		if list.size(): out[str(s)] = [v.size()] + list
		for i in range(0, t.size(), 3): if not go.has(root.call(t[i])) and maxf(v[t[i]].z, maxf(v[t[i + 1]].z, v[t[i + 2]].z)) > 1.5: rest.append([v[t[i]], v[t[i + 1]], v[t[i + 2]]])
	return [out, rest]
func deck(rest: Array, x: float, z: float) -> float:   # the highest metal there
	var y := -1.0
	for t in rest: var h: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 3, z), Vector3.DOWN, t[0], t[1], t[2]); if h != null: y = maxf(y, h.y)
	return y
func _init() -> void:
	var all := {}
	for id: String in AT:
		var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); var p := pieces(n.get_node("Body").mesh, id); var q := {"body": p[0]}; var l := "res://assets/light/%s_body.res" % id
		if ResourceLoader.exists(l): q["light"] = pieces(load(l), id)[0]
		var z0 := 1.6; var line := []
		for i in 12: line.append(snappedf(deck(p[1], 0.421, 1.70 + i * 0.05), 0.001))
		print("CAR ", id, " surfaces ", q.body.keys(), " light ", q.get("light", {}).keys(), " deck from z 1.70 by 0.05: ", line); all[id] = q
	var f := FileAccess.open("res://data/spoilers.json", FileAccess.WRITE); f.store_string(JSON.stringify(all)); f.close(); quit()
