extends RefCounted
# The dashboard, console and steering wheel of one real car, from data/dash.json (written by tools/dash_conf.py after photographs).
# Everything there is in centimetres: x from the middle of the car (70 = at the door), y from the edge of the dashboard, seen from the seats.
# A shape is laid on the dashboard, so it follows its curve; below -28 it goes down the slope to the console, "c" shapes lie on the console (x, z).
static var conf := {}
static var made := {}
static func has(id: String) -> bool:
	if conf.is_empty(): conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/dash.json"))
	return conf.has(id)
static func about(id: String) -> Dictionary: return conf[id] if has(id) else {}
class Bag:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var i := PackedInt32Array(); var art := false
	func add(p: Vector3, m: Vector3, k: Color, q: Vector2) -> int: v.append(p); n.append(m); c.append(k); u.append(q); return v.size() - 1
	func quad(a: int, b: int, d: int, e: int) -> void:   # turned so that it faces the way its corners say
		var g := (v[d] - v[a]).cross(v[b] - v[a]); i.append_array(PackedInt32Array([a, b, d, b, e, d] if g.dot(n[a] + n[d]) > 0 else [a, d, b, b, d, e]))
	func mesh() -> ArrayMesh:
		if v.is_empty(): return null
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV if art else Mesh.ARRAY_TEX_UV2] = u; a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
	func put(m: Mesh, kind: int, k: Color, t: Transform3D) -> void:   # a ready mesh, e.g. a ring
		var a: Array = m.get_mesh_arrays() if m is PrimitiveMesh else m.surface_get_arrays(0); var b := v.size(); var q := Vector2(kind, 0); var P: PackedVector3Array = a[0]; var N: PackedVector3Array = a[1]
		for j in P.size(): v.append(t * P[j]); n.append((t.basis * N[j]).normalized()); c.append(k); u.append(q)
		for j: int in a[Mesh.ARRAY_INDEX]: i.append(j + b)
const SKIN := [Vector2(0.20, -0.640), Vector2(0.0, -0.622), Vector2(-0.016, -0.595), Vector2(-0.040, -0.580), Vector2(-0.092, -0.585), Vector2(-0.12, -0.592), Vector2(-0.17, -0.602), Vector2(-0.215, -0.612), Vector2(-0.245, -0.625), Vector2(-0.30, -0.66), Vector2(-0.60, -0.70)]
var top: float; var z0: float; var con: float; var w: float; var sw: float; var foot_z: float; var foot_y: float; var out: float
var solid := Bag.new(); var small := Bag.new(); var pics := Bag.new()
func wide(x: float) -> float: var a := absf(x); return x * 0.01 if a <= 20.0 else signf(x) * (20.0 + (a - 20.0) * (w * 100.0 - 20.0) / 50.0) * 0.01
func deep(x: float, y: float) -> float:   # how far back the face stands, x and y in metres
	var s := -0.70
	for k in SKIN.size() - 1:
		if y <= SKIN[k].x and y >= SKIN[k + 1].x: s = remap(y, SKIN[k].x, SKIN[k + 1].x, SKIN[k].y, SKIN[k + 1].y); break
	var m := -out if y > -0.27 else lerpf(-out, foot_z, clampf((-0.27 - y) / maxf(0.02, -0.27 - foot_y), 0.0, 1.0))
	return lerpf(m, s + 0.004, smoothstep(sw, sw + 0.03, absf(x)))
func at(x: float, y: float, lift: float, c: int) -> Vector3:   # centimetres to car space
	if c == 1: return Vector3(x * 0.01, con + 0.0075 + lift * 0.01, z0 + y * 0.01)
	var X := wide(x); return Vector3(X, top + y * 0.01, z0 + deep(X, y * 0.01) + lift * 0.01)
