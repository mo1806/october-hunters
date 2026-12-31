extends RefCounted
# Our own rims, modelled here. The edge of the rim is radius 1, x = 0 is the outer face of the lip, inwards is negative; one scale for all three axes, so nothing is squeezed.
# Each part goes to a slot: face (the spokes), lip, polish (bolts), dark, mark (writing). make() keeps every mesh once.
const SLOTS := ["face", "lip", "polish", "dark", "mark"]
const STOCK := {"carens": 101, "cerato": 102, "logan": 103, "lanosh": 104, "hiace": 105}                       # new rims for the cars whose own were melted in the scan (tools/wheel_fix.gd)
const TINT := {5: Color("a87d35"), 6: Color("a98441"), 7: Color("6d5034"), 8: Color("45484d"), 9: Color("a5803d"), 10: Color("6d5034"), 11: Color("5f4a35"), 12: Color("3d4045"), 14: Color("a98441"), 16: Color("d9dadc"), 18: Color("4a4038"), 19: Color("25272a"), 20: Color("5b5e64"),
	21: Color("e6e7e8"), 22: Color("e6e7e8"), 23: Color("26282b"), 26: Color("8f949b"), 27: Color("55585e")}   # what these rims are famous in; the rest silver
const LIP := [5, 6, 9, 14, 15, 16, 17, 19, 23, 26]     # these have a polished lip of their own, the others one colour all over
const HAND := [25, 28]                               # these turn one way: the left side gets the mirror image
static var kept := {}
var way := 1.0
var V := {}; var N := {}; var fine := true
static func make(style: int, fine_: bool, left := false) -> ArrayMesh:
	left = left and HAND.has(style); var key := style * 4 + int(fine_) + 2 * int(left)
	if not kept.has(key): var b = new(); b.fine = fine_; b.way = -1.0 if left else 1.0; b._build(style); kept[key] = b._mesh()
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
			for w in 2: var e: Vector3 = (L[i + w][0][k + 1] - L[i + w][0][k]).normalized(); var t: Vector3 = ((L[mini(i + w + 1, L.size() - 1)][0][k] - L[maxi(i + w - 1, 0)][0][k]) as Vector3).normalized(); var m := t.cross(e).normalized(); var out: Vector3 = L[i + w][2] * (1.0 if k == 2 else 0.4) + L[i + w][1] * [-1.0, -0.7, 0.0, 0.7, 1.0][k]; n.append(m if m.dot(out) >= 0.0 else -m)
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
		102: _cerato(n)
		103: _logan(n)
		104: _lanos(n)
		105: _steel(n)
		_: call(["_chr", "_srs", "_ce28", "_ze40", "_g25", "_rpf1", "_e92", "_meister", "_equip", "_sp1", "_advan", "_watanabe", "_ultra", "_rally", "_stourismo", "_fuchs", "_mono", "_cvt", "_blq", "_p101", "_ronal"][style - 8], n)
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
# Cerato: ten rounded arms that widen into the edge
func _cerato(n: int) -> void:
	barrel("face", 0.935, -0.075); foot(0.900, -0.045, n); fan(10, [[0.24, 0, -0.105, 0.058], [0.42, 0, -0.082, 0.066], [0.68, 0, -0.058, 0.090], [0.925, 0, -0.042, 0.135]], 0.14, 0.42)
	hub(-0.100, 0.335, 0.13, n); nuts(-0.097, 0.235, 0.040); lathe("face", [[-0.100, 0.165], [-0.066, 0.158], [-0.056, 0.138], [-0.052, 0.0]], n / 2); write("KIA", -0.049, 0.070, Vector2.ZERO, 0.0, "dark")
