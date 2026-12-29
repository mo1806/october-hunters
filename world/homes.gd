class_name Homes
# Houses with the look of their compound (data/estates.json, made by dev/bake_estates.py from the map).
# Each house is a few blocks; its road side gets balconies, tiled towers, porticos or stone, by look.
const F := 3.2
const PEACH := [Color(0.84, 0.57, 0.39), Color(0.90, 0.71, 0.51), Color(0.93, 0.82, 0.65), Color(0.80, 0.50, 0.34)]
const BEIGE := [Color(0.90, 0.79, 0.61), Color(0.86, 0.72, 0.53), Color(0.93, 0.86, 0.72), Color(0.82, 0.70, 0.55)]
const TOWN := [Color(0.90, 0.80, 0.63), Color(0.88, 0.73, 0.55), Color(0.93, 0.89, 0.80), Color(0.80, 0.72, 0.62), Color(0.84, 0.63, 0.47), Color(0.86, 0.84, 0.80), Color(0.78, 0.78, 0.74), Color(0.87, 0.67, 0.38), Color(0.74, 0.55, 0.44), Color(0.72, 0.77, 0.78), Color(0.83, 0.80, 0.66)]
const STONES := [Color(0.80, 0.70, 0.54), Color(0.66, 0.58, 0.47), Color(0.50, 0.47, 0.43)]
const WHITE := Color(0.94, 0.93, 0.90)
const GREY := Color(0.27, 0.28, 0.30)
const IRON := Color(0.035, 0.032, 0.03)
const ROOF := Color(0.50, 0.20, 0.11)
var w: Node3D; var rng := RandomNumberGenerator.new(); var st: SurfaceTool; var rf: SurfaceTool; var tr: SurfaceTool; var rl: SurfaceTool
var t: Transform3D; var W: float; var D: float; var H: float; var fl: int; var look: int; var near: bool; var c: Color; var tanks: Array[Transform3D] = []; var dishes: Array[Transform3D] = []

static func room(world: Node3D) -> void:   # writes the look on every filler house; before Places.room, whose cuts count from the start of the lists
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/estates.json")); var L: Array = world.W.infill
	if world.W.has("sat"): world.W.estate_walls = d.walls; return   # real houses from the satellite (tools/sat/2_land.py) carry their look themselves
	if d.look.size() != L.size(): push_error("estates.json does not fit world.json: run dev/bake_estates.py"); return
	for i in L.size(): L[i].look = d.look[i]
	for i in d.drop: L[int(i)].gone = true
	world.W.estate_walls = d.walls
	for k in ["grass", "trees", "palms"]: world.W[k].append_array(d[k])
static func build(world: Node3D) -> void:
	var o := Homes.new(); o.w = world; o.rng.seed = 41; o._all()

func _all() -> void:
	var g := {}
	for b: Dictionary in w.W.infill:
		if b.has("gone"): continue
		var k := Vector2i(floori(b.p[0][0] / 260), floori(b.p[0][1] / 260))
		if not g.has(k): g[k] = []
		g[k].append(b)
	var tex := {"wall": Build.tex("concrete_wall_009_diff"), "wall_n": Build.tex("concrete_wall_009_nor"), "noise": w.noise}
	var ms := Build.shader("res://shaders/homes.gdshader", tex); var mt := Build.shader("res://shaders/home_trim.gdshader", {"wall": tex.wall, "noise": w.noise}); var mr := Build.shader("res://shaders/home_rail.gdshader", {})
	for k in g:
		st = w.start(); rf = w.start(); tr = w.start(); rl = w.start(); var some := false
		for b: Dictionary in g[k]: _house(b); some = some or near
		w.done(st, ms); w.done(rf, mt, 0, false)
		if some:
			w.done(tr, mt, 620, false); var m: MeshInstance3D = w.done(rl, mr, 420, false)
			if m: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.spread(w.cyl(0.7, 0.7, 1.7, 12), Build.flat(Color(0.55, 0.58, 0.60), 0.5), tanks, 0, 420, 260)
	var dish := w.cyl(0.42, 0.02, 0.16, 12) as CylinderMesh; w.spread(dish, Build.flat(Color(0.62, 0.62, 0.60), 0.5), dishes, 0, 220, 260, false)
	_walls(mt, mr)

