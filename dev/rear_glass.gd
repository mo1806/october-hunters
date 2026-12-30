extends SceneTree
# Measures the rear window of every car a player can own, for the club logo (visual/logo.gd). Writes data/rear_glass.json. Run again after adding a car:
# godot --headless --script res://dev/rear_glass.gd [-- id…]
# runs = the same for the corners, from "low" upwards: [from, to] beside the middle, also where a brake lamp sits in the middle of the upper edge
# at = middle of the window, up = up the glass, wide = half its width every STEP from "from" upwards, bow = how it bulges: u^0,2,4,6 times v^0..3
const STEP := 0.02
const HOLE := {"x5m": [Vector2(1.285, 2.34), Vector2(1.60, 2.05)]}   # models without a rear window: lower and upper edge of the opening [height, along the car]; the game puts a pane there
static func terms(u: float, v: float) -> PackedFloat64Array:
	var o := PackedFloat64Array()
	for i in 4: for j in 4: o.append(pow(u * 1.5, i * 2) * pow(v * 2.5, j))
	return o
static func solve(rows: Array, y: PackedFloat64Array) -> PackedFloat64Array:   # least squares
	var n := 16; var m := []
	for i in n:
		var r := PackedFloat64Array(); r.resize(n + 1); r[i] = 1e-4; m.append(r)
	for k in rows.size():
		var a: PackedFloat64Array = rows[k]
		for i in n:
			for j in n: m[i][j] += a[i] * a[j]
			m[i][n] += a[i] * y[k]
	for i in n:
		var p := i
		for r in range(i + 1, n): if absf(m[r][i]) > absf(m[p][i]): p = r
		var t = m[i]; m[i] = m[p]; m[p] = t
		for r in n:
			if r == i: continue
			var f: float = m[r][i] / m[i][i]
			for c in range(i, n + 1): m[r][c] -= f * m[i][c]
	var o := PackedFloat64Array()
	for i in n: o.append(m[i][n] / m[i][i])
	return o
func _init() -> void:
	var F := "res://data/rear_glass.json"; var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(F)) if FileAccess.file_exists(F) else {}
	var ids := Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = Garage.SPECS.keys()
	for id: String in ids:
		var q := hole(id) if HOLE.has(id) else measure(id)
		if q.is_empty(): print("NONE ", id); all.erase(id)
		else: all[id] = q
	var w := FileAccess.open(F, FileAccess.WRITE); w.store_string(JSON.stringify(all)); w.close(); print("DONE ", all.size()); quit()