# Logan: a wheel cover with fine ribs, a ring of slots near the edge and a deep middle
func _logan(n: int) -> void:
	barrel("face", 0.935, -0.060); lathe("face", [[-0.022, 0.955], [-0.012, 0.935], [-0.014, 0.885], [-0.040, 0.875]], n); lathe("dark", [[-0.075, 0.900], [-0.075, 0.700]], n)
	fan(16, [[0.720, 0, -0.030, 0.052], [0.900, 0, -0.016, 0.062]], 0.06, 0.18)
	lathe("face", [[-0.060, 0.752], [-0.034, 0.748], [-0.026, 0.735], [-0.010, 0.520], [-0.004, 0.370], [-0.012, 0.345], [-0.085, 0.320], [-0.090, 0.13]], n)
	fan(16, [[0.375, 0, 0.004, 0.010], [0.735, 0, -0.020, 0.016]], 0.025, 0.45); nuts(-0.088, 0.225, 0.036, 4); lathe("face", [[-0.090, 0.135], [-0.050, 0.126], [-0.042, 0.105], [-0.040, 0.0]], n / 2)
	for k in 4: var a := TAU * k / 4.0; _tri("dark", pol(-0.037, 0.072 if k % 2 == 0 else 0.046, a), pol(-0.037, 0.072 if k % 2 else 0.046, a + TAU / 4.0), Vector3(-0.037, 0, 0), Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT)
# Lanos: a cover of seven double arms round a wide middle
func _lanos(n: int) -> void:
	barrel("face", 0.935, -0.070); foot(0.860, -0.040, n); fan(7, [[0.34, 0.128, -0.045, 0.056], [0.62, 0.115, -0.038, 0.060], [0.885, 0.108, -0.034, 0.074]], 0.10, 0.26, true)
	lathe("face", [[-0.16, 0.420], [-0.052, 0.412], [-0.032, 0.392], [-0.022, 0.330], [-0.018, 0.215], [-0.030, 0.200], [-0.026, 0.180], [-0.012, 0.165], [-0.006, 0.0]], n)
# a van's steel wheel: a dish with twelve round holes, five nuts and the end of the axle
func _steel(n: int) -> void:
	barrel("face", 0.900, -0.150); lathe("face", [[-0.150, 0.905], [-0.190, 0.880], [-0.205, 0.840], [-0.190, 0.780], [-0.150, 0.690], [-0.095, 0.585], [-0.080, 0.540], [-0.090, 0.500], [-0.165, 0.440], [-0.180, 0.400], [-0.180, 0.0]], n)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0; var c := pol(-0.166, 0.735, a); var out := pol(0.0, 1.0, a); var up := (out * 0.09 + Vector3(-0.040, 0, 0)).normalized(); var side := out.cross(Vector3.RIGHT).normalized(); var no := side.cross(up).normalized(); no = no if no.x > 0.0 else -no; var m := 16 if fine else 8
		for j in m:
			var e := func(k: int, r: float) -> Vector3: var t := TAU * k / m; return c + (up * cos(t) + side * sin(t)) * r + no * 0.006
			_tri("dark", c + no * 0.006, e.call(j, 0.058), e.call(j + 1, 0.058), no, no, no); _quad("face", e.call(j, 0.058), e.call(j + 1, 0.058), e.call(j + 1, 0.068) - no * 0.004, e.call(j, 0.068) - no * 0.004, no, no, no, no)
	for i in 5: bolt(-0.180, 0.285, TAU * i / 5.0, 0.036)
	lathe("face", [[-0.180, 0.170], [-0.090, 0.160], [-0.075, 0.140], [-0.070, 0.0]], n / 2)
# ---- the pieces most rims are made of
# count arms alike; keys [radius, turn, x, half width]… from the hub outwards, a smooth line goes through them; twin: each has its mirror image beside it
func fan(count: int, keys: Array, depth: float, bevel: float, twin := false, start := 0.0, s := "face", top := "face") -> void:
	var steps := (10 if keys.size() > 2 else 6) if fine else (4 if keys.size() > 2 else 2)
	for i in count:
		for f: float in ([-1.0, 1.0] if twin else [1.0]):
			var p := []
			for k in steps + 1:
				var u := float(k) / steps * (keys.size() - 1); var j := mini(int(u), keys.size() - 2); var t := u - j; var q := []
				for c in 4: q.append(cubic_interpolate(keys[j][c], keys[j + 1][c], keys[maxi(j - 1, 0)][c], keys[mini(j + 2, keys.size() - 1)][c], t))
				p.append([q[0], start + TAU * i / count + q[1] * f * way, q[2], q[3], depth])
			beam(p, bevel, s, top)