func _house(b: Dictionary) -> void:
	var p: Array = b.p; var L: Array = b.look; var e := int(L[2]); var o: Vector3 = (w.v3(p[0]) + w.v3(p[2])) * 0.5; var a: Vector3 = w.v3(p[e]); var q: Vector3 = w.v3(p[(e + 1) % 4]); var z := ((a + q) * 0.5 - o)
	D = z.length() * 2.0; W = a.distance_to(q); z = z.normalized(); t = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), o); look = int(L[0]); fl = int(L[1]); H = fl * F; near = b.d < 235
	var own := look
	if look == 0: var r := rng.randf(); own = 5 if r < 0.44 else (4 if r < 0.66 else (3 if r < 0.84 else (6 if r < 0.95 else 1)))
	match own:
		1: _khamayel()
		2: _modern()
		3: _stone()
		4: _classic()
		5: _block()
		6: _flats()
		7: _brick()
	_top()
# ---- parts ----
func ink(s: SurfaceTool, col: Color, kind := 0.0, more := 0.0) -> void: s.set_color(col); s.set_uv2(Vector2(kind, more))
# one side of a block: runs = [kind, bays] from left to right as seen from outside
func side(f: Transform3D, width: float, y0: float, y1: float, runs: Array, col: Color, lk: int, alt := Color.BLACK) -> void:
	var n := 0.0; var u := float(rng.randi() % 300) * 340.0 / 10.0; u = floorf(u / 3.4) * 3.4; var x := -width * 0.5
	for r: Array in runs: n += r[1]
	for r: Array in runs:
		var l: float = width * r[1] / n; var m: float = r[1] * 3.4; ink(st, alt if r.size() > 2 else col, r[0], lk + 10 * floori((y1 + 0.2) / F))   # no windows above the last floor
		Build.quad(st, f * Vector3(x, y0, 0), f * Vector3(x, y1, 0), f * Vector3(x + l, y1, 0), f * Vector3(x + l, y0, 0), Vector2(u, y0), Vector2(u, y1), Vector2(u + m, y1), Vector2(u + m, y0)); x += l; u += m
func turn(a: float, off: Vector3) -> Transform3D: return t * Transform3D(Basis(Vector3.UP, a), off)
# a block of the house: middle x, back and front z, width, heights
func block(x: float, z0: float, z1: float, ww: float, y0: float, y1: float, front: Array, col: Color, lk: int, sides := 0, alt := Color.BLACK, back := true) -> void:
	var dd := z1 - z0; var n := maxi(1, roundi(dd / 3.4)); var zc := (z0 + z1) * 0.5
	side(turn(0, Vector3(x, 0, z1)), ww, y0, y1, front, col, lk, alt)
	if back: side(turn(PI, Vector3(x, 0, z0)), ww, y0, y1, [[0, maxi(1, roundi(ww / 3.4))]], col, lk)
	for q in [1.0, -1.0]: side(turn(PI * 0.5 * q, Vector3(x + ww * 0.5 * q, 0, zc)), dd, y0, y1, [[2 if dd < 2.5 else sides, n]], col, lk)
	ink(rf, Color(0.62, 0.56, 0.47)); var y := y1 - (0.7 if back else 0.0); var h := ww * 0.5
	Build.quad(rf, t * Vector3(x - h, y, z1), t * Vector3(x - h, y, z0), t * Vector3(x + h, y, z0), t * Vector3(x + h, y, z1), Vector2(0, 0), Vector2(0, dd), Vector2(ww, dd), Vector2(ww, 0))
func box(p: Vector3, s: Vector3, col: Color, kind := 0) -> void: ink(tr, col, kind); w.bx(tr, t, p, s)
func rail(x: float, y: float, z0: float, z1: float, ww: float, h: float, kind: int, col: Color) -> void:   # three sides
	ink(rl, col, kind, h); var a := x - ww * 0.5; var b := x + ww * 0.5; var u := float(rng.randi() % 40)
	for q: Array in [[Vector3(a, y, z1), Vector3(b, y, z1)], [Vector3(b, y, z1), Vector3(b, y, z0)], [Vector3(a, y, z0), Vector3(a, y, z1)]]:
		var l: float = q[0].distance_to(q[1]); var up := Vector3.UP * h
		if l > 0.05: Build.quad(rl, t * q[0], t * (q[0] + up), t * (q[1] + up), t * q[1], Vector2(u, 0), Vector2(u, h), Vector2(u + l, h), Vector2(u + l, 0))