func face(x: float, y: float, c: int) -> Vector3:
	if c == 1: return Vector3.UP
	var a := at(x + 0.4, y, 0, 0) - at(x - 0.4, y, 0, 0); var b := at(x, y + 0.4, 0, 0) - at(x, y - 0.4, 0, 0); return a.cross(b).normalized()
static func spans(p: PackedVector2Array, x: float) -> Array:   # where a line across the shape is inside it
	var o: Array = []
	for k in p.size():
		var a := p[k]; var b := p[(k + 1) % p.size()]
		if (a.x <= x) != (b.x <= x): o.append(a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x))
	o.sort(); return o
static func poly(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in range(0, a.size(), 2): p.append(Vector2(a[k], a[k + 1]))
	return p
static func turned(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in p: o.append(Vector2(q.y, q.x))
	return o
func plate(b: Bag, p: PackedVector2Array, lift: float, kind: int, col: Color, c := 0, thick := 1.4, place := Callable(), look := Callable()) -> void:
	if not place.is_valid():
		place = at.bind(c)
		look = face.bind(c)
	var xs: Array = []; var lo := INF; var hi := -INF; var q := Vector2(kind, 0)
	for k in p: xs.append(k.x); lo = minf(lo, k.x); hi = maxf(hi, k.x)
	var steps := int((hi - lo) / 2.5)
	for k in steps: xs.append(lerpf(lo, hi, (k + 1.0) / (steps + 1.0)))
	xs.sort()
	for k in xs.size() - 1:
		var x0: float = xs[k]; var x1: float = xs[k + 1]
		if x1 - x0 < 0.004: continue
		var s0 := spans(p, x0 + 0.001); var s1 := spans(p, x1 - 0.001)
		if s0.size() != s1.size(): continue
		for j in range(0, s0.size() - 1, 2):
			var tall_: float = maxf(s0[j + 1] - s0[j], s1[j + 1] - s1[j]); var R := clampi(ceili(tall_ / 3.0), 1, 8); var last := []
			for r in R + 1:
				var y0 := lerpf(s0[j], s0[j + 1], r / float(R)); var y1 := lerpf(s1[j], s1[j + 1], r / float(R)); var now := [b.add(place.call(x0, y0, lift), look.call(x0, y0), col, q), b.add(place.call(x1, y1, lift), look.call(x1, y1), col, q)]
				if r > 0: b.quad(last[0], last[1], now[0], now[1])
				last = now
	var turn := 1.0 if Geometry2D.is_polygon_clockwise(p) else -1.0   # the rim, its light falling round the corner
	for k in p.size():
		var a := p[k]; var e := p[(k + 1) % p.size()]
		if a.distance_to(e) < 0.01: continue
		var o2 := (e - a).orthogonal().normalized() * turn; var pa: Vector3 = place.call(a.x, a.y, lift); var pe: Vector3 = place.call(e.x, e.y, lift); var ox: Vector3 = (place.call(a.x + o2.x, a.y + o2.y, lift) - pa).normalized(); var na: Vector3 = look.call(a.x, a.y)
		if ox.length() < 0.5 or signf(ox.dot(place.call(a.x + o2.x * 0.1, a.y + o2.y * 0.1, lift) - pa)) < 0: ox = -ox
		var edge := (ox + na * 0.7).normalized(); var back: Vector3 = -na * thick * 0.01 if thick < 4.0 else Vector3(0, 0, -thick * 0.01)
		b.quad(b.add(pa, edge, col, q), b.add(pe, edge, col, q), b.add(pa + back, ox, col, q), b.add(pe + back, ox, col, q))
func slot(p: PackedVector2Array, lift: float, n: int, upright: bool, tab: Color, c := 0) -> void:   # the dark mouth of a vent with its slats
	plate(small, p, lift, 0, Color(0.004, 0.004, 0.004), c, 0.3)
	var f := turned(p) if not upright else p; var lo := INF; var hi := -INF   # slats run across: find where each begins and ends
	for q in f: lo = minf(lo, q.x); hi = maxf(hi, q.x)
	for k in n:
		var t := lerpf(lo, hi, (k + 0.5) / n); var s := spans(f, t)
		for j in range(0, s.size() - 1, 2):
			var h := minf(0.24, (hi - lo) / n * 0.30); var r := PackedVector2Array([Vector2(s[j], t - h), Vector2(s[j + 1], t - h), Vector2(s[j + 1], t + h), Vector2(s[j], t + h)]); plate(small, turned(r) if upright else r, lift + 0.35, 0, Color(0.035, 0.035, 0.037), c, 0.5)
	var m := (lo + hi) * 0.5; var g := spans(f, m)
	if g.size() > 1: var y: float = (g[0] + g[1]) * 0.5; var hh := (hi - lo) * 0.13; var r := PackedVector2Array([Vector2(y - 0.55, m - hh), Vector2(y + 0.55, m - hh), Vector2(y + 0.55, m + hh), Vector2(y - 0.55, m + hh)]); plate(small, turned(r) if upright else r, lift + 0.6, 0, tab, c, 0.5)
func lean(x: float, y: float, c: int) -> Basis:   # so that +z looks out of the face there
	if c == 1: return Basis(Vector3.RIGHT, -PI / 2)
	var d := (deep(wide(x), (y + 1.0) * 0.01) - deep(wide(x), (y - 1.0) * 0.01)) / 0.02; return Basis(Vector3.RIGHT, atan(d))
func knob(p: Vector3, b: Basis, r: float, col: Color, ring: Color) -> void:
	var t := b * Basis(Vector3.RIGHT, PI / 2); small.put(Cabin.tube(r * 0.90, r, 0.017, 22), 11, col, Transform3D(t, p + b.z * 0.006)); small.put(Cabin.ring(r * 0.96, 0.0012, 22, 6), 4, ring, Transform3D(t, p + b.z * 0.0145)); small.put(Cabin.ring(r * 1.10, 0.0011, 22, 5), 4, ring * 0.7, Transform3D(t, p)); small.put(Cabin.soft(Vector3(0.0009, r * 0.34, 0.0008), 0.0006, 1), 0, Color(0.8, 0.8, 0.8), Transform3D(b, p + b.z * 0.015 + b.y * r * 0.52))
func picture(p: Vector3, b: Basis, r: Array, wd: float, glow: float, cut: bool) -> void:
	var h: float = wd * r[3] / r[2]; var u := Vector2(r[0], r[1]) / 1024.0; var e := u + Vector2(r[2], r[3]) / 1024.0; var c := Color(glow, 1.0 if cut else 0.0, 0); var x := b.x * wd * 0.5; var y := b.y * h * 0.5; var k := pics.v.size()
	for q in [[-x + y, u], [x + y, Vector2(e.x, u.y)], [x - y, e], [-x - y, Vector2(u.x, e.y)]]: pics.add(p + q[0], b.z, c, q[1])
	pics.i.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))