func hub(x: float, r: float, seat: float, n: int, deep := 0.10) -> void: lathe("face", [[x - deep, r + 0.02], [x - 0.018, r + 0.008], [x, r - 0.012], [x, seat]], n / 2)   # the middle all arms grow out of
func cap(x: float, r: float, text: String, size: float, ring_ := "face", s := "mark") -> void: lathe(ring_, [[x - 0.03, r * 1.12], [x + 0.004, r * 1.10], [x + 0.012, r * 1.0], [x + 0.006, r * 0.93]], 40 if fine else 14); lathe("dark", [[x + 0.006, r * 0.95], [x + 0.012, 0.0]], 40 if fine else 14); write(text, x + 0.016, size, Vector2.ZERO, 0.0, s)
func nuts(x: float, r: float, size := 0.040, count := 5, turn := 0.5) -> void:
	for i in count: hole(x, r, TAU * (i + turn) / count, size)
func studs(x: float, r: float, count: int, size := 0.0125) -> void: count = count if fine else count / 2; for i in count: bolt(x, r, TAU * (i + 0.5) / count, size, "polish", 0.7)
func band(r0: float, r1: float, x: float, n: int) -> void: lathe("face", [[x - 0.05, r1 + 0.006], [x - 0.006, r1 + 0.004], [x, r1 - 0.006], [x, r0 + 0.008], [x - 0.010, r0], [x - 0.12, r0 - 0.004]], n)   # the flat ring the arms end in
func foot(r: float, x: float, n: int) -> void: lathe("face", [[-0.010, 0.968], [x + 0.012, r + 0.030], [x - 0.004, r + 0.010], [x - 0.03, r], [x - 0.18, r - 0.006]], n)
# BBS CH-R: ten arms that open into a Y each, the points meeting in a bright edge guard
func _chr(n: int) -> void:
	barrel("face", 0.935, -0.10); lathe("polish", [[-0.034, 1.012], [-0.002, 1.011], [0.006, 0.998], [0.002, 0.982], [-0.012, 0.975]], n); foot(0.905, -0.050, n)
	fan(10, [[0.22, 0.012, -0.155, 0.046], [0.42, 0.030, -0.170, 0.030], [0.66, 0.092, -0.125, 0.026], [0.925, 0.165, -0.050, 0.031]], 0.10, 0.34, true)
	hub(-0.150, 0.330, 0.14, n); nuts(-0.149, 0.232); cap(-0.140, 0.125, "BBS", 0.105); write("CH-R", -0.040, 0.034, Vector2(0, 0.895))
# BBS Super RS: a wide net of flat crossed arms, polished dish, bolts on the ring
func _srs(n: int) -> void:
	barrel("lip", 0.875, -0.190); band(0.795, 0.880, -0.168, n); studs(-0.168, 0.842, 32)
	fan(15, [[0.22, 0.02, -0.105, 0.022], [0.50, 0.175, -0.128, 0.020], [0.810, 0.345, -0.172, 0.024]], 0.09, 0.40, true)
	lathe("face", [[-0.20, 0.300], [-0.112, 0.290], [-0.092, 0.268], [-0.086, 0.20]], n / 2); lathe("polish", [[-0.088, 0.200], [-0.056, 0.192], [-0.046, 0.178], [-0.048, 0.150]], n / 2); lathe("dark", [[-0.048, 0.152], [-0.040, 0.0]], n / 2); write("BBS", -0.036, 0.125)
# Volk CE28: ten slim forged arms
func _ce28(n: int) -> void:
	barrel("face", 0.935, -0.075); foot(0.905, -0.045, n); fan(10, [[0.20, 0, -0.165, 0.062], [0.36, 0, -0.158, 0.040], [0.66, 0, -0.105, 0.034], [0.925, 0, -0.042, 0.046]], 0.12, 0.30)
	hub(-0.155, 0.315, 0.13, n); nuts(-0.152, 0.225, 0.038); cap(-0.150, 0.115, "RAYS", 0.066); write("CE28", -0.036, 0.034, Vector2(0, 0.90)); write("VOLK RACING", -0.036, 0.028, Vector2(0, -0.90), PI)