func balcony(x: float, y: float, z: float, ww: float, dep: float, kind: int, slab: Color, col: Color, h := 1.0) -> void:   # kind -1 = plastered parapet
	box(Vector3(x, y - 0.02, z + dep * 0.5), Vector3(ww, 0.22, dep), slab)
	if kind >= 0: rail(x, y + 0.09, z, z + dep - 0.05, ww - 0.1, h, kind, col); return
	box(Vector3(x, y + 0.55, z + dep - 0.06), Vector3(ww, 0.95, 0.12), col)
	for q in [-1.0, 1.0]: box(Vector3(x + q * (ww * 0.5 - 0.06), y + 0.55, z + dep * 0.5), Vector3(0.12, 0.95, dep), col)
func hip(s: SurfaceTool, x: float, z: float, ww: float, dd: float, y: float, h: float, col := ROOF) -> void:   # tiled roof
	ink(s, col, 1); var a := ww * 0.5; var b := dd * 0.5; var r := maxf(0.0, (ww - dd) * 0.5); var r2 := maxf(0.0, (dd - ww) * 0.5); var sl := Vector2(minf(a, b), h).length(); var o := Vector3(x, y, z)
	var A := o + Vector3(-a, 0, b); var B := o + Vector3(a, 0, b); var C := o + Vector3(a, 0, -b); var E := o + Vector3(-a, 0, -b); var P := o + Vector3(-r, h, r2); var Q := o + Vector3(r, h, r2); var R := o + Vector3(r, h, -r2); var S := o + Vector3(-r, h, -r2)
	_face(s, A, P, Q, B, ww, sl); _face(s, B, Q, R, C, dd, sl); _face(s, C, R, S, E, ww, sl); _face(s, E, S, P, A, dd, sl)
	Build.quad(s, t * A, t * B, t * C, t * E, Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0))
func _face(s: SurfaceTool, a: Vector3, b: Vector3, q: Vector3, d: Vector3, l: float, sl: float) -> void:
	var m := a.distance_to(d); var i := (m - b.distance_to(q)) * 0.5; var n := ((q if i > m * 0.49 else b) - a).cross(d - a) * -1.0; n = (t.basis * n).normalized()
	if n.y < 0: n = -n
	for v: Array in [[a, Vector2(0, 0)], [b, Vector2(i, sl)], [q, Vector2(m - i, sl)], [a, Vector2(0, 0)], [q, Vector2(m - i, sl)], [d, Vector2(m, 0)]]: s.set_normal(n); s.set_uv(v[1]); s.add_vertex(t * (v[0] as Vector3))
func bays(ww := W) -> int: return maxi(1, roundi(ww / 3.4))
func pick(a: Array) -> Color: return a[rng.randi() % a.size()]
func _top() -> void:   # stair hut, water tank, dish
	var x := W * rng.randf_range(-0.22, 0.22); ink(rf, c); w.bx(rf, t, Vector3(x, H + 1.1, -D * 0.2), Vector3(3.4, 2.7, 3.8))
	if rng.randf() < 0.6: tanks.append(t * Transform3D(Basis.IDENTITY, Vector3(-x - signf(x) * 1.6, H + 0.4, -D * rng.randf_range(0.1, 0.3))))
	if near and look != 2 and look != 3: for i in rng.randi() % (3 if look != 7 else 6): dishes.append(t * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)) * Basis(Vector3.RIGHT, 0.9), Vector3(W * rng.randf_range(-0.42, 0.42), H + 1.1, D * 0.5 - rng.randf_range(0.6, 3.0))))
func aircon(n: int) -> void:
	for i in n: box(Vector3((float(rng.randi() % bays()) + 0.5) / bays() * W - W * 0.5 + 1.15, (1 + rng.randi() % maxi(1, fl - 1)) * F + 0.55, D * 0.5 + 0.2), Vector3(0.80, 0.55, 0.34), Color(0.70, 0.70, 0.67), 2)