func _parts(d: Dictionary) -> void:
	for q: Dictionary in d.parts:
		var c := int(q.get("c", 0)); var lift: float = q.get("l", 0.4); var col := Cabin.tone(q.get("rgb", [30, 30, 33]))
		match q.t:
			"plate": plate(small if q.get("fine", 0) == 1 else solid, poly(q.p), lift, int(q.k), col, c, q.get("deep", 1.4))
			"vent":
				var p := poly(q.p); plate(solid, p, lift, int(q.k), col, c, q.get("deep", 1.4)); var i := Geometry2D.offset_polygon(p, -float(q.f), Geometry2D.JOIN_ROUND)
				if i.size(): slot(i[0], lift + 0.12, int(q.n), q.get("up", 0) == 1, col if int(q.k) != 0 else Color(0.05, 0.05, 0.052), c)
			"round":
				var p := at(q.x, q.y, lift, c); var b := lean(q.x, q.y, c); var t := b * Basis(Vector3.RIGHT, PI / 2); var r: float = q.r * 0.01
				solid.put(Cabin.tube(r * 1.02, r * 1.06, 0.02, 32), 0, Color(0.02, 0.02, 0.021), Transform3D(t, p - b.z * 0.008)); small.put(Cabin.tube(r * 0.9, r * 0.9, 0.001, 28), 0, Color(0.004, 0.004, 0.004), Transform3D(t, p + b.z * 0.003)); solid.put(Cabin.ring(r * 0.95, 0.0011 * q.get("f", 5.0), 36, 8), int(q.k), col, Transform3D(t, p + b.z * 0.003))
				var tilt := b * Basis(Vector3.BACK, q.get("a", 0.0))
				for k in 5: var y := lerpf(-r, r, (k + 0.5) / 5) * 0.84; small.put(Cabin.soft(Vector3(sqrt(maxf(0.0001, r * r * 0.74 - y * y)), 0.0018, 0.005), 0.0015, 1), 0, Color(0.05, 0.05, 0.052), Transform3D(tilt * Basis(Vector3.RIGHT, 0.5), p + tilt * Vector3(0, y, 0.004)))
				small.put(Cabin.soft(Vector3(0.007, 0.005, 0.004), 0.002, 1), int(q.k), col, Transform3D(tilt, p + b.z * 0.010))
			"knob": knob(at(q.x, q.y, lift, c), lean(q.x, q.y, c), q.r * 0.01, Cabin.tone(q.get("rgb", [36, 36, 39])), Cabin.tone(q.get("ring", [200, 200, 205])))
			"art": var b := lean(q.x, q.y, c); picture(at(q.x, q.y, lift, c), b, q.uv, q.w * 0.01, q.get("glow", 0.3), q.get("cut", 0) == 1)
			"screen":   # stands on the dashboard: its glass, its frame, its foot
				var b := Basis.from_euler(Vector3(-0.15, q.get("yaw", 0.0), 0)); var p := Vector3(q.x * 0.01, top + q.y * 0.01, z0 + q.get("z", -61.5) * 0.01); var hw: float = q.w * 0.005; var hh: float = q.h * 0.005; var rim: float = q.get("rim", 1.0) * 0.01
				solid.put(Cabin.soft(Vector3(hw + rim, hh + rim, 0.008), 0.0075, 4), 5, Color(0.010, 0.010, 0.011), Transform3D(b, p)); solid.put(Cabin.soft(Vector3(hw + rim + 0.003, hh + rim + 0.003, 0.007), 0.007, 4), int(q.get("k", 0)), col, Transform3D(b, p - b.z * 0.004)); solid.put(Cabin.soft(Vector3(hw * 0.5, 0.035, 0.03), 0.012, 3), 0, Color(0.014, 0.014, 0.015), Transform3D(Basis(), Vector3(p.x, p.y - hh - 0.02, p.z - 0.035)))
				var g := p + b * Vector3(0, (hh - q.w * 0.01 * q.uv[3] / q.uv[2] * 0.5), 0.0086); picture(g, b, q.uv, q.w * 0.01, q.get("glow", 1.2), false)