# Volk ZE40: ten arms, each hollowed at its sides, that dive towards the hub
func _ze40(n: int) -> void:
	barrel("face", 0.940, -0.070); foot(0.912, -0.040, n); fan(10, [[0.19, 0, -0.262, 0.066], [0.34, 0, -0.248, 0.050], [0.62, 0, -0.160, 0.044], [0.80, 0, -0.082, 0.052], [0.930, 0, -0.036, 0.078]], 0.13, 0.40)
	hub(-0.248, 0.310, 0.13, n); nuts(-0.244, 0.222, 0.038); cap(-0.240, 0.112, "RAYS", 0.064); write("ZE40", -0.034, 0.038, Vector2(0, 0.905)); write("VOLK RACING", -0.034, 0.028, Vector2(0, -0.905), PI)
# Volk G25: five pairs of straight arms
func _g25(n: int) -> void:
	barrel("face", 0.940, -0.070); foot(0.912, -0.040, n); fan(5, [[0.22, 0.300, -0.230, 0.060], [0.40, 0.205, -0.205, 0.046], [0.68, 0.185, -0.115, 0.043], [0.930, 0.205, -0.036, 0.062]], 0.13, 0.32, true)
	hub(-0.215, 0.325, 0.13, n); nuts(-0.212, 0.232, 0.040); cap(-0.208, 0.115, "RAYS", 0.066); write("G25", -0.034, 0.040, Vector2(0, 0.905)); write("VOLK RACING", -0.034, 0.028, Vector2(0, -0.905), PI)
# Enkei RPF1: six pairs of thin arms, a deep bowl
func _rpf1(n: int) -> void:
	barrel("face", 0.935, -0.080); foot(0.905, -0.045, n); fan(6, [[0.23, 0.270, -0.215, 0.038], [0.42, 0.188, -0.185, 0.031], [0.68, 0.158, -0.110, 0.030], [0.925, 0.152, -0.042, 0.042]], 0.12, 0.42, true)
	hub(-0.200, 0.325, 0.13, n); nuts(-0.197, 0.232, 0.040); cap(-0.192, 0.112, "ENKEI", 0.054); write("ENKEI", -0.036, 0.034, Vector2(0, 0.90)); write("RPF1", -0.036, 0.034, Vector2(0, -0.90), PI)
# Enkei 92: the old net of the eighties, thick crossed bars and a wide lip
func _e92(n: int) -> void:
	barrel("lip", 0.840, -0.150); band(0.770, 0.845, -0.130, n)
	fan(12, [[0.26, 0.05, -0.085, 0.024], [0.52, 0.245, -0.100, 0.023], [0.785, 0.440, -0.134, 0.027]], 0.10, 0.34, true)
	lathe("face", [[-0.20, 0.330], [-0.092, 0.320], [-0.076, 0.298], [-0.072, 0.13]], n / 2); nuts(-0.073, 0.232, 0.038, 4); cap(-0.066, 0.115, "ENKEI", 0.054)
# Work Meister S1: three pieces, deep polished step lip, five broad arms and a ring of bolts
func _meister(n: int) -> void:
	lathe("lip", [[-0.030, 1.008], [-0.006, 1.006], [0.0, 0.994], [-0.001, 0.978], [-0.010, 0.966], [-0.090, 0.955], [-0.115, 0.935], [-0.120, 0.885], [-0.135, 0.868], [-0.27, 0.850]], n); lathe("dark", [[-0.27, 0.852], [-0.40, 0.83], [-0.95, 0.85]], n); band(0.745, 0.852, -0.215, n); studs(-0.215, 0.812, 30, 0.0135)
	fan(5, [[0.18, 0, -0.150, 0.150], [0.36, 0, -0.140, 0.118], [0.58, 0, -0.158, 0.108], [0.765, 0, -0.205, 0.146]], 0.13, 0.17)
	hub(-0.140, 0.325, 0.13, n); nuts(-0.137, 0.228, 0.040, 5, 0.0); cap(-0.134, 0.115, "WORK", 0.062)
	for i in (5 if fine else 0): write("MEISTER", -0.2115, 0.026, Vector2(0, 0.770).rotated(TAU * i / 5.0 + 0.62), TAU * i / 5.0 + 0.62, "dark")