# ---- looks ----
func _khamayel() -> void:   # peach flats with tiled towers on the corners and dark iron balconies
	c = pick(PEACH); var n := bays(); var two := W > 15.0; var tw := 4.0; var f := []
	for i in n: f.append([0 if (i == 0 or (two and i == n - 1)) else (8 if i % 2 == 1 else 1), 1])
	block(0, -D * 0.5, D * 0.5, W, -0.3, H + 0.8, f, c, 1); var x := W * 0.5 - tw * 0.5
	for q in ([-1.0, 1.0] if two else [[-1.0, 1.0][rng.randi() % 2]]):
		block(q * x, D * 0.5 - 3.2, D * 0.5 + 1.1, tw, -0.3, H + 1.7, [[0, 1]], pick(PEACH) if rng.randf() < 0.3 else c.lerp(Color(0.95, 0.86, 0.72), 0.45), 1, 0, Color.BLACK, true); hip(rf, q * x, D * 0.5 - 1.05, tw + 1.1, 5.4, H + 1.7, 1.5)
	if not near: return
	box(Vector3(0, H + 0.86, 0), Vector3(W + 0.36, 0.22, D + 0.36), Color(0.94, 0.86, 0.72))
	for i in n:
		if f[i][0] == 0: continue
		for k in range(1, fl): balcony((i + 0.5) / n * W - W * 0.5, k * F, D * 0.5, W / n - 0.3, 1.15, 0, Color(0.93, 0.85, 0.71), IRON)
	box(Vector3(0, 2.75, D * 0.5 + 0.8), Vector3(3.0, 0.2, 1.6), Color(0.93, 0.85, 0.71)); aircon(2)
func _modern() -> void:   # white cubes, a dark volume, a wood panel, glass balconies
	c = WHITE; var sg := 1.0 if rng.randf() < 0.5 else -1.0; var a := W * 0.58; var x := sg * (W - a) * 0.5; var low := maxi(1, fl - 1) * F
	block(-x, -D * 0.5, D * 0.5, a, -0.3, H + 0.5, [[7, bays(a)]] if rng.randf() < 0.5 else [[7, 1], [0, maxi(1, bays(a) - 1)]], c, 2)
	block(sg * a * 0.5, -D * 0.5 + 0.6, D * 0.5 + 1.0, W - a, -0.3, low + 0.5 if fl > 2 else H + 0.9, [[7, 1], [6, 0.5]], GREY, 2)
	if not near: return
	var e := -x; box(Vector3(e, H + 0.45, 0.5), Vector3(a + 0.5, 0.34, D + 1.6), WHITE); box(Vector3(e - sg * (a * 0.5 + 0.1), H * 0.5 + F * 0.5 + 0.1, D * 0.5 + 0.55), Vector3(0.3, H - F, 1.2), WHITE)
	for k in range(1, fl): balcony(e, k * F, D * 0.5, a - 0.2, 1.25, 2, WHITE, WHITE)
	box(Vector3(sg * a * 0.5, 2.7, D * 0.5 + 1.7), Vector3(W - a + 0.6, 0.22, 1.8), GREY)
	if fl > 2: rail(sg * a * 0.5, low + 0.5, -D * 0.5 + 0.7, D * 0.5 + 0.9, W - a - 0.2, 0.8, 2, WHITE)
func _stone() -> void:   # white villas and twin houses with a stone clad middle
	c = WHITE.lerp(Color(0.92, 0.87, 0.78), rng.randf() * 0.6); var s := pick(STONES); var n := bays(); var m := 3.6 if n % 2 == 1 else W * 0.36; var f := []
	for i in n: f.append([1 if i % 2 == 0 else 0, 1])
	block(0, -D * 0.5, D * 0.5, W, -0.3, H + 0.8, f, c, 3)
	block(0, D * 0.5 - 2.0, D * 0.5 + 0.7, m, -0.3, H + 1.6, [[5, maxi(1, roundi(m / 3.4))]], s, 3, 5)
	if not near: return
	box(Vector3(0, H + 0.80, 0), Vector3(W + 0.5, 0.20, D + 0.5), s.lerp(Color.BLACK, 0.45)); box(Vector3(0, H + 1.62, D * 0.5 - 0.65), Vector3(m + 0.4, 0.18, 3.1), c)
	for i in n:
		if f[i][0] == 0 or absf((i + 0.5) / n - 0.5) * W < m * 0.5: continue
		for k in range(1, fl): balcony((i + 0.5) / n * W - W * 0.5, k * F, D * 0.5, W / n - 0.1, 1.3, 2 if s != STONES[0] else 0, c, IRON)
	box(Vector3(0, 2.75, D * 0.5 + 1.4), Vector3(m + 0.6, 0.24, 1.8), s.lerp(Color.BLACK, 0.4)); box(Vector3(0, 0.1, D * 0.5 + 1.5), Vector3(m, 0.4, 1.8), s, 5)
	for q in [-1.0, 1.0]: box(Vector3(q * W * 0.5, H * 0.5, D * 0.5), Vector3(0.36, H, 0.36), s, 5)