static func dress(c: Cabin, id: String, S: Vector3, w_: float, top_: float, con_: float) -> void:
	if not made.has(id):
		var d: Dictionary = about(id); var o: RefCounted = (load("res://vehicles/dash.gd") as GDScript).new(); o.top = top_; o.z0 = S.z; o.con = con_; o.w = w_; o.sw = d.get("sw", 14.0) * 0.01; o.out = d.get("out", 55.4) * 0.01; o.foot_z = d.get("foot", -47.0) * 0.01; o.foot_y = con_ - top_ + 0.008; o.pics.art = true
		o._parts(d); made[id] = [o.solid.mesh(), o.small.mesh(), o.pics.mesh()]
	for k in 3:
		if made[id][k]:
			var key := [c.skin if k < 2 else c.art, k > 0]
			if not c.bag.has(key): c.bag[key] = SurfaceTool.new()
			(c.bag[key] as SurfaceTool).append_from(made[id][k], 0, Transform3D())
# ---- the steering wheel: one mesh that turns, one of drawn pieces ----
static func ring_flat(r: float, th: float, cut: float) -> ArrayMesh:   # cut: how much of the bottom is straight
	var a := Cabin.ring(r, th, 64, 12).get_mesh_arrays(); var v: PackedVector3Array = a[0]
	for i in v.size():
		var g := atan2(v[i].z, v[i].x); var m := Vector3(cos(g) * r, 0, sin(g) * r); var o := v[i] - m; var lim := r * (1.0 - cut)
		if m.z > lim: m.z = lim + (m.z - lim) * 0.12
		v[i] = m + o
	a[0] = v; a[Mesh.ARRAY_TANGENT] = null; var q := ArrayMesh.new(); q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return q