# Work Equip 01: four arms and a very deep dish
func _equip(n: int) -> void:
	barrel("lip", 0.800, -0.340); band(0.700, 0.806, -0.300, n); studs(-0.300, 0.765, 24, 0.0135)
	fan(4, [[0.16, 0, -0.190, 0.190], [0.34, 0, -0.185, 0.150], [0.54, 0, -0.215, 0.146], [0.720, 0, -0.292, 0.200]], 0.12, 0.15, false, PI / 4)
	hub(-0.182, 0.320, 0.13, n); nuts(-0.178, 0.226, 0.040, 4, 0.0); cap(-0.176, 0.115, "WORK", 0.062); write("EQUIP", -0.186, 0.05, Vector2(0, 0.47).rotated(PI / 4), PI / 4, "dark")
# SSR Professor SP1: five thick arms that run over the bolts to the lip
func _sp1(n: int) -> void:
	barrel("lip", 0.885, -0.200); band(0.790, 0.892, -0.180, n); studs(-0.180, 0.850, 35, 0.0125)
	fan(5, [[0.18, 0, -0.205, 0.140], [0.38, 0, -0.190, 0.104], [0.66, 0, -0.158, 0.098], [0.890, 0, -0.140, 0.116]], 0.12, 0.24)
	hub(-0.195, 0.320, 0.13, n); nuts(-0.192, 0.228, 0.040); cap(-0.188, 0.115, "SSR", 0.080)
# Advan GT: five arms that fall in a long curve from the very edge to the hub
func _advan(n: int) -> void:
	barrel("face", 0.945, -0.060); foot(0.918, -0.036, n); fan(5, [[0.18, 0, -0.300, 0.132], [0.36, 0, -0.282, 0.092], [0.60, 0, -0.190, 0.084], [0.80, 0, -0.085, 0.106], [0.935, 0, -0.032, 0.172]], 0.14, 0.26)
	hub(-0.285, 0.330, 0.13, n); nuts(-0.280, 0.232, 0.042); cap(-0.276, 0.118, "ADVAN", 0.054); write("ADVAN", -0.034, 0.040, Vector2(0, 0.875)); write("ADVAN", -0.034, 0.040, Vector2(0, -0.875), PI)
# RS Watanabe: eight short arms with a rib, cast in one, wide lip
func _watanabe(n: int) -> void:
	barrel("lip", 0.855, -0.170); lathe("face", [[-0.17, 0.862], [-0.150, 0.855], [-0.142, 0.842], [-0.150, 0.800], [-0.20, 0.770], [-0.30, 0.765]], n); fan(8, [[0.20, 0, -0.105, 0.075], [0.42, 0, -0.102, 0.074], [0.66, 0, -0.118, 0.082], [0.815, 0, -0.148, 0.120]], 0.13, 0.42)
	fan(8, [[0.30, 0, -0.090, 0.013], [0.42, 0, -0.088, 0.013], [0.66, 0, -0.103, 0.013], [0.80, 0, -0.132, 0.013]], 0.03, 0.4); hub(-0.098, 0.320, 0.12, n); nuts(-0.096, 0.226, 0.042, 4); lathe("face", [[-0.10, 0.135], [-0.052, 0.128], [-0.040, 0.112]], n / 2); lathe("dark", [[-0.042, 0.114], [-0.046, 0.0]], n / 3); write("RS", -0.040, 0.10)
# OZ Ultraleggera: six pairs of slim arms, the middle carved out
func _ultra(n: int) -> void:
	barrel("face", 0.945, -0.060); foot(0.918, -0.036, n); fan(6, [[0.24, 0.215, -0.170, 0.036], [0.44, 0.175, -0.172, 0.027], [0.72, 0.205, -0.105, 0.026], [0.938, 0.245, -0.032, 0.036]], 0.11, 0.44, true)
	hub(-0.158, 0.325, 0.13, n); nuts(-0.155, 0.232, 0.040); cap(-0.150, 0.115, "OZ", 0.105); write("ULTRALEGGERA", -0.032, 0.030, Vector2(0, 0.922)); write("OZ RACING", -0.032, 0.030, Vector2(0, -0.922), PI)
# OZ Rally Racing: a closed white face with a row of slots
func _rally(n: int) -> void:
	barrel("face", 0.930, -0.070); lathe("face", [[-0.050, 0.935], [-0.042, 0.918], [-0.044, 0.835], [-0.060, 0.820], [-0.16, 0.815]], n); fan(15, [[0.40, 0, -0.082, 0.052], [0.58, 0, -0.056, 0.064], [0.850, 0, -0.045, 0.092]], 0.12, 0.16)
	lathe("face", [[-0.20, 0.500], [-0.080, 0.492], [-0.068, 0.478], [-0.082, 0.35], [-0.115, 0.31], [-0.120, 0.13]], n); nuts(-0.119, 0.225, 0.042); cap(-0.110, 0.112, "OZ", 0.105)
	write("RALLY RACING", -0.036, 0.042, Vector2(0, 0.875), 0.0, "dark"); write("OZ RACING", -0.036, 0.042, Vector2(0, -0.875), PI, "dark")