func _classic() -> void:   # beige, arched windows, stone balusters, a portico with a gable
	c = pick(BEIGE); var n := bays(); var hi := c.lerp(Color(1.0, 0.95, 0.85), 0.55); var f := []; var mid := n / 2
	for i in n: f.append([8 if i == mid or (n > 4 and i % 2 == 0 and i > 0 and i < n - 1) else 0, 1])
	block(0, -D * 0.5, D * 0.5, W, -0.3, H + 0.3, f, c, 4)
	if not near: return
	box(Vector3(0, H + 0.12, 0), Vector3(W + 0.5, 0.18, D + 0.5), hi); box(Vector3(0, H + 0.34, 0), Vector3(W + 0.9, 0.26, D + 0.9), hi); rail(0, H + 0.46, -D * 0.5, D * 0.5 + 0.2, W + 0.4, 0.9, 1, hi)
	var xm := (mid + 0.5) / n * W - W * 0.5; var ph := (minf(fl, 3) if fl <= 3 else 2.0) * F
	for q: float in [-1.0, 1.0]:
		for off in ([0.0, 0.55] if fl <= 3 else [0.0]): ink(tr, hi); _column(Vector3(xm + q * (1.75 + off), 0, D * 0.5 + 1.75), 0.21, ph)
	box(Vector3(xm, ph + 0.18, D * 0.5 + 1.0), Vector3(5.2, 0.42, 2.2), hi)
	if fl <= 3: _gable(Vector3(xm, ph + 0.39, D * 0.5 + 2.1), 5.6, 1.25, hi)
	for i in n:
		if f[i][0] != 8: continue
		for k in range(1, fl): balcony((i + 0.5) / n * W - W * 0.5, k * F, D * 0.5, (3.2 if i == mid else W / n - 0.5), 1.35 if i == mid else 1.0, 1 if i == mid or look == 4 and fl < 4 else 0, hi, hi if i == mid or look == 4 and fl < 4 else IRON, 0.95)
	aircon(1 if fl < 4 else 3)
func _column(p: Vector3, r: float, h: float) -> void:
	for i in 8:
		var a := TAU * i / 8.0; var b := TAU * (i + 1) / 8.0; var A := p + Vector3(cos(a) * r, 0, -sin(a) * r); var B := p + Vector3(cos(b) * r, 0, -sin(b) * r); var up := Vector3.UP * h; var u := r * a
		Build.quad(tr, t * A, t * (A + up), t * (B + up), t * B, Vector2(u, 0), Vector2(u, h), Vector2(u + 0.17, h), Vector2(u + 0.17, 0))
	w.bx(tr, t, p + Vector3(0, 0.15, 0), Vector3(r * 2.7, 0.3, r * 2.7)); w.bx(tr, t, p + Vector3(0, h - 0.12, 0), Vector3(r * 2.7, 0.24, r * 2.7))
func _gable(p: Vector3, ww: float, h: float, col: Color) -> void:   # triangle over the door, with its two sloping roofs back to the wall
	ink(tr, col); var A := p + Vector3(-ww * 0.5, 0, 0); var B := p + Vector3(0, h, 0); var C := p + Vector3(ww * 0.5, 0, 0); var back := Vector3(0, 0, -2.3); var n := t.basis.z
	for v: Vector3 in [A, B, C]: tr.set_normal(n); tr.set_uv(Vector2(v.x, v.y)); tr.add_vertex(t * v)
	ink(tr, ROOF, 1); var l := A.distance_to(B); var o := Vector3(0, 0.03, 0.2)
	Build.quad(tr, t * (A + back + o), t * (B + back + o), t * (B + o), t * (A + o), Vector2(0, 0), Vector2(0, l), Vector2(2.4, l), Vector2(2.4, 0)); Build.quad(tr, t * (C + o), t * (B + o), t * (B + back + o), t * (C + back + o), Vector2(0, 0), Vector2(0, l), Vector2(2.4, l), Vector2(2.4, 0))