func measure(id: String, turned := 1.0) -> Dictionary:   # turned -1: a model whose glass faces inwards
	var n: Node3D = (load("res://assets/cars/%s.scn" % id) as PackedScene).instantiate(); var b: MeshInstance3D = n.get_node("Body"); var size: Vector3 = n.get_meta("size")
	var sum := Vector3.ZERO; var mid := Vector3.ZERO; var area := 0.0; var tris := []   # [a, b, c, is glass]
	for i in b.mesh.get_surface_count():
		var mat := b.mesh.surface_get_material(i); var pane: bool = mat and mat.get_meta("kind", "") == "glass"
		var a := b.mesh.surface_get_arrays(i); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, I.size(), 3):
			var p := V[I[t]]; var q := V[I[t + 1]]; var r := V[I[t + 2]]; var c := (p + q + r) / 3.0
			if c.z < 0.2 or c.y < size.y * 0.42 or absf(c.x) > 0.95: continue
			var g := pane; var m := (N[I[t]] + N[I[t + 1]] + N[I[t + 2]]).normalized() * turned
			tris.append([p, q, r, g])
			if g and m.z > 0.25 and absf(m.x) < 0.5 and m.y > -0.2 and absf(c.x) < 0.6 and c.y > size.y * 0.56: var s := (q - p).cross(r - p).length() * 0.5; sum += m * s; mid += c * s; area += s
	if area < 0.08 and turned > 0.0: n.free(); return measure(id, -1.0)
	if area < 0.08:
		for i in b.mesh.get_surface_count(): var mt := b.mesh.surface_get_material(i); print("  ", id, " piece ", i, " ", b.mesh.surface_get_name(i), " ", mt.get_meta("kind", "?") if mt else "none", " ", b.mesh.surface_get_array_len(i))
		print("  glass at the back %.3f m2 of %d faces" % [area, tris.filter(func(t): return t[3]).size()])
		n.free(); return {}
	n.free()
	var o := mid / area; o.x = 0.0; var nn := Vector3(0, sum.y, sum.z).normalized(); var up := Vector3(0, nn.z, -nn.y)
	var U := 45; var W := 30; var glass := {}; var solid := {}   # height over the plane of the outermost glass and of whatever else, on the grid
	for t in tris:
		var P := []; for k in 3: var d: Vector3 = t[k] - o; P.append(Vector3(d.x, d.dot(up), d.dot(nn)))
		var u0 := ceili(minf(P[0].x, minf(P[1].x, P[2].x)) / STEP); var u1 := floori(maxf(P[0].x, maxf(P[1].x, P[2].x)) / STEP); var v0 := ceili(minf(P[0].y, minf(P[1].y, P[2].y)) / STEP); var v1 := floori(maxf(P[0].y, maxf(P[1].y, P[2].y)) / STEP)
		var den: float = (P[1].y - P[2].y) * (P[0].x - P[2].x) + (P[2].x - P[1].x) * (P[0].y - P[2].y)
		if absf(den) < 1e-9: continue
		for iu in range(maxi(u0, -U), mini(u1, U) + 1): for iv in range(maxi(v0, -W), mini(v1, W) + 1):
			var x := iu * STEP; var y := iv * STEP; var a: float = ((P[1].y - P[2].y) * (x - P[2].x) + (P[2].x - P[1].x) * (y - P[2].y)) / den; var c: float = ((P[2].y - P[0].y) * (x - P[2].x) + (P[0].x - P[2].x) * (y - P[2].y)) / den
			if a < -1e-5 or c < -1e-5 or a + c > 1.00001: continue
			var h: float = a * P[0].z + c * P[1].z + (1.0 - a - c) * P[2].z; var k := Vector2i(iu, iv)
			if h < -0.30 or h > 0.30: continue
			var to: Dictionary = glass if t[3] else solid; to[k] = maxf(to.get(k, -9.0), h)
	var free := {}
	for k in glass: if solid.get(k, -9.0) < glass[k] + 0.001 and absf(glass[k]) < 0.16: free[k] = true
	var shut := {}   # thin things over the glass (wiper, heating wires) do not end the window
	for k in glass:
		if free.has(k): shut[k] = true; continue
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var one := false; var two := false
			for j in range(1, 3): one = one or free.has(k + d * j); two = two or free.has(k - d * j)
			if one and two: shut[k] = true
	var wide := {}
	for iv in range(-W, W + 1):
		var l := 0; var r := 0
		if not shut.has(Vector2i(0, iv)): continue
		while shut.has(Vector2i(r + 1, iv)): r += 1
		while shut.has(Vector2i(l - 1, iv)): l -= 1
		var h := mini(r, -l); if h * STEP > 0.18: wide[iv] = h * STEP
	var best := []; var run := []
	for iv in range(-W, W + 2):
		if wide.has(iv): run.append(iv)
		else:
			if run.size() > best.size(): best = run
			run = []
	if best.size() < 8: print("  short ", id, " ", best.size(), " area ", area); return {}
	var runs := {}   # the longest stretch of free glass in each row, the same on both sides
	for iv in range(-W, W + 1):
		var a := -1; var most_ := [0, -1]
		for iu in range(0, U + 2):
			if shut.has(Vector2i(iu, iv)) and shut.has(Vector2i(-iu, iv)):
				if a < 0: a = iu
			elif a >= 0:
				if iu - 1 - a > most_[1] - most_[0]: most_ = [a, iu - 1]
				a = -1
		if most_[1] - most_[0] >= 4: runs[iv] = most_
	var lo: int = best[0]; var hi: int = best[-1]
	while runs.has(hi + 1): hi += 1
	var side := []; for iv in range(lo, hi + 1): var r: Array = runs.get(iv, [0, roundi(wide.get(iv, 0.0) / STEP)]); side.append([snappedf(r[0] * STEP, 0.001), snappedf(r[1] * STEP, 0.001)])
	var rows := []; var ys := PackedFloat64Array()
	for iv in range(lo, hi + 1): for iu in range(-U, U + 1): var k := Vector2i(iu, iv); if glass.has(k) and shut.has(k) and absf(iu) * STEP <= side[iv - lo][1] + 0.001: rows.append(terms(iu * STEP, iv * STEP)); ys.append(glass[k])
	var bow := solve(rows, ys); var most := 0.0; var mean := 0.0
	for i in rows.size():
		var e := -ys[i]; for j in 16: e += rows[i][j] * bow[j]
		most = maxf(most, -e); mean += absf(e) / rows.size()
	print("%-10s tall %.2f wide %.2f..%.2f corner rows %+d%+d slope %.0f  off by %.1f mm, glass above at most %.1f mm" % [id, best.size() * STEP, wide[best[0]] * 2, wide[best[-1]] * 2, best[0] - lo, hi - best[-1], rad_to_deg(acos(nn.y)), mean * 1000, most * 1000])
	return {"at": [snappedf(o.y, 0.001), snappedf(o.z, 0.001)], "up": [snappedf(up.y, 0.0001), snappedf(up.z, 0.0001)], "lift": snappedf(clampf(most, 0.001, 0.012) + 0.002, 0.0001), "low": snappedf(lo * STEP, 0.001), "runs": side, "from": snappedf(best[0] * STEP, 0.001), "wide": best.map(func(v): return snappedf(wide[v], 0.001)), "bow": Array(bow).map(func(v): return snappedf(v, 0.00001))}
