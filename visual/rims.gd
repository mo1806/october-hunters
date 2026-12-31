extends RefCounted
# Our own rims, modelled here. The edge of the rim is radius 1, x = 0 is the outer face of the lip, inwards is negative; one scale for all three axes, so nothing is squeezed.
# Each part goes to a slot: face (the spokes), lip, polish (bolts), dark, mark (writing). make() keeps every mesh once.
const SLOTS := ["face", "lip", "polish", "dark", "mark"]
const STOCK := {"carens": 101}                       # new rims for the cars whose own were melted in the scan (tools/wheel_fix.gd)
const TINT := {5: Color("a87d35"), 6: Color("a98441"), 7: Color("6d5034")}   # what these rims are famous in; the rest silver
static var kept := {}
var V := {}; var N := {}; var fine := true
static func make(style: int, fine_: bool) -> ArrayMesh:
	var key := style * 2 + int(fine_)
	if not kept.has(key): var b = new(); b.fine = fine_; b._build(style); kept[key] = b._mesh()
	return kept[key]
func _tri(s: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var g := (c - a).cross(b - a)
	if g.length_squared() < 1e-14: return
	if not V.has(s): V[s] = PackedVector3Array(); N[s] = PackedVector3Array()
	if g.dot(na + nb + nc) >= 0.0: V[s].append_array([a, b, c]); N[s].append_array([na, nb, nc])
	else: V[s].append_array([a, c, b]); N[s].append_array([na, nc, nb])
func _quad(s: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void: _tri(s, a, b, c, na, nb, nc); _tri(s, a, c, d, na, nc, nd)
func _mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in SLOTS:
		if not V.has(s): continue
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in V[s].size(): t.set_normal(N[s][i]); t.set_uv(Vector2.ZERO); t.add_vertex(V[s][i])
		t.index(); t.commit(m); m.surface_set_name(m.get_surface_count() - 1, s)
	return m
# profile [[x, r]…] turned round the axle (or round `at`); corners sharper than 40° stay sharp
func lathe(s: String, p: Array, steps: int, at := Vector3.ZERO) -> void:
	var seg := []; var k := p.size()
	for i in k - 1: var d := Vector2(p[i + 1][0] - p[i][0], p[i + 1][1] - p[i][1]).normalized(); seg.append(Vector2(-d.y, d.x))
	for i in k - 1:
		var n0: Vector2 = seg[i]; var n1: Vector2 = seg[i]
		if i > 0 and seg[i - 1].dot(seg[i]) > 0.77: n0 = (seg[i - 1] + seg[i]).normalized()
		if i < k - 2 and seg[i + 1].dot(seg[i]) > 0.77: n1 = (seg[i + 1] + seg[i]).normalized()
		for j in steps:
			var e := []
			for w in 2: var a := TAU * (j + w) / steps; e.append(Vector3(0, cos(a), sin(a)))
			var pt := func(q: Array, w: int) -> Vector3: return at + Vector3(q[0], 0, 0) + e[w] * q[1]
			var no := func(q: Vector2, w: int) -> Vector3: return Vector3(q.x, 0, 0) + e[w] * q.y
			_quad(s, pt.call(p[i], 0), pt.call(p[i + 1], 0), pt.call(p[i + 1], 1), pt.call(p[i], 1), no.call(n0, 0), no.call(n1, 0), no.call(n1, 1), no.call(n0, 1))
static func pol(x: float, r: float, a: float) -> Vector3: return Vector3(x, cos(a) * r, sin(a) * r)
# a bar along a path [[r, angle, x, half width, depth]…] with bevelled shoulders: flat top, two bevels, two sides
func beam(path: Array, bevel := 0.28, s := "face", top := "face") -> void:
	var L := []
	for i in path.size():
		var q: Array = path[i]; var c := pol(q[2], q[0], q[1]); var a: Array = path[maxi(i - 1, 0)]; var b: Array = path[mini(i + 1, path.size() - 1)]
		var t := (pol(b[2], b[0], b[1]) - pol(a[2], a[0], a[1])).normalized(); var side := t.cross(Vector3.RIGHT).normalized(); var up := side.cross(t).normalized()
		if up.x < 0.0: up = -up
		var w: float = q[3]; var c1 := w * bevel; var d: float = q[4]; var o := []
		for h in [[-w * 1.12, -d], [-w, -c1], [-w + c1, 0.0], [w - c1, 0.0], [w, -c1], [w * 1.12, -d]]: o.append(c + side * h[0] + up * h[1])
		L.append([o, side, up])
	for i in L.size() - 1:
		for k in 5:
			var a: Vector3 = L[i][0][k]; var b: Vector3 = L[i][0][k + 1]; var c: Vector3 = L[i + 1][0][k + 1]; var d: Vector3 = L[i + 1][0][k]; var n := []
			for w in 2: var e: Vector3 = (L[i + w][0][k + 1] - L[i + w][0][k]).normalized(); var t := (d - a).normalized(); var m := t.cross(e).normalized(); var out: Vector3 = L[i + w][2] * (1.0 if k == 2 else 0.4) + L[i + w][1] * [-1.0, -0.7, 0.0, 0.7, 1.0][k]; n.append(m if m.dot(out) >= 0.0 else -m)
			_quad(top if k == 2 else s, a, b, c, d, n[0], n[0], n[1], n[1])
func bolt(x: float, r: float, a: float, size: float, s := "polish", head := 0.6) -> void:
	var at := pol(x, r, a)
	if fine: lathe("dark", [[0.0015, size * 1.45], [0.0015, size * 0.9]], 10, at)
	lathe(s, [[0.0, size], [size * head, size], [size * (head + 0.35), size * 0.62], [size * (head + 0.35), 0.0]], 6 if fine else 4, at)
func hole(x: float, r: float, a: float, size: float) -> void:   # a deep seat with the wheel nut in it
	var at := pol(x, r, a); lathe("dark", [[0.004, size], [0.004, 0.0]], 14 if fine else 8, at); lathe("polish", [[0.004, size * 1.12], [0.008, size * 1.06], [0.004, size]], 14 if fine else 8, at)
	if fine: lathe("polish", [[0.005, size * 0.60], [0.034, size * 0.60], [0.042, size * 0.40], [0.042, 0.0]], 6, at)
func write(text: String, x: float, size: float, at := Vector2.ZERO, turn := 0.0, s := "mark", lean := 0.0) -> void:   # flat letters looking outwards
	if not fine: return
	var t := TextMesh.new(); t.text = text; t.font = Car.plate_font(); t.font_size = 24; t.pixel_size = size / 24.0; t.depth = 0.0; t.curve_step = 2.0
	var a := t.get_mesh_arrays(); var v: PackedVector3Array = a[0]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var box := t.get_aabb().get_center()
	for i in range(0, ix.size(), 3):
		var p := []
		for h in 3: var q := v[ix[i + h]] - box; var z := Vector2(q.x, q.y).rotated(turn) + at; p.append(Vector3(x + lean * z.length(), z.y, -z.x))
		_tri(s, p[0], p[1], p[2], Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT)
func barrel(edge := "lip", step := 0.90, deep := -0.30) -> void:   # flange, lip and the inside of the drum
	var n := 72 if fine else 28
	lathe(edge, [[-0.030, 1.008], [-0.006, 1.006], [0.0, 0.994], [-0.001, 0.978], [-0.010, 0.966], [-0.030, 0.955], [deep * 0.55, step + 0.022], [deep, step]], n)
	lathe("dark", [[deep, step + 0.004], [deep - 0.10, step - 0.01], [-0.95, step + 0.02]], n)
func _build(style: int) -> void:
	var n := 72 if fine else 28
	match style:
		1, 2, 3, 4: _old(style, n)
		5: _rs(n)
		6: _lm(n)
		7: _te37(n)
		101: _carens(n)
# the four rims the workshop had before: same shapes, better made
func _old(style: int, n: int) -> void:
	barrel("lip", 0.915, -0.16); lathe("face", [[-0.05, 0.93], [-0.045, 0.90], [-0.10, 0.88], [-0.22, 0.89]], n)
	var count: int = [0, 5, 7, 5, 14][style]; var wide: float = [0.0, 0.150, 0.108, 0.058, 0.050][style]; var bend: float = [0.0, -0.068, 0.085, 0.0, 0.325][style]
	for i in count:
		for f: float in ([-1.0, 1.0] if style == 3 else [0.0]):
			var p := []; var steps := 6 if fine else 3
			for k in steps + 1: var u := float(k) / steps; p.append([lerpf(0.22, 0.915, u), TAU * i / count + bend * u + f * (0.137 + u * 0.056), lerpf(-0.125, -0.050, u) - 0.035 * sin(PI * u), wide * lerpf(1.12, 0.72, sin(PI * u * 0.55)) * (1.0 + 0.35 * maxf(0.0, u - 0.8)), 0.13])
			beam(p)
	lathe("face", [[-0.22, 0.31], [-0.125, 0.295], [-0.108, 0.27], [-0.108, 0.14], [-0.085, 0.125], [-0.080, 0.10]], n / 2); lathe("dark", [[-0.080, 0.10], [-0.074, 0.0]], n / 3)
	for i in 5: bolt(-0.108, 0.205, TAU * (i + 0.5) / 5.0, 0.026)
# BBS RS: a deep polished dish, a ring of small bolts and a fine net of spokes, the hexagon in the middle
func _rs(n: int) -> void:
	barrel("lip", 0.862, -0.235); lathe("face", [[-0.250, 0.868], [-0.222, 0.864], [-0.216, 0.856], [-0.216, 0.776], [-0.228, 0.764], [-0.31, 0.760]], n)
	var c := 40 if fine else 16
	for i in c: bolt(-0.216, 0.822, TAU * (i + 0.5) / c, 0.0135, "polish", 0.8)
	var N0 := 20; var steps := 7 if fine else 3
	for i in N0:
		for f in [-1.0, 1.0]:
			var p := []
			for k in steps + 1: var u := float(k) / steps; var r := lerpf(0.215, 0.775, u); p.append([r, TAU * i / N0 + f * TAU / N0 * 1.02 * pow(u, 0.80), -0.105 - 0.125 * pow(u, 1.7), lerpf(0.0135, 0.0185, u), 0.085])
			beam(p, 0.42)
	lathe("face", [[-0.20, 0.255], [-0.118, 0.245], [-0.095, 0.225], [-0.090, 0.19]], n / 2)
	lathe("polish", [[-0.092, 0.192], [-0.040, 0.180], [-0.030, 0.165], [-0.030, 0.125], [-0.040, 0.120]], 6); lathe("dark", [[-0.040, 0.122], [-0.034, 0.110], [-0.032, 0.0]], n / 2); write("BBS", -0.030, 0.115)
# BBS LM: flat forged arms in pairs that cross before the rim, wide polished lip with bolts right at its foot
func _lm(n: int) -> void:
	barrel("lip", 0.905, -0.105); lathe("face", [[-0.14, 0.912], [-0.094, 0.908], [-0.088, 0.900], [-0.088, 0.846], [-0.100, 0.832], [-0.22, 0.826]], n)
	var c := 40 if fine else 20
	for i in c: bolt(-0.088, 0.874, TAU * (i + 0.5) / c, 0.0125, "polish", 0.7)
	var steps := 8 if fine else 3
	for i in 10:
		for f in [-1.0, 1.0]:
			var p := []
			for k in steps + 1: var u := float(k) / steps; p.append([lerpf(0.23, 0.850, u), TAU * i / 10.0 + f * lerpf(0.075, 0.445, pow(u, 1.12)), lerpf(-0.150, -0.090, u) - 0.022 * sin(PI * u), lerpf(0.036, 0.030, u), 0.095])
			beam(p, 0.36)
	lathe("face", [[-0.24, 0.335], [-0.168, 0.325], [-0.152, 0.305], [-0.150, 0.165], [-0.132, 0.155]], n / 2)
	for i in 5: hole(-0.151, 0.232, TAU * (i + 0.5) / 5.0, 0.040)
	lathe("polish", [[-0.150, 0.150], [-0.104, 0.146], [-0.094, 0.136], [-0.096, 0.126]], n / 2); lathe("dark", [[-0.097, 0.128], [-0.092, 0.0]], n / 2); write("BBS", -0.089, 0.115)
# Volk TE37: six broad arms, one piece, narrow lip
func _te37(n: int) -> void:
	barrel("lip", 0.925, -0.085); lathe("face", [[-0.045, 0.940], [-0.040, 0.915], [-0.075, 0.892], [-0.25, 0.885]], n)
	var steps := 9 if fine else 4
	for i in 6:
		var p := []
		for k in steps + 1: var u := float(k) / steps; var r := lerpf(0.20, 0.925, u); p.append([r, TAU * i / 6.0, -0.215 + 0.172 * pow(u, 1.25), lerpf(0.128, 0.104, smoothstep(0.0, 0.45, u)) + 0.080 * pow(maxf(0.0, u - 0.72) / 0.28, 2.0), 0.13])
		beam(p, 0.20)
	lathe("face", [[-0.34, 0.345], [-0.232, 0.335], [-0.215, 0.315], [-0.212, 0.135]], n / 2)
	for i in 5: hole(-0.200, 0.235, TAU * (i + 0.5) / 5.0, 0.040)
	lathe("dark", [[-0.212, 0.142], [-0.165, 0.130], [-0.158, 0.110], [-0.158, 0.0]], n / 2); write("RAYS", -0.155, 0.075)
	write("TE37", -0.040, 0.056, Vector2(0, 0.735), 0.0, "mark", 0.0); write("VOLK RACING", -0.040, 0.036, Vector2(0, -0.735), PI, "mark", 0.0)
# Kia Carens, the rim it left the factory with: ten arms in five pairs that open towards the edge, five deep seats, oval badge
func _carens(n: int) -> void:
	barrel("face", 0.930, -0.075); lathe("face", [[-0.030, 0.950], [-0.024, 0.930], [-0.050, 0.905], [-0.075, 0.895], [-0.24, 0.89]], n)
	var steps := 8 if fine else 3
	for i in 5:
		for f in [-1.0, 1.0]:
			var p := []
			for k in steps + 1: var u := float(k) / steps; p.append([lerpf(0.20, 0.925, u), TAU * i / 5.0 + f * lerpf(0.262, 0.300, u), -0.070 + 0.042 * u - 0.020 * sin(PI * u), lerpf(0.060, 0.136, smoothstep(0.0, 0.95, u)) - 0.010 * smoothstep(0.80, 1.0, u), 0.15])
			beam(p, 0.13)
	lathe("face", [[-0.28, 0.375], [-0.110, 0.362], [-0.092, 0.345], [-0.080, 0.30], [-0.070, 0.18]], n / 2)
	for i in 5: hole(-0.082, 0.272, TAU * (i + 0.5) / 5.0, 0.048)
	lathe("face", [[-0.072, 0.165], [-0.046, 0.158], [-0.038, 0.140], [-0.034, 0.0]], n / 2); write("KIA", -0.031, 0.070, Vector2.ZERO, 0.0, "dark")
	if fine:
		for k in 36:
			var e := func(j: int, m: float) -> Vector3: var a := TAU * j / 36.0; return Vector3(-0.031, sin(a) * 0.062 * m, cos(a) * 0.115 * m)
			_quad("dark", e.call(k, 1.0), e.call(k + 1, 1.0), e.call(k + 1, 0.90), e.call(k, 0.90), Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT)