func _block() -> void:   # flats of the town: stair in the middle, balconies on both sides, washing, air conditioners
	c = pick(TOWN); var n := bays(); var f := []; var mid := n / 2; var shop := look == 0 and fl > 3 and rng.randf() < 0.22; var lk := 5 if fl >= 5 and rng.randf() < 0.4 else 0
	for i in n: f.append([4 if shop else (1 if i == 0 or i == n - 1 or (n > 5 and i % 2 == 0) else 0), 1])
	block(0, -D * 0.5, D * 0.5, W, -0.3, H + 0.9, f, c, lk); var xm := (mid + 0.5) / n * W - W * 0.5; var other := pick(TOWN)
	block(xm, D * 0.5 - 2.0, D * 0.5 + 0.8, 3.0, -0.3, H + 2.0, [[3, 1]], other, lk, 2)
	if not near: return
	var kind := -1 if rng.randf() < 0.6 else 0; var pc := c.lerp(other, 0.6) if kind < 0 else IRON
	for i in n:
		if i == mid or (f[i][0] != 1 and not (shop and (i == 0 or i == n - 1))): continue
		var x := (i + 0.5) / n * W - W * 0.5
		for k in range(1, fl):
			balcony(x, k * F, D * 0.5, W / n - 0.15, 1.2, kind, c, pc)
			if rng.randf() < 0.22: ink(rl, Color(rng.randf(), 0.5, 0.5), 3, 1.0); var y := k * F - 0.15; var a := x - 1.2; Build.quad(rl, t * Vector3(a, y, D * 0.5 + 1.45), t * Vector3(a, y + 1.0, D * 0.5 + 1.45), t * Vector3(a + 2.4, y + 1.0, D * 0.5 + 1.45), t * Vector3(a + 2.4, y, D * 0.5 + 1.45), Vector2(a + 90, 0), Vector2(a + 90, 1), Vector2(a + 92.4, 1), Vector2(a + 92.4, 0))
	box(Vector3(0, H + 0.92, 0), Vector3(W + 0.24, 0.14, D + 0.24), c.lerp(WHITE, 0.4)); box(Vector3(xm, 2.7, D * 0.5 + 1.4), Vector3(3.0, 0.18, 1.3), other); aircon(3 + rng.randi() % 3)
func _flats() -> void:   # newer flats: grey bands behind long white balconies
	c = Color(0.62, 0.61, 0.59) if rng.randf() < 0.5 else Color(0.80, 0.77, 0.71); var n := bays(); var f := []
	for i in n: f.append([2, 1, 1] if i == n / 2 else [1, 1])
	block(0, -D * 0.5, D * 0.5, W, -0.3, H + 0.7, f, c, 6, 0, GREY)
	if not near: return
	var g := W / n; var l := (n / 2) * g; var r := W - l - g
	for q: Array in [[-W * 0.5 + l * 0.5, l], [W * 0.5 - r * 0.5, r]]:
		if q[1] < 2.0: continue
		for k in range(1, fl + 1): box(Vector3(q[0], k * F - 0.04, D * 0.5 + 0.7), Vector3(q[1], 0.34, 1.4), WHITE); if k < fl: rail(q[0], k * F + 0.12, D * 0.5, D * 0.5 + 1.33, q[1] - 0.1, 0.95, 2 if c.r < 0.7 else 0, IRON)
		for x in [-1.0, 1.0]: box(Vector3(q[0] + x * (q[1] * 0.5 - 0.1), H * 0.5 + F * 0.5, D * 0.5 + 0.7), Vector3(0.22, H - F, 1.36), WHITE)
	aircon(2)
