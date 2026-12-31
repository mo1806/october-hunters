extends Node
# Windows, rubbers and pillars of the Carens made again (drawn by tools/carens/5_glass.py). DIR= folder for the exchange. Args: out = writes the points of the model there; in = puts the new parts into assets/cars/carens.scn
const CAR := "res://assets/cars/carens.scn"
func _ready() -> void:
	var dir := OS.get_environment("DIR"); var n: Node3D = (ResourceLoader.load(CAR, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate(); var b := n.get_node("Body") as MeshInstance3D; var mesh: ArrayMesh = b.mesh
	if OS.get_cmdline_user_args()[0] == "out":
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			for k in [[0, "v"], [1, "n"], [Mesh.ARRAY_TEX_UV, "u"], [Mesh.ARRAY_INDEX, "i"]]: var f := FileAccess.open("%s/%d%s.bin" % [dir, s, k[1]], FileAccess.WRITE); f.store_buffer(a[k[0]].to_byte_array()); f.close()
		print("OUT ok"); n.free(); get_tree().quit(); return
	build(n, b); quit_ok(n)
func quit_ok(n: Node) -> void:
	var ps := PackedScene.new(); ps.pack(n); print("SAVED ", ResourceSaver.save(ps, CAR, ResourceSaver.FLAG_COMPRESS)); n.free(); get_tree().quit()
# ---- drawing. Flat pictures (z, y) for a side, (x, y) for front and back; at() puts them on the surface of data/carens_glass.json, h above it
const SIDE := [[-.832, 1.118], [-.826, 1.150], [-.795, 1.190], [-.70, 1.285], [-.60, 1.366], [-.50, 1.431], [-.40, 1.486], [-.30, 1.527], [-.20, 1.557], [-.10, 1.578], [0, 1.595], [.10, 1.6035], [.25, 1.606], [.50, 1.606], [.75, 1.606], [.95, 1.605], [1.10, 1.600], [1.30, 1.583], [1.45, 1.565], [1.55, 1.543], [1.62, 1.512], [1.665, 1.465], [1.690, 1.410], [1.698, 1.350], [1.690, 1.295], [1.660, 1.250], [1.60, 1.210], [1.50, 1.174], [1.35, 1.142], [1.20, 1.122], [1.0, 1.113], [.70, 1.103], [.40, 1.091], [.20, 1.084], [0, 1.077], [-.20, 1.071], [-.40, 1.064], [-.55, 1.062], [-.70, 1.066], [-.79, 1.080]]
const WIND := [[0, 1.619], [.15, 1.618], [.30, 1.613], [.42, 1.608], [.54, 1.602], [.605, 1.592], [.640, 1.567], [.676, 1.502], [.722, 1.400], [.757, 1.300], [.786, 1.200], [.800, 1.148], [.790, 1.132], [.745, 1.146], [.68, 1.157], [.60, 1.165], [.50, 1.172], [.40, 1.177], [.20, 1.185], [0, 1.188]]
const REAR := [[0, 1.604], [.15, 1.601], [.30, 1.593], [.42, 1.583], [.52, 1.573], [.568, 1.565], [.590, 1.545], [.611, 1.500], [.645, 1.400], [.672, 1.300], [.688, 1.230], [.693, 1.205], [.680, 1.196], [.60, 1.196], [.40, 1.198], [.20, 1.200], [0, 1.202]]
var fit: Dictionary; var kind := ""; var sg := 1.0
var P := {}      # part -> [points, normals, indices]
var calm := []   # while a pane is drawn: its own plain curve, so that reflections run through it without waves
func val(u: float, v: float) -> float:
	if calm.size(): var c := Vector2(u, v) - (calm[0] as Vector2); return calm[1] + calm[2] * c.x + calm[3] * c.y + calm[4] * c.x * c.x + calm[5] * c.x * c.y + calm[6] * c.y * c.y + calm[7] * c.y * c.y * c.y + calm[8] * c.x * c.x * c.y + calm[9] * pow(c.x, 4)
	var f: Dictionary = fit[kind]; var a := v - 1.35 if kind in ["right", "left"] else (u / 0.7) * (u / 0.7); var b := u - 0.4 if kind in ["right", "left"] else v - 1.4; var s := 0.0
	for i in f.t.size(): s += f.c[i] * pow(a, f.t[i][0]) * pow(b, f.t[i][1])
	return s
func raw(p: Vector2) -> Vector3: return Vector3(val(p.x, p.y) * sg, p.y, p.x) if kind in ["right", "left"] else Vector3(p.x, p.y, val(p.x, p.y))
func up(p: Vector2) -> Vector3:
	var e := 0.004; var n := (raw(p + Vector2(e, 0)) - raw(p - Vector2(e, 0))).cross(raw(p + Vector2(0, e)) - raw(p - Vector2(0, e))).normalized(); var o := Vector3(sg, 0, 0) if kind in ["right", "left"] else Vector3(0, 0, -1 if kind == "wind" else 1)
	return n if n.dot(o) > 0.0 else -n
func at(p: Vector2, h: float) -> Vector3: return raw(p) + up(p) * h
func tri(part: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if (c - a).cross(b - a).length_squared() < 1e-15: return
	if not P.has(part): P[part] = [PackedVector3Array(), PackedVector3Array()]
	if (c - a).cross(b - a).dot(na + nb + nc) >= 0.0: P[part][0].append_array([a, b, c]); P[part][1].append_array([na, nb, nc])
	else: P[part][0].append_array([a, c, b]); P[part][1].append_array([na, nc, nb])
func curve(l: Array, mirrored := false) -> PackedVector2Array:   # a smooth closed line through the points
	var q := []; for e in l: q.append(Vector2(e[0], e[1]))
	if mirrored: for i in range(l.size() - 2, 0, -1): q.append(Vector2(-l[i][0], l[i][1]))
	var o := PackedVector2Array(); var n := q.size()
	for i in n:
		var a: Vector2 = q[posmod(i - 1, n)]; var b: Vector2 = q[i]; var c: Vector2 = q[(i + 1) % n]; var d: Vector2 = q[(i + 2) % n]; var L := b.distance_to(c)
		var ta := (c - a) * L / maxf(c.distance_to(a), 1e-6); var tb := (d - b) * L / maxf(d.distance_to(b), 1e-6); var k := maxi(2, int(L / 0.006))
		for j in k: var t := float(j) / k; o.append(b.bezier_interpolate(b + ta / 3.0, c - tb / 3.0, c, t))
	for w in 3:
		var s := o.duplicate()
		for i in o.size(): s[i] = o[i] * 0.5 + (o[posmod(i - 1, o.size())] + o[(i + 1) % o.size()]) * 0.25
		o = s
	return o
func big(l: Array) -> PackedVector2Array:
	var b := PackedVector2Array(); var m := -1.0
	for p: PackedVector2Array in l: var a := absf(area(p)); if a > m: m = a; b = p
	return b
func area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5
func grow(p: PackedVector2Array, d: float) -> PackedVector2Array:   # in tenths of a millimetre: in metres its round corners come out cut off
	var q := PackedVector2Array(); for e in p: q.append(e * 10000.0)
	q = big(Geometry2D.offset_polygon(q, d * 10000.0, Geometry2D.JOIN_ROUND)); for i in q.size(): q[i] /= 10000.0
	return q
func rounded(p: PackedVector2Array, r: float) -> PackedVector2Array: return even(grow(grow(p, -r), r))
func even(p: PackedVector2Array, step := 0.011) -> PackedVector2Array:   # points at even distances, one way round
	if area(p) < 0.0: p.reverse()
	var L := 0.0; for i in p.size(): L += p[i].distance_to(p[(i + 1) % p.size()])
	var n := maxi(8, int(L / step)); var o := PackedVector2Array(); var i := 0; var gone := 0.0
	for k in n:
		var w := L * k / n
		while gone + p[i].distance_to(p[(i + 1) % p.size()]) < w: gone += p[i].distance_to(p[(i + 1) % p.size()]); i += 1
		o.append(p[i].lerp(p[(i + 1) % p.size()], (w - gone) / maxf(p[i].distance_to(p[(i + 1) % p.size()]), 1e-9)))
	return o
func outs(p: PackedVector2Array) -> PackedVector2Array:   # which way is outside at every point
	var o := PackedVector2Array(); var n := p.size()
	for i in n: var t := (p[(i + 1) % n] - p[posmod(i - 1, n)]).normalized(); o.append(Vector2(t.y, -t.x))
	return o
func ring(part: String, p: PackedVector2Array, steps: Array) -> void:   # steps: [how far outside the line, height]…, a rounded edge all the way round
	var w := outs(p); var n := p.size(); var flat := []
	for k in steps.size() - 1: flat.append(Vector2(steps[k + 1][0] - steps[k][0], steps[k + 1][1] - steps[k][1]).normalized())
	for i in n:
		var j := (i + 1) % n
		for k in steps.size() - 1:
			var q := []; var m := []
			for e in [[i, k], [j, k], [j, k + 1], [i, k + 1]]:
				var c: Vector2 = p[e[0]] + w[e[0]] * steps[e[1]][0]; q.append(at(c, steps[e[1]][1])); var f: Vector2 = flat[k]
				for z in [k - 1, k + 1]: if z >= 0 and z < flat.size() and (z < k) == (e[1] == k) and flat[z].dot(flat[k]) > 0.5: f = (flat[z] + flat[k]).normalized()
				var u := up(c); var s := (at(c + w[e[0]] * 0.002, 0) - at(c - w[e[0]] * 0.002, 0)).normalized(); var v := (s * -f.y + u * f.x); m.append(v)
			var dir := 1.0 if (m[0] as Vector3).dot(up(p[i])) + 0.001 >= 0.0 else -1.0
			for z in 4: m[z] *= dir
			tri(part, q[0], q[1], q[2], m[0], m[1], m[2]); tri(part, q[0], q[2], q[3], m[0], m[2], m[3])
func sheet(part: String, p: PackedVector2Array, h: float, holes: Array = [], cell := 0.07) -> void:   # the surface inside a line, without the holes
	var lo := p[0]; var hi := p[0]
	for q in p: lo = lo.min(q); hi = hi.max(q)
	for i in range(int(floor(lo.x / cell)), int(ceil(hi.x / cell))):
		for j in range(int(floor(lo.y / cell)), int(ceil(hi.y / cell))):
			var a := Vector2(i, j) * cell; var l: Array = Geometry2D.intersect_polygons(PackedVector2Array([a, a + Vector2(cell, 0), a + Vector2(cell, cell), a + Vector2(0, cell)]), p)
			for o: PackedVector2Array in holes:
				var next := []
				for q in l: next.append_array(Geometry2D.clip_polygons(q, o))
				l = next
			for q: PackedVector2Array in l:
				if absf(area(q)) < 1e-8: continue
				var ix := Geometry2D.triangulate_polygon(q)
				for t in range(0, ix.size(), 3): tri(part, at(q[ix[t]], h), at(q[ix[t + 1]], h), at(q[ix[t + 2]], h), up(q[ix[t]]), up(q[ix[t + 1]]), up(q[ix[t + 2]]))
func half(a: Vector2, b: Vector2, side: float) -> PackedVector2Array:   # everything on one side of a line
	var t := (b - a).normalized(); var w := Vector2(t.y, -t.x) * side; return PackedVector2Array([a - t * 4, b + t * 4, b + t * 4 + w * 4, a - t * 4 + w * 4])
func part_of(p: PackedVector2Array, by: Array) -> PackedVector2Array:
	for h in by: p = big(Geometry2D.intersect_polygons(p, h))
	return p
const EDGE := [[0.0, 0.0030], [0.0040, 0.0026], [0.0062, 0.0006], [0.0068, -0.0100]]       # the outer edge comes down on the paint
func pane(p: PackedVector2Array, deep: float, print_ := 0.008, name_ := "glass") -> PackedVector2Array:   # glass in its opening, a soft rubber round it; gives the hole for the frame
	ring("frame", p, [[0.0030, 0.0030], [0.0010, 0.0022], [0.0, 0.0002], [0.0, -deep]]); ring("rubber", p, [[0.0, -deep + 0.0035], [-0.0030, -deep + 0.0035], [-0.0065, -deep + 0.0004]]); if kind != "wind": flatten(p)
	sheet(name_, p, -deep); ring("rubber", p, [[0.0, -deep - 0.0045], [-print_, -deep - 0.0045]]); calm = []
	var w := outs(p); var o := PackedVector2Array(); for i in p.size(): o.append(p[i] + w[i] * 0.003)
	return o
func flatten(p: PackedVector2Array) -> void:   # least squares, nine numbers
	var lo := p[0]; var hi := p[0]
	for q in p: lo = lo.min(q); hi = hi.max(q)
	var m := (lo + hi) * 0.5; var A := []; for i in 9: var l := []; l.resize(10); l.fill(0.0); A.append(l)
	for i in 15:
		for j in 15:
			var q := Vector2(lerpf(lo.x, hi.x, i / 14.0), lerpf(lo.y, hi.y, j / 14.0))
			if not Geometry2D.is_point_in_polygon(q, p): continue
			var c := q - m; var t := [1.0, c.x, c.y, c.x * c.x, c.x * c.y, c.y * c.y, c.y * c.y * c.y, c.x * c.x * c.y, pow(c.x, 4)]; var h := val(q.x, q.y)
			for a in 9:
				for b in 9: A[a][b] += t[a] * t[b]
				A[a][9] += t[a] * h
	for a in 9:
		var k: float = A[a][a]; for b in 10: A[a][b] /= k
		for e in 9:
			if e == a: continue
			var f: float = A[e][a]; for b in 10: A[e][b] -= f * A[a][b]
	var most := 0.0; var res := [m]; for a in 9: res.append(A[a][9])
	for q in p: var h := val(q.x, q.y); calm = res; most = maxf(most, absf(val(q.x, q.y) - h)); calm = []
	print("  pane off by mm ", kind, " ", m, " ", snappedf(most * 1000.0, 0.1)); calm = res if most < 0.006 else []
func groove(a: PackedVector2Array, inside: PackedVector2Array) -> PackedVector2Array:   # the gap between two doors
	var l := PackedVector2Array(); for s in [1.0, -1.0]: for i in a.size(): var k := i if s > 0.0 else a.size() - 1 - i; l.append(a[k] + Vector2(0.0022 * s, 0))
	l = even(big(Geometry2D.intersect_polygons(l, inside)), 0.010); ring("rubber", l, [[0.0, 0.0030], [-0.0008, 0.0010], [-0.0008, -0.009]]); sheet("rubber", l, -0.009); return l
func bar(part: String, a: Vector2, b: Vector2, wa: float, wb: float, low: float, high: float) -> void:   # wipers: a long flat body lying over the glass
	var t := (b - a).normalized(); var s := Vector2(-t.y, t.x); var n := 12; var prof := [[-1.0, low], [-0.85, lerpf(low, high, 0.75)], [-0.35, high], [0.35, high], [0.85, lerpf(low, high, 0.75)], [1.0, low]]
	var pt := func(i: int, k: int) -> Vector3: var u := float(i) / n; return at(a.lerp(b, u) + s * lerpf(wa, wb, u) * prof[k][0], prof[k][1])
	for i in n:
		for k in prof.size() - 1:
			var q := [pt.call(i, k), pt.call(i + 1, k), pt.call(i + 1, k + 1), pt.call(i, k + 1)]; var m: Vector3 = ((q[1] - q[0]) as Vector3).cross(q[3] - q[0]).normalized(); if m.dot(up(a) * 0.3 + (q[0] + q[3]) * 0.5 - at(a.lerp(b, (i + 0.5) / n), low)) < 0.0: m = -m
			tri(part, q[0], q[1], q[2], m, m, m); tri(part, q[0], q[2], q[3], m, m, m)
	for e in [0, n]: for k in range(1, prof.size() - 1): var m := at(a, 0) - at(b, 0) if e == 0 else at(b, 0) - at(a, 0); m = m.normalized(); tri(part, pt.call(e, 0), pt.call(e, k), pt.call(e, k + 1), m, m, m)
func run(p: PackedVector2Array, a: Vector2, b: Vector2, n: int, over: float) -> Array:   # n + 1 even points along the line from a to b (the short way), with its outside
	var ia := 0; var ib := 0
	for i in p.size(): if p[i].distance_to(a) < p[ia].distance_to(a): ia = i
	for i in p.size(): if p[i].distance_to(b) < p[ib].distance_to(b): ib = i
	var step := 1 if posmod(ib - ia, p.size()) < p.size() / 2 else -1; var k := posmod((ib - ia) * step, p.size()); var w := outs(p); var o := []
	for j in n + 1:
		var u := float(j) / n * k; var i0 := posmod(ia + step * int(u), p.size()); var i1 := posmod(i0 + step, p.size()); var f := u - int(u); var t := w[i0].lerp(w[i1], f).normalized(); o.append([p[i0].lerp(p[i1], f) + t * over, t])
	return o
func post(gone: Array, which: int) -> Array:   # the painted pillar beside the windscreen, from the edge of the side windows to the edge of the windscreen
	var s: float = [1.0, -1.0][which]; var N1 := 40; var M := 8; var sd: Array = gone[which]; var ws: Array = gone[2]; var A := []; var B := []
	kind = sd[0]; sg = sd[1]
	for e in run(sd[2], Vector2(-.822, 1.155), Vector2(-.10, 1.578), N1, 0.002): A.append([at(e[0], 0.0008), (at(e[0] + e[1] * 0.01, 0) - at(e[0] - e[1] * 0.01, 0)).normalized()])
	kind = "wind"; sg = 1.0
	for e in run(ws[2], Vector2(.798 * s, 1.15), Vector2(.610 * s, 1.590), N1, 0.002): B.append([at(e[0], 0.0008), (at(e[0] + e[1] * 0.01, 0) - at(e[0] - e[1] * 0.01, 0)).normalized()])
	var G := []; var L := []
	for i in N1 + 1:
		var a: Vector3 = A[i][0]; var b: Vector3 = B[i][0]; var w := a.distance_to(b) * 0.36; var l := []
		for k in M + 1: l.append(a.bezier_interpolate(a + A[i][1] * w, b + B[i][1] * w, b, float(k) / M))
		G.append(l)
	var out := Vector3(s, 0.6, -0.5).normalized(); var no := func(i: int, k: int) -> Vector3: var u: Vector3 = G[mini(i + 1, N1)][k] - G[maxi(i - 1, 0)][k]; var v: Vector3 = G[i][mini(k + 1, M)] - G[i][maxi(k - 1, 0)]; var n := u.cross(v).normalized(); return n if n.dot(out) > 0.0 else -n
	for i in N1 + 1:
		for k in M + 1: L.append([G[i][k], no.call(i, k), clampf(minf(i, N1 - i) / 4.0, 0.0, 1.0)])
	for i in N1:
		for k in M: tri("post", G[i][k], G[i + 1][k], G[i + 1][k + 1], no.call(i, k), no.call(i + 1, k), no.call(i + 1, k + 1)); tri("post", G[i][k], G[i + 1][k + 1], G[i][k + 1], no.call(i, k), no.call(i + 1, k + 1), no.call(i, k + 1))
	print("  post wide mm bottom %d middle %d top %d" % [G[0][0].distance_to(G[0][M]) * 1000, G[N1 / 2][0].distance_to(G[N1 / 2][M]) * 1000, G[N1][0].distance_to(G[N1][M]) * 1000]); return L
func build(n: Node3D, b: MeshInstance3D) -> void:
	fit = JSON.parse_string(FileAccess.get_file_as_string("res://data/carens_glass.json")); var gone := []   # [which side, its line]: the old parts lying there go
	for s in ["right", "left"]:
		kind = s; sg = 1.0 if s == "right" else -1.0; var O := even(curve(SIDE)); gone.append([kind, sg, O]); var frame := grow(O, -0.058); var low := grow(O, -0.020); var holes := []
		var inner := big(Geometry2D.intersect_polygons(low, big(Geometry2D.intersect_polygons(PackedVector2Array([Vector2(-2, 1.0), Vector2(2, 1.0), Vector2(2, 1.30), Vector2(-2, 1.30)]), low)))); inner = big(Geometry2D.merge_polygons(inner, frame))   # broad above like the frame of the doors, narrow below
		inner = big(Geometry2D.clip_polygons(inner, PackedVector2Array([Vector2(-.60, 1.29), Vector2(-.60, 1.7), Vector2(-.9, 1.7), Vector2(-.9, 1.29)])))
		var fixed := part_of(low, [half(Vector2(-.562, 1.0), Vector2(-.562, 1.7), -1.0)])
		var front := part_of(big(Geometry2D.merge_polygons(frame, part_of(low, [PackedVector2Array([Vector2(-.6, 1.0), Vector2(.2, 1.0), Vector2(.2, 1.20), Vector2(-.6, 1.20)])]))), [half(Vector2(-.538, 1.0), Vector2(-.538, 1.7), 1.0), half(Vector2(.036, 1.08), Vector2(.046, 1.6), -1.0)])
		var rear := part_of(big(Geometry2D.merge_polygons(frame, part_of(low, [PackedVector2Array([Vector2(.1, 1.0), Vector2(1.1, 1.0), Vector2(1.1, 1.20), Vector2(.1, 1.20)])]))), [half(Vector2(.202, 1.08), Vector2(.213, 1.6), 1.0), half(Vector2(.984, 1.08), Vector2(.976, 1.6), -1.0)])
		var small := part_of(low, [half(Vector2(1.032, 1.08), Vector2(1.044, 1.6), 1.0), half(Vector2(1.196, 1.13), Vector2(1.052, 1.52), -1.0)])
		var back := part_of(grow(O, -0.016), [half(Vector2(1.268, 1.13), Vector2(1.078, 1.60), 1.0)])
		for e in [[fixed, .008, .004, .012], [front, .016, .011, .010], [rear, .014, .011, .012], [small, .007, .006, .010], [back, .016, .003, .030]]: holes.append(pane(rounded(e[0], e[1]), e[2], e[3]))
		var all := grow(O, -0.001)
		holes.append(groove(PackedVector2Array([Vector2(.0757, 1.02), Vector2(.0850, 1.061), Vector2(.0955, 1.30), Vector2(.107, 1.48), Vector2(.121, 1.65)]), all)); holes.append(groove(PackedVector2Array([Vector2(1.262, 1.05), Vector2(1.243, 1.118), Vector2(1.175, 1.265), Vector2(1.106, 1.424), Vector2(1.058, 1.56), Vector2(1.040, 1.65)]), all))
		sheet("frame", O, 0.0030, holes); ring("frame", O, EDGE)
	sg = 1.0
	for s in [["wind", WIND, 0.017], ["rear", REAR, 0.013]]:
		kind = s[0]; var O := even(curve(s[1], true)); gone.append([kind, 1.0, O]); var h := pane(rounded(grow(O, -s[2]), 0.03 if kind == "wind" else 0.022), 0.0020, 0.026); sheet("frame", O, 0.0030, [h], 0.09); ring("frame", O, EDGE)
	kind = "wind"
	for e in [[Vector2(-.60, 1.200), Vector2(.02, 1.226), Vector2(-.13, 1.176)], [Vector2(.06, 1.226), Vector2(.60, 1.196), Vector2(.52, 1.160)]]: bar("rubber", e[0], e[1], .006, .006, -.003, .010); bar("frame", e[2], (e[0] + e[1]) * .5, .011, .006, .004, .021)
	kind = "rear"; bar("rubber", Vector2(-.015, 1.262), Vector2(.395, 1.236), .006, .006, -.003, .010); bar("frame", Vector2(.0, 1.214), Vector2(.19, 1.250), .012, .006, .003, .022)
	var posts := [post(gone, 0), post(gone, 1)]
	var mesh: ArrayMesh = b.mesh; var all: Array = mesh.get("_surfaces"); var sum := 0
	for s in [0, 2]:
		var arr := mesh.surface_get_arrays(s); var v: PackedVector3Array = arr[0]; var inside := PackedByteArray(); inside.resize(v.size())
		for g in gone:
			kind = g[0]; sg = g[1]; var wide := grow(g[2], 0.012)
			for i in v.size():
				if inside[i]: continue
				var q := Vector2(v[i].z, v[i].y) if kind in ["right", "left"] else Vector2(v[i].x, v[i].y)
				if kind in ["right", "left"] and v[i].x * sg < 0.45 or kind == "wind" and v[i].z > 0.1 or kind == "rear" and v[i].z < 1.5 or not Geometry2D.is_point_in_polygon(q, wide): continue
				var d := (v[i] - raw(q)).dot(up(q)); var top: float = {"wind": 0.035, "rear": 0.075}.get(kind, 0.017)
				if d > (-0.075 if kind in ["right", "left"] else -0.09) and d < top: inside[i] = 1
		var old: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
		for t in range(0, old.size(), 3): if not (inside[old[t]] and inside[old[t + 1]] and inside[old[t + 2]]): keep.append_array([old[t], old[t + 1], old[t + 2]])
		sum += (old.size() - keep.size()) / 3; all[s] = made(arr, keep, P.glass if s == 2 else null, mesh.surface_get_material(s), mesh.surface_get_name(s))
	# the paint under the new edges dives below them, so that its torn rim cannot be seen: in the car and in the smoothed copy of visual/kia.gd
	var src := OS.get_environment("PANELS"); var baked: Resource = ResourceLoader.load(src, "", ResourceLoader.CACHE_MODE_IGNORE); var bytes: PackedByteArray = baked.get_meta("vertices"); var data: PackedByteArray = all[1].vertex_data; var pv: PackedVector3Array = mesh.surface_get_arrays(1)[0]; var moved := 0; var by := PackedVector3Array(); by.resize(pv.size())
	for g in gone:
		kind = g[0]; sg = g[1]; var line := grow(g[2], 0.003); var deep := grow(g[2], -0.006); var lo := line[0]; var hi := line[0]; var side: bool = kind in ["right", "left"]
		for q in line: lo = lo.min(q); hi = hi.max(q)
		for i in pv.size():
			var q := Vector2(pv[i].z, pv[i].y) if side else Vector2(pv[i].x, pv[i].y)
			if by[i] != Vector3.ZERO or q.x < lo.x or q.y < lo.y or q.x > hi.x or q.y > hi.y or side and (pv[i].x * sg < 0.45 or q.x > -0.78 and q.x < -0.40 and q.y < 1.30) or kind == "wind" and pv[i].z > 0.1 or kind == "rear" and pv[i].z < 1.5: continue
			if not Geometry2D.is_point_in_polygon(q, line): continue
			var u := up(q); var d := (pv[i] - raw(q)).dot(u)
			if absf(d) > 0.028: continue
			if Geometry2D.is_point_in_polygon(q, deep): by[i] = u * (-0.012 - d)
			elif d > -0.0005: by[i] = u * (-0.0005 - d)
	for s in posts:   # [point, normal]…
		var box := AABB(s[0][0], Vector3.ZERO)
		for e in s: box = box.expand(e[0])
		box = box.grow(0.02)
		for i in pv.size():
			if by[i] != Vector3.ZERO or not box.has_point(pv[i]): continue
			var best := 9.0; var b_: Array
			for e in s: var d: float = pv[i].distance_squared_to(e[0]); if d < best: best = d; b_ = e
			var h: float = (pv[i] - b_[0]).dot(b_[1]); var flat := sqrt(maxf(0.0, best - h * h))
			if flat < 0.008 and absf(h) < 0.035: by[i] = b_[1] * (-0.012 - h) * b_[2]
	for i in pv.size():
		if by[i] == Vector3.ZERO: continue
		moved += 1
		for w in [data, bytes]: for k in 3: w.encode_float(i * 12 + k * 4, w.decode_float(i * 12 + k * 4) + by[i][k])
	all[1].vertex_data = data; baked.set_meta("vertices", bytes); ResourceSaver.save(baked, "res://visual/carens_panels.res", ResourceSaver.FLAG_COMPRESS); print("  paint moved under the edges ", moved)
	var uv := Vector2.ZERO; var near := 9.0; var us: PackedVector2Array = mesh.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV]
	for i in pv.size(): var d := pv[i].distance_to(Vector3(0.87, 0.80, 0.45)); if d < near: near = d; uv = us[i]
	all.append(made([], PackedInt32Array(), P.post, mesh.surface_get_material(1), "posts", uv))
	for k in ["frame", "rubber"]:
		var m := ShaderMaterial.new(); m.shader = mesh.surface_get_material(0).shader; m.resource_name = k; m.set_meta("kind", "solid"); m.set_shader_parameter("col", Color(0.012, 0.012, 0.014) if k == "frame" else Color(0.008, 0.008, 0.009)); m.set_shader_parameter("rough", 0.16 if k == "frame" else 0.62); m.set_shader_parameter("coat", 0.6 if k == "frame" else 0.0); all.append(made([], PackedInt32Array(), P[k], m, k))
	var o := ArrayMesh.new(); o.set("_surfaces", all); for q in mesh.get_meta_list(): o.set_meta(q, mesh.get_meta(q))
	b.mesh = o; print("GLASS old ", sum, " new ", P.glass[0].size() / 3, " frame ", P.frame[0].size() / 3, " rubber ", P.rubber[0].size() / 3)
func made(a: Array, ix: PackedInt32Array, more: Variant, m: Material, name_: String, uv := Vector2.ZERO) -> Dictionary:   # one surface with its steps for the distance
	var im := ImporterMesh.new(); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	if ix.size():
		var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]; var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for i in ix: t.set_normal(n[i]); t.set_uv(u[i]); t.add_vertex(v[i])
	if more: for i in more[0].size(): t.set_normal(more[1][i]); t.set_uv(uv); t.add_vertex(more[0][i])
	t.index(); t.generate_tangents(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, t.commit_to_arrays(), [], {}, m, name_); im.generate_lods(60, 25, []); return im.get_mesh().get("_surfaces")[0]