# OZ Superturismo: fifteen fine arms up to the edge
func _stourismo(n: int) -> void:
	barrel("face", 0.945, -0.060); foot(0.915, -0.038, n); fan(15, [[0.22, 0, -0.145, 0.040], [0.46, 0, -0.130, 0.028], [0.74, 0, -0.085, 0.029], [0.935, 0, -0.034, 0.048]], 0.11, 0.42)
	hub(-0.135, 0.330, 0.13, n); nuts(-0.132, 0.232, 0.040); cap(-0.126, 0.115, "OZ", 0.105); write("SUPERTURISMO", -0.034, 0.036, Vector2(0, 0.915), 0.0, "dark"); write("OZ RACING", -0.034, 0.036, Vector2(0, -0.915), PI, "dark")
# Fuchs: five petals, dark between their bright edges
func _fuchs(n: int) -> void:
	barrel("lip", 0.900, -0.110); lathe("face", [[-0.11, 0.905], [-0.105, 0.880], [-0.16, 0.855], [-0.28, 0.85]], n)
	fan(5, [[0.17, 0, -0.085, 0.110], [0.36, 0, -0.055, 0.135], [0.60, 0, -0.052, 0.215], [0.76, 0, -0.072, 0.262], [0.885, 0, -0.112, 0.238]], 0.13, 0.10, false, 0.0, "lip", "lip"); fan(5, [[0.19, 0, -0.081, 0.092], [0.36, 0, -0.050, 0.112], [0.60, 0, -0.047, 0.188], [0.76, 0, -0.067, 0.232], [0.862, 0, -0.098, 0.206]], 0.02, 0.06)
	hub(-0.078, 0.270, 0.12, n); nuts(-0.075, 0.196, 0.040, 5); cap(-0.070, 0.105, "FUCHS", 0.048)
# AMG Monoblock: a smooth disc with five round openings
func _mono(n: int) -> void:
	barrel("face", 0.940, -0.050); var N1 := 20 if fine else 9; var M := 7 if fine else 3
	var prof := func(r: float) -> float: return -0.020 - 0.028 * smoothstep(0.93, 0.80, r) + 0.020 * smoothstep(0.78, 0.50, r) - 0.075 * smoothstep(0.42, 0.24, r)
	var pt := func(y: float, z: float) -> Vector3: return Vector3(prof.call(Vector2(y, z).length()), y, z)
	var nr := func(p: Vector3) -> Vector3: var r := Vector2(p.y, p.z).length(); var d: float = (prof.call(r + 0.004) - prof.call(r - 0.004)) / 0.008; return Vector3(1, -d * p.y / maxf(r, 0.001), -d * p.z / maxf(r, 0.001)).normalized()
	var hr := 0.155; var hc := 0.640
	for i in 5:   # a fifth of the disc: from the line round the opening outwards to the borders of the piece
		var a0 := TAU * i / 5.0; var L := N1 * 4; var g := []
		for j in L + 1:
			var a := TAU * j / L; var dir := Vector2(cos(a), sin(a)); var c := Vector2(hc, 0); var far := 9.0
			far = _reach(c, dir, hr)
			var row := []; for k in M + 1: var w := (c + dir * lerpf(hr, minf(far, 0.75), float(k) / M)).rotated(a0); row.append(pt.call(w.x, w.y))
			g.append(row)
		for j in L:
			for k in M: _quad("face", g[j][k], g[j + 1][k], g[j + 1][k + 1], g[j][k + 1], nr.call(g[j][k]), nr.call(g[j + 1][k]), nr.call(g[j + 1][k + 1]), nr.call(g[j][k + 1]))
		var m := Vector3(0, cos(a0) * hc, sin(a0) * hc)
		for j in L: var p: Vector3 = g[j][0]; var q: Vector3 = g[j + 1][0]; var d := Vector3(0.13, 0, 0); var np := (Vector3(0, m.y - p.y, m.z - p.z)).normalized(); var nq := (Vector3(0, m.y - q.y, m.z - q.z)).normalized(); _quad("face", p, q, q - d, p - d, np, nq, nq, np)
	var dish := []; for k in 10: var r := lerpf(0.482, 0.130, k / 9.0); dish.append([prof.call(r) - (0.0016 if k == 0 else 0.0), r])
	lathe("face", dish, n); lathe("face", [[-0.050, 0.945], [-0.030, 0.930], [-0.0455, 0.90], [prof.call(0.85) - 0.0016, 0.85], [prof.call(0.80) - 0.0016, 0.80]], n); nuts(-0.072, 0.235, 0.040); cap(-0.068, 0.115, "AMG", 0.080)