func hole(id: String) -> Dictionary:
	var n: Node3D = (load("res://assets/cars/%s.scn" % id) as PackedScene).instantiate(); var b: MeshInstance3D = n.get_node("Body"); var e: Array = HOLE[id]
	var o := Vector3(0, (e[0].x + e[1].x) * 0.5, (e[0].y + e[1].y) * 0.5); var up := Vector3(0, e[1].x - e[0].x, e[1].y - e[0].y).normalized(); var nn := Vector3(0, -up.z, up.y); var skin := {}
	for i in b.mesh.get_surface_count():
		var a := b.mesh.surface_get_arrays(i); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, I.size(), 3):
			var q := [V[I[t]], V[I[t + 1]], V[I[t + 2]]]
			if q[0].z < 1.2 or q[0].y < 1.0: continue
			var m := maxi(1, ceili(maxf(q[0].distance_to(q[1]), maxf(q[1].distance_to(q[2]), q[2].distance_to(q[0]))) / 0.01))
			for j in m + 1: for k in m + 1 - j:
				var d: Vector3 = q[0] + (q[1] - q[0]) * j / m + (q[2] - q[0]) * k / m - o; var h := d.dot(nn); var c := Vector2i(roundi(d.x / STEP), roundi(d.dot(up) / STEP))
				if h > -0.16 and h < 0.1: skin[c] = maxf(skin.get(c, -9.0), h)
	n.free()
	var wide := []; var from := 0; var rows := []; var ys := PackedFloat64Array(); var iv := 0
	while not skin.has(Vector2i(0, iv - 1)): iv -= 1; if iv < -20: return {}
	from = iv
	while not skin.has(Vector2i(0, iv)) and iv < 20:
		var r := 0; var l := 0
		while not skin.has(Vector2i(r + 1, iv)) and r < 45: r += 1
		while not skin.has(Vector2i(l - 1, iv)) and l > -45: l -= 1
		wide.append(mini(r, -l) * STEP)
		for iu in [r + 1, l - 1]: if skin.has(Vector2i(iu, iv)): rows.append(terms(iu * STEP, iv * STEP)); ys.append(skin[Vector2i(iu, iv)])
		iv += 1
	for iu in range(-30, 31): for y in [from - 1, iv]: if skin.has(Vector2i(iu, y)): rows.append(terms(iu * STEP, y * STEP)); ys.append(skin[Vector2i(iu, y)])
	for r in rows: for j in 16: if j not in [0, 1, 4, 5, 8]: r[j] = 0.0   # only the edge is known: a plain curve
	var bow := solve(rows, ys); var most := 0.0
	for i in rows.size():
		var h := -ys[i]; for j in 16: h += rows[i][j] * bow[j]
		most = maxf(most, absf(h))
	print("%-10s opening: tall %.2f widths %s, edge off by at most %.1f mm" % [id, wide.size() * STEP, wide, most * 1000])
	return {"at": [snappedf(o.y, 0.001), snappedf(o.z, 0.001)], "up": [snappedf(up.y, 0.0001), snappedf(up.z, 0.0001)], "lift": -0.002, "pane": true, "low": snappedf(from * STEP, 0.001), "runs": wide.map(func(v): return [0.0, snappedf(v, 0.001)]), "from": snappedf(from * STEP, 0.001), "wide": wide.map(func(v): return snappedf(v, 0.001)), "bow": Array(bow).map(func(v): return snappedf(v, 0.00001))}