static func wheel(c: Cabin, id: String, ws: Node3D) -> void:
	var key := id + "/wheel"
	if not made.has(key):
		var d: Dictionary = about(id).wheel; var o: RefCounted = (load("res://vehicles/dash.gd") as GDScript).new(); var b: Bag = o.solid; o.pics.art = true; var r: float = d.r * 0.01; var th: float = d.get("th", 1.6) * 0.01
		var rk: Array = d.get("rim", [1, [28, 28, 30]]); var flat := Basis(Vector3.RIGHT, PI / 2); var rm := ring_flat(r, th, d.get("flat", 0.0)); b.put(rm, int(rk[0]), Cabin.tone(rk[1]), Transform3D(flat, Vector3.ZERO))
		if d.has("rim2"):   # wood, carbon or smooth leather over a part of the ring: [kind, colour, from, to] in turns, both sides
			var a := rm.surface_get_arrays(0); var V: PackedVector3Array = a[0]; var N: PackedVector3Array = a[1]
			for q: Array in d.rim2:
				var base := b.v.size(); var keep := {}
				for t in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
					var in_ := true
					for e in 3: var p := V[a[Mesh.ARRAY_INDEX][t + e]]; var g := atan2(-p.z, absf(p.x)); in_ = in_ and g >= q[2] and g <= q[3]
					if not in_: continue
					for e in 3:
						var j: int = a[Mesh.ARRAY_INDEX][t + e]
						if not keep.has(j): keep[j] = b.add(flat * (V[j] + N[j] * 0.0008), flat * N[j], Cabin.tone(q[1]), Vector2(int(q[0]), 0))
						b.i.append(keep[j])
		for q: Dictionary in d.parts:
			var dome: float = q.get("dome", 0.0); var R := 9.0; var lift: float = q.get("l", 0.0); var mid: Array = q.get("mid", [0, -0.5])
			var place := func(x: float, y: float, l: float) -> Vector3: return Vector3(x * 0.01, y * 0.01, (l + dome * maxf(0.0, 1.0 - Vector2(x - mid[0], y - mid[1]).length_squared() / (R * R))) * 0.01)
			var look := func(x: float, y: float) -> Vector3: return Vector3((x - mid[0]) * dome * 2.0 / (R * R), (y - mid[1]) * dome * 2.0 / (R * R), 1.0).normalized()
			o.plate(b, poly(q.p), lift, int(q.k), Cabin.tone(q.rgb), 0, q.get("deep", 1.2), place, look)
		for q: Array in d.get("arts", []): o.picture(Vector3(q[1] * 0.01, q[2] * 0.01, q[4] * 0.01), Basis(Vector3.BACK, q[5]), q[0], q[3] * 0.01, q[6], q[7] == 1)
		made[key] = [b.mesh(), o.pics.mesh()]
	for k in 2:
		if made[key][k]: c.own(ws, made[key][k], 99 if k == 0 else -1, Color.WHITE, Transform3D())