const REDS := [Color(0.56, 0.27, 0.17), Color(0.62, 0.33, 0.21), Color(0.50, 0.25, 0.17), Color(0.66, 0.38, 0.25)]
func _brick() -> void:   # informal flats: bare red brick between concrete slabs and columns, some fronts plastered, iron bars waiting on the roof
	var plain := rng.randf() < 0.28; c = pick(TOWN) if plain else pick(REDS); var n := bays(); var f := []; var shop := rng.randf() < 0.4 and near
	for i in n: f.append([4 if shop else (1 if (i + fl) % 2 == 0 else 0), 1])
	var bare: Color = pick(REDS); var z1 := D * 0.5; block(0, -D * 0.5, z1, W, -0.3, H + 0.8, f, c, 0 if plain else 7, 0)
	if plain: for q in [1.0, -1.0]: side(turn(PI * 0.5 * q, Vector3(W * 0.5 * q + 0.03 * q, 0, 0)), D, -0.3, H + 0.8, [[2, maxi(1, roundi(D / 3.4))]], bare, 7)
	if not near: return
	for i in n:
		if f[i][0] != 1 and not shop: continue
		if (i + fl) % 2: continue
		var x := (i + 0.5) / n * W - W * 0.5
		for k in range(1, fl): balcony(x, k * F, z1, W / n - 0.2, 0.95, -1, Color(0.46, 0.44, 0.41), pick(TOWN) if rng.randf() < 0.5 else bare)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]: box(Vector3(x * (W * 0.5 - 0.2), H + 1.5, z * (D * 0.5 - 0.2)), Vector3(0.3, 1.5, 0.3), Color(0.44, 0.42, 0.39))
	aircon(1 + rng.randi() % 3)
# ---- the walls around the compounds ----
func _walls(mt: Material, mr: Material) -> void:
	var g := {}
	for q: Dictionary in w.W.estate_walls:
		for i in q.p.size() - 1:
			var k := Vector2i(floori(q.p[i][0] / 260), floori(q.p[i][1] / 260))
			if not g.has(k): g[k] = []
			g[k].append([q.k, w.v3(q.p[i]), w.v3(q.p[i + 1])])
	for k in g:
		tr = w.start(); rl = w.start()
		for q: Array in g[k]: _fence(q[0], q[1], q[2])
		w.done(tr, mt, 700, false); var m: MeshInstance3D = w.done(rl, mr, 380, false)
		if m: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _fence(kind: String, a: Vector3, b: Vector3) -> void:
	var L := a.distance_to(b)
	if L < 0.4: return
	var x := (b - a) / L; t = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), a); var n := maxi(1, roundi(L / 4.2)); var l := L / n
	var col: Color = {"peach": Color(0.92, 0.80, 0.62), "white": Color(0.90, 0.89, 0.86), "classic": Color(0.88, 0.76, 0.58)}[kind]; var low := 0.95 if kind == "peach" else (1.75 if kind == "white" else 1.25)
	box(Vector3(L * 0.5, low * 0.5 - 0.15, 0), Vector3(L, low + 0.3, 0.22), col); box(Vector3(L * 0.5, low + 0.04, 0), Vector3(L, 0.09, 0.34), GREY if kind == "white" else col.lerp(WHITE, 0.5))
	var top := {"peach": 1.15, "white": 0.55, "classic": 0.85}[kind] as float
	for i in n + 1: box(Vector3(i * l, (low + top) * 0.5, 0), Vector3(0.46, low + top + 0.3, 0.46), GREY if kind == "white" else col); box(Vector3(i * l, low + top + 0.2, 0), Vector3(0.62, 0.12, 0.62), col.lerp(WHITE, 0.5))
	ink(rl, IRON if kind != "classic" else Color(0.92, 0.84, 0.70), 0 if kind != "classic" else 4, top); var y := Vector3.UP * (low + 0.08); var up := Vector3.UP * top
	Build.quad(rl, t * y, t * (y + up), t * (y + up + Vector3.RIGHT * L), t * (y + Vector3.RIGHT * L), Vector2(0, 0), Vector2(0, top), Vector2(L, top), Vector2(L, 0))
	for s in ([-1.0, 1.0] if kind == "peach" else []): box(Vector3(L * 0.5, 0.75, s * 0.75), Vector3(L, 1.6 + 0.3 * s, 0.9), Color(0.085, 0.15, 0.035), 3)