static func _reach(c: Vector2, dir: Vector2, from: float) -> float:   # how far the fifth of the disc goes this way
	var out := func(t: float) -> bool: var w := c + dir * t; return w.length() > 0.940 or w.length() < 0.440 or absf(w.angle()) > TAU / 10.0 + 0.0001
	var lo := from; var hi := from
	while hi < 0.8 and not out.call(hi): lo = hi; hi += 0.01
	for i in 14:
		var m := (lo + hi) * 0.5
		if out.call(m): hi = m
		else: lo = m
	return lo
# Vossen CVT: ten twisted blades
func _cvt(n: int) -> void:
	barrel("face", 0.950, -0.055); foot(0.925, -0.032, n); fan(10, [[0.20, -0.10, -0.170, 0.070], [0.42, 0.03, -0.165, 0.054], [0.70, 0.18, -0.095, 0.064], [0.942, 0.285, -0.028, 0.098]], 0.12, 0.50)
	hub(-0.158, 0.310, 0.13, n); nuts(-0.156, 0.225, 0.036); cap(-0.152, 0.112, "VOSSEN", 0.046)
# Rotiform BLQ: a flat net of ten crossed pairs, step lip
func _blq(n: int) -> void:
	barrel("lip", 0.910, -0.105); band(0.850, 0.915, -0.088, n)
	fan(10, [[0.23, 0.0, -0.120, 0.034], [0.42, 0.10, -0.118, 0.024], [0.64, 0.215, -0.100, 0.023], [0.868, 0.314, -0.090, 0.031]], 0.09, 0.20, true); fan(10, [[0.52, 0, -0.112, 0.018], [0.868, 0, -0.091, 0.024]], 0.08, 0.20, false, PI / 10.0)
	hub(-0.110, 0.325, 0.13, n); nuts(-0.107, 0.232, 0.038); cap(-0.102, 0.120, "ROTIFORM", 0.038)
# HRE P101: five groups of crossing arms, deep in the middle
func _p101(n: int) -> void:
	barrel("face", 0.950, -0.055); foot(0.925, -0.032, n); fan(5, [[0.22, 0.10, -0.215, 0.048], [0.44, 0.115, -0.190, 0.034], [0.70, 0.185, -0.105, 0.031], [0.942, 0.250, -0.028, 0.042]], 0.12, 0.40, true); fan(5, [[0.24, 0.50, -0.215, 0.044], [0.48, 0.440, -0.178, 0.031], [0.72, 0.300, -0.100, 0.029], [0.942, 0.135, -0.028, 0.038]], 0.12, 0.40, true, 0.0)
	hub(-0.200, 0.320, 0.13, n); nuts(-0.197, 0.228, 0.036); cap(-0.192, 0.112, "HRE", 0.078)
# Ronal Turbo: a fan of slanted blades round a closed middle
func _ronal(n: int) -> void:
	barrel("face", 0.930, -0.075); foot(0.880, -0.055, n); fan(20, [[0.46, 0.0, -0.095, 0.036], [0.68, 0.11, -0.070, 0.046], [0.900, 0.20, -0.052, 0.056]], 0.13, 0.75)
	lathe("face", [[-0.22, 0.530], [-0.090, 0.522], [-0.070, 0.500], [-0.064, 0.40], [-0.088, 0.33], [-0.092, 0.13]], n); nuts(-0.091, 0.228, 0.040, 4); cap(-0.086, 0.115, "RONAL", 0.052)
