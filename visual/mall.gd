extends "res://visual/isle.gd"
# Mall of Arabia on its own outline (data/mall.json, from OpenStreetMap by tools/bake_mall.py), modelled by eye from public photos.
# The older half, west of the pointed corner, is terracotta with cream gate towers and blue letters on the roof; the newer half is slate over pale panels with glass halls.
# x along the race road, z towards it, origin at w.face(300, 122).
const EAST := 181.0             # here the newer half begins
const OLD := 11.2
const NEW := 13.0
static var D := {}
var site: Transform3D
var ring := PackedVector2Array(); var run := PackedFloat32Array()   # the outline, and how far along it each corner is
var cream := Build.pbr("concrete_wall_009", 3.0, Color(0.98, 0.88, 0.70)); var terra := Build.pbr("concrete_wall_008", 3.4, Color(0.88, 0.52, 0.33))
var tile := Build.pbr("concrete_wall_009", 1.3, Color(0.74, 0.55, 0.36)); var blue := Color(0.05, 0.17, 0.60)
var slate: ShaderMaterial; var pale: ShaderMaterial; var cube: ShaderMaterial; var metal: Material; var hall: ShaderMaterial; var tower: ShaderMaterial; var lawn: ShaderMaterial
var brown := Build.pbr("concrete_wall_008", 3.4, Color(0.50, 0.32, 0.22)); var lit := Build.flat(Color(0.46, 0.47, 0.47), 0.5)
var frame := Build.flat(Color(0.045, 0.05, 0.055), 0.4, 0.5); var ikea := Build.flat(Color(0.012, 0.050, 0.30), 0.42, 0.1); var dark := Build.flat(Color(0.07, 0.07, 0.075), 0.5, 0.2)

static func data() -> Dictionary:
	if D.is_empty(): D = JSON.parse_string(FileAccess.get_file_as_string("res://data/mall.json"))
	return D
# filler houses, plants and the town leave the plot
static func room(world: Node3D) -> void:
	var f: Transform3D = world.face(300, 122); var back := f.affine_inverse(); var zones: Array[PackedVector2Array] = []; var boxes: Array[Rect2] = []
	for z: Array in data().zone:
		var p := PackedVector2Array(); var r := Rect2(z[0][0], z[0][1], 0, 0)
		for q: Array in z: p.append(Vector2(q[0], q[1])); r = r.expand(p[-1])
		zones.append(p); boxes.append(r)
	var inside := func(x: float, z: float) -> bool:
		var q := back * Vector3(x, 0, z); var c := Vector2(q.x, q.z)
		for i in zones.size():
			if boxes[i].has_point(c) and Geometry2D.is_point_in_polygon(c, zones[i]): return true
		return false
	for k in ["trees", "palms", "bush", "ball", "far", "mupi"]: world.W[k] = world.W[k].filter(func(q): return not inside.call(q[0], q[1]))
	for b: Dictionary in world.W.infill:
		for q: Array in b.p:
			if inside.call(q[0], q[1]): b.gone = true; break
	world.W.slots = world.W.slots.filter(func(q): return not inside.call(q[0], q[1])); world.W.slots.append_array(data().slots)
	# these three are shops of the mall and stand in its front, see `shops`
	world.P = world.P.duplicate(); world.P.places = world.P.places.filter(func(q): return not q.sign in ["CIB", "ألف Alef", "Seoudi سعودي"] or q.s > 1000)

func raise_all(world: Node3D) -> void:
	w = world; site = w.face(300, 122); t = site; data()
	slate = Build.shader("res://shaders/panels.gdshader", {"a": Color(0.17, 0.165, 0.165), "b": Color(0.25, 0.24, 0.235), "tile": Vector2(1.3, 0.62), "share": 0.42, "noise": w.noise})
	pale = Build.shader("res://shaders/panels.gdshader", {"a": Color(0.52, 0.51, 0.49), "b": Color(0.11, 0.11, 0.115), "tile": Vector2(3.6, 30.0), "share": 0.2, "noise": w.noise})
	cube = Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.5, 1.5), "body": Color(0.13, 0.26, 0.33), "blinds": 0.0, "frame_w": 0.10, "frame": Color(0.03, 0.035, 0.04)})
	tower = Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.55, 1.9), "body": Color(0.16, 0.17, 0.16), "blinds": 0.10, "frame_w": 0.09, "frame": Color(0.10, 0.08, 0.06)}); lawn = Build.shader("res://shaders/lawn.gdshader", {"noise": w.noise, "soil": Build.tex("dense_sand_diff"), "alb": Build.tex("grass_ground_diff"), "nor": Build.tex("grass_ground_nor")})
	hall = Build.shader("res://shaders/room.gdshader", {"kind": 0, "brand": Color(0.10, 0.20, 0.45)}); metal = Build.flat(Color(0.32, 0.56, 0.66), 0.42, 0.35)
	var s := 0.0
	for q: Array in D.outer:
		if not ring.is_empty(): s += ring[-1].distance_to(Vector2(q[0], q[1]))
		ring.append(Vector2(q[0], q[1])); run.append(s)
	run.append(s + ring[-1].distance_to(ring[0])); ring.append(ring[0])
	_walls(); _yards(); _roof(); _ground(); _ikea()
	_rotunda(near(-163.0, -3.0)); lit.emission_enabled = true; lit.emission = Color(0.85, 0.92, 1.0); lit.emission_energy_multiplier = 0.16
	for g: Array in [[-7.0, -44.0, "2"], [88.0, -26.0, "3"], [160.0, -14.0, "4"], [197.0, -14.0, "5"], [-211.0, -149.0, "23"]]: _tower(near(g[0], g[1]), g[2])
	for g: Array in [[377.0, -30.0, 1.0], [552.0, -56.0, 1.0], [593.0, -238.0, 1.0]]: _cube(near(g[0], g[1]))
	_letters(); _shops()

# ---------- places on the outline ----------
func p3(q: Vector2, y := 0.0) -> Vector3: return site * Vector3(q.x, y, q.y)
func along(s: float) -> Vector2:
	s = fposmod(s, run[-1]); var i := clampi(run.bsearch(s) - 1, 0, run.size() - 2); return ring[i].lerp(ring[i + 1], (s - run[i]) / maxf(0.001, run[i + 1] - run[i]))
func near(x: float, z: float) -> float:
	var c := Vector2(x, z); var best := 1e9; var s := 0.0
	for i in ring.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(c, ring[i], ring[i + 1]); var d := q.distance_to(c)
		if d < best: best = d; s = run[i] + ring[i].distance_to(q)
	return s
# stands on the wall at s: x to the right for somebody who looks at it, z out of the wall. `half`: how much wall it goes by
func stand(s: float, half := 7.0) -> Transform3D:
	var a := along(s - half); var b := along(s + half); var x := (p3(a) - p3(b)).normalized(); var o := (p3(a) + p3(b)) * 0.5
	var n := x.cross(Vector3.UP); var d := (p3(along(s)) - o).dot(n); return Transform3D(Basis(x, Vector3.UP, n), o + n * maxf(0.0, d))
func into(m: Material) -> SurfaceTool:
	if not surfaces.has(m): surfaces[m] = w.start()
	return surfaces[m]
func strip_(m: Material, a: Vector2, b: Vector2, u: float, v: float, y0: float, y1: float) -> void:
	Build.quad(into(m), p3(b, y0), p3(b, y1), p3(a, y1), p3(a, y0), Vector2(v, y0), Vector2(v, y1), Vector2(u, y1), Vector2(u, y0))
func tri(m: Material, v: Array, y: float, up := 1.0) -> void:
	var st := into(m); var acc := {}; var P := PackedVector3Array(); var F := PackedVector3Array()
	for q: Array in v: P.append(site * Vector3(q[0], y + (q[1] * up if q.size() > 2 else 0.0), q[-1]))
	for i in range(0, P.size(), 3):
		var n := (P[i + 2] - P[i]).cross(P[i + 1] - P[i])
		if n.y < 0: n = -n; var k := P[i + 1]; P[i + 1] = P[i + 2]; P[i + 2] = k
		F.append(n)
		for j in 3: var k := Vector3i(P[i + j] * 50.0); acc[k] = acc.get(k, Vector3.ZERO) + n
	for i in P.size(): st.set_normal(acc[Vector3i(P[i] * 50.0)].normalized()); st.set_uv(Vector2(P[i].x, P[i].z)); st.add_vertex(P[i])

# ---------- the building ----------
func _style(m: Vector2) -> int: return 3 if m.x < -166 and m.y > -112 else 2 if m.x > 255 and m.x < 430 and m.y < -266 else 1 if m.x > EAST else 0
func _walls() -> void:
	for i in ring.size() - 1:
		var a := ring[i]; var b := ring[i + 1]; var l := a.distance_to(b); var m := (a + b) * 0.5; var u := -run[i]; var v := -run[i + 1]; var k := _style(m)
		if l < 0.05 or k == 2: continue
		var e := (b - a) / l * 0.12; var f := Transform3D(Basis((p3(a) - p3(b)).normalized(), Vector3.UP, (p3(a) - p3(b)).normalized().cross(Vector3.UP)), p3(b)); var was := t; t = f
		if k == 3:   # the furniture house by gate 1: brown, a glass band in the middle, lit panels
			strip_(brown, a - e, b + e, u, v, -0.3, NEW); box(frame, l / 2, NEW + 0.05, 0.0, l + 0.3, 0.25, 0.4)
			if l > 25:
				box(w.glassy, l / 2, 7.4, 0.08, l - 3.0, 2.8, 0.2); box(tile, l / 2, 5.75, 0.2, l - 2.4, 0.45, 0.5); box(tile, l / 2, 9.05, 0.2, l - 2.4, 0.45, 0.5); strip_(hall, a.lerp(b, 0.04) - e.orthogonal(), b.lerp(a, 0.04) - e.orthogonal(), u, v, 0.1, 4.2); box(dark, l / 2, 4.5, 0.2, l - 3.0, 0.7, 0.5)
				var n := int(l / 13.0)
				for j in n:
					var c := (j + 0.5) * l / n; box(lit, c, 7.0, 0.42, 6.6, 6.2, 0.3); box(frame, c, 7.0, 0.36, 7.0, 6.6, 0.3); box(frame, c, 11.4, 0.2, 6.8, 1.5, 0.3)
					w.text(["FURNITURE", "معرض أثاث", "HOME", "مفروشات"][j % 4], 0.85, t, Vector3(c, 11.4, 0.38), Color(1.0, 0.86, 0.66), 420, 1.0); w.text(["خصم ٣٠٪", "NEW IN", "مجموعة الشتاء", "SOFAS"][j % 4], 1.05, t, Vector3(c, 7.0, 0.60), Color(0.12, 0.12, 0.14), 420)
		elif k == 0:
			strip_(terra, a, b, u, v, -0.3, OLD); box(cream, l / 2, 0.45, 0.1, l + 0.3, 0.9, 0.3); box(cream, l / 2, OLD - 0.55, 0.14, l + 0.4, 1.0, 0.5); box(cream, l / 2, OLD + 0.05, 0.22, l + 0.5, 0.28, 0.75)
			var c := ceilf(run[i] / 14.0) * 14.0
			while c < run[i + 1]: box(cream, l - (c - run[i]), OLD / 2, 0.16, 1.2, OLD, 0.5); c += 14.0
		else:
			var front := m.y > -95 and m.x < 512 and m.x > 212
			strip_(hall if front else pale, a - e, b + e, u, v, 0.0 if front else -0.3, 4.4 if front else 5.5); strip_(slate, a - e, b + e, u, v, 5.5, NEW); box(frame, l / 2, NEW + 0.05, 0.0, l + 0.3, 0.22, 0.35)
			if front:
				box(dark, l / 2, 4.95, 0.12, l + 0.3, 1.1, 0.4); box(dark, l / 2, 0.12, 0.05, l + 0.2, 0.35, 0.2)
				var c := ceilf(run[i] / 7.5) * 7.5
				while c < run[i + 1]: box(slate, l - (c - run[i]), 2.4, 0.1, 0.7, 4.8, 0.4); c += 7.5
		t = was
func _yards() -> void:
	for y: Array in D.inner:
		var n := y.size(); var u := 0.0
		for i in n:   # the other way round: these walls look into the garden
			var a := Vector2(y[(i + 1) % n][0], y[(i + 1) % n][1]); var b := Vector2(y[i][0], y[i][1]); var l := a.distance_to(b)
			strip_(hall, a, b, u + l, u, 0.0, 4.6); strip_(cream, a, b, u + l, u, 4.6, OLD); u += l
	tri(lawn, D.lawn, 0.07)
	for i in 34:   # palms and trees of the two gardens
		var q: Array = [[-60 + (i % 9) * 26, -205 + (i / 9) * 24], [285 + (i % 9) * 27, -190 + (i / 9) * 26]][i % 2]; var c := Vector2(q[0] + sin(i * 5.1) * 8, q[1] + cos(i * 3.7) * 8)
		for y: Array in D.inner:
			if Geometry2D.is_point_in_polygon(c, PackedVector2Array(y.map(func(v): return Vector2(v[0], v[1])))): palms.append(site * Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * (0.95 + 0.03 * (i % 5))), Vector3(c.x, 0.1, c.y)))
	for c: Vector2 in [Vector2(20, -165), Vector2(90, -190), Vector2(410, -150)]:   # garden pavilions with red roofs
		t = site * Transform3D(Basis(Vector3.UP, c.x), Vector3(c.x, 0, c.y)); box(cream, 0, 3.4, 0, 13, 6.8, 13); _hip(0, 7.0, 0, 15, 15, 4.4, terra); box(cream, 0, 12.6, 0, 3.4, 3.4, 3.4); _hip(0, 14.3, 0, 4.4, 4.4, 2.4, terra)
	t = site
func _hip(x: float, y: float, z: float, sx: float, sz: float, h: float, m: Material) -> void:
	var st := into(m); var c := [Vector3(x - sx / 2, y, z + sz / 2), Vector3(x + sx / 2, y, z + sz / 2), Vector3(x + sx / 2, y, z - sz / 2), Vector3(x - sx / 2, y, z - sz / 2)]; var top := Vector3(x, y + h, z)
	for i in 4:
		var a: Vector3 = c[i]; var b: Vector3 = c[(i + 1) % 4]; var l := a.distance_to(b); var k := (top - (a + b) * 0.5).length(); var p := a.lerp(top, 0.999); var r := b.lerp(top, 0.999)
		Build.quad(st, t * a, t * p, t * r, t * b, Vector2(0, 0), Vector2(l / 2, k), Vector2(l / 2, k), Vector2(l, 0))
	box(m, x, y - 0.1, z, sx, 0.24, sz)
func _roof() -> void:
	tri(w.cast, D.flat, OLD - 0.5); var st: SurfaceTool = w.start(); var i := 0
	for r: Array in D.curb:
		var p := []
		for q: Array in r: var g := p3(Vector2(q[0], q[1])); p.append([g.x, g.z])
		p = w.ccw(p)
		if i: p.reverse()
		w.wall(st, p, OLD - 0.5 + 2.85, Color.WHITE, OLD - 0.6); i += 1
	w.done(st, w.glassy); tri(metal, D.sky, OLD - 0.5, 1.3)
func _ground() -> void:
	tri(paving, D.walk, 0.14); tri(lawn, D.verge, 0.05)
	var lot := Build.shader("res://shaders/road.gdshader", {"alb": Build.tex("asphalt_pit_lane_diff"), "nor": Build.tex("asphalt_pit_lane_nor"), "arm": Build.tex("asphalt_pit_lane_arm"), "macro": Build.tex("aerial_asphalt_01_diff"), "noise": w.noise, "half_width": 90000.0, "lanes": 90000, "painted": 0.0})
	tri(lot, D.lot, 0.035); t = site
	for q: Array in D.palms: palms.append(site * Transform3D(Basis(Vector3.UP, q[0]).scaled(Vector3.ONE * q[2]), Vector3(q[0], 0.14, q[1]))); box(clay, q[0], 0.3, q[1], 1.9, 0.42, 1.9); for i in 3: plant(q[0] + 0.6 * cos(i * 2.1), q[1] + 0.6 * sin(i * 2.1), 0.5)
func _ikea() -> void:
	var x0 := 262.0; var x1 := 424.4; var z0 := 0.0; var z1 := -262.0
	for q in ring: if q.x > x0 - 1 and q.x < x1 + 1: z0 = minf(z0, q.y)
	t = site; box(ikea, (x0 + x1) / 2, 7.4, (z0 + z1) / 2, x1 - x0, 15.4, z1 - z0); var yellow := Color(1.0, 0.74, 0.02)
	for k: Array in [[PI, Vector3(300, 11.0, z0 - 0.1)], [PI / 2, Vector3(x1 + 0.1, 11.0, (z0 + z1) / 2)], [-PI / 2, Vector3(x0 - 0.1, 12.6, (z0 + z1) / 2)]]: w.text("IKEA  ايكيا", 6.2, site * Transform3D(Basis(Vector3.UP, k[0]), k[1]), Vector3.ZERO, yellow, 1200, 0.8)
# a gate of the older half: a cream tower with a deep arch and a low tiled roof
func _tower(s: float, n: String) -> void:
	t = stand(s, 6.0); var W := 7.4; var H := 11.6; var F := 3.4; var a := 3.5; var y0 := 5.0
	for x in [-1.0, 1.0]: box(cream, x * (W + a) / 2, H / 2, F / 2 - 3, W - a, H, F + 6); box(tile, x * (W + a) / 2, 0.55, F / 2 - 3, W - a + 0.25, 1.1, F + 6.25)
	box(cream, 0, (H + y0 + a) / 2 + 0.1, F / 2 - 3, 2 * a, H - y0 - a - 0.2, F + 6); var st := into(cream); var k := 22
	for i in k:
		var x0 := -a + 2 * a * i / k; var x1 := -a + 2 * a * (i + 1) / k; var h0 := y0 + sqrt(maxf(0, a * a - x0 * x0)); var h1 := y0 + sqrt(maxf(0, a * a - x1 * x1)); var top := y0 + a + 0.2; var b := -1.2
		Build.quad(st, t * Vector3(x0, h0, F), t * Vector3(x0, top, F), t * Vector3(x1, top, F), t * Vector3(x1, h1, F), Vector2(x0, h0), Vector2(x0, top), Vector2(x1, top), Vector2(x1, h1))
		Build.quad(st, t * Vector3(x0, h0, b), t * Vector3(x0, h0, F), t * Vector3(x1, h1, F), t * Vector3(x1, h1, b), Vector2(x0, 0), Vector2(x0, F), Vector2(x1, F), Vector2(x1, 0))
		var g := PI * (i + 0.5) / k; box(tile, cos(g) * (a + 0.2), y0 + sin(g) * (a + 0.2), F + 0.06, 0.55, 0.4, 0.16, g + PI / 2)   # the ring of stones
	box(w.glassy, 0, 4.3, -1.0, 2 * a, 8.6, 0.2); box(pane, 0, 1.75, -0.86, 2 * a - 0.3, 3.4, 0.1); box(frame, 0, 3.5, -0.8, 2 * a, 0.25, 0.3); box(strip, 0, 3.34, -0.68, 2 * a - 0.6, 0.06, 0.1)
	box(cream, 0, y0 + a + 1.0, F / 2 - 3, 2 * W + 0.5, 0.35, F + 6.5); box(cream, 0, H + 0.2, F / 2 - 3, 2 * W + 0.9, 0.55, F + 6.9); box(cream, 0, H + 0.6, F / 2 - 3, 2 * W + 1.6, 0.3, F + 7.6); box(cream, 0, H + 2.3, F / 2 - 2, 9.4, 3.6, 7.4); box(cream, 0, H + 4.1, F / 2 - 2, 10.3, 0.4, 8.3); for x in [-1, 1]: box(tile, x * 2.6, H + 2.4, F / 2 + 1.72, 1.1, 1.7, 0.08)
	_hip(0, H + 4.4, F / 2 - 2, 9.8, 7.8, 6.4, tile)
	w.text(n, 1.9, t, Vector3(0, y0 + a + 2.05, F + 0.12), blue, 700, 0.6); w.text("بوابة  Gate", 0.62, t, Vector3(0, y0 + a + 0.42, F + 0.12), blue, 260)
	w.W.isle_lights.append(t * Vector3(0, 5.5, F + 1.5)); crowd_(4)
func crowd_(n: int, z := 6.6) -> void:
	for i in n: var d := t.basis.x * (1 if i % 2 == 0 else -1); people.append([t * Vector3((i - n * 0.5) * 2.4, 0.19, z + sin(i * 8.3) * 1.1), Vector2(d.x, d.z), 3.25 + i % 3])
var people := []
# an entrance of the newer half: a hall of glass in a thin black grid, and the name on the slate beside it
func _cube(s: float) -> void:
	t = stand(s, 13.0); var W := 25.5; var H := 18.0; var F := 7.5; var B := -9.0; var m := (F + B) / 2
	box(cube, 0, H / 2, m, W, H, F - B); box(frame, 0, H + 0.12, m, W + 0.4, 0.5, F - B + 0.4)
	for x in [-1.0, 1.0]: for z in [F, B]: box(frame, x * W / 2, H / 2, z, 0.36, H, 0.36)
	for x in range(-2, 3): box(frame, x * 4.5, H / 2, F + 0.06, 0.16, H, 0.16)
	for y in [4.5, 9.0, 13.5]: box(frame, 0, y, F + 0.05, W, 0.14, 0.14)
	box(pane, 0, 1.85, F + 0.05, 13.4, 3.6, 0.12); box(frame, 0, 3.85, F + 1.1, 15, 0.3, 2.4); box(strip, 0, 3.68, F + 2.2, 14.6, 0.05, 0.06)
	for j in 7: box(frame, -6.7 + j * 2.23, 1.85, F + 0.14, 0.1, 3.6, 0.1)
	for j in 9: box(dark, -8 + j * 2.0, 0.6, F + 7.0, 0.16, 0.95, 0.16)
	var x := W / 2 + 8.4; box(slate, x, 8.6, 0.6, 12.6, 8.8, 1.6); w.text("Mall of\nArabia", 3.0, t, Vector3(x, 9.4, 1.46), Color(0.93, 0.94, 0.95), 1000, 0.7)
	for dx in [-7, 0, 7]: w.W.isle_lights.append(t * Vector3(dx, 3.5, F + 1.6))
	crowd_(7, 10.0)
# the blue names on the roof: over the furniture house by gate 1, and between gates 2 and 3
func _letters() -> void:
	var s0 := near(-7, -44); var s1 := near(88, -26); var f := stand((s0 + s1) / 2, absf(s1 - s0) / 2 - 9); f.origin = p3(along((s0 + s1) / 2)) - f.basis.z * 1.0
	_name(f, OLD, 72.0, 6.6, [["MALL of ARABIA", -23.5], ["مول العرب", 26.5]], 6.0)
	for q: Array in [[-196.0, 5.0], [-236.0, 0.0]]: f = stand(near(q[0], q[1]), 12.0); f.origin -= f.basis.z * 0.9; _name(f, NEW, 44.0, 6.4, [["مول العرب", 5.0]], -16.5)
func _name(f: Transform3D, y: float, wide: float, size: float, words: Array, eye: float) -> void:
	t = f; var n := int(wide / 4)
	for i in n + 1: box(frame, (i - n * 0.5) * 4.0, y + 1.5, -0.5, 0.14, 3.4, 0.14); box(frame, (i - n * 0.5) * 4.0, y + 0.7, -1.3, 0.1, 0.1, 1.8)
	for h in [1.3, 3.0]: box(frame, 0, y + h, -0.5, wide, 0.12, 0.12)
	for q: Array in words: w.text(q[0], size, f, Vector3(q[1], y + 4.6, 0), blue, 2500, 1.0); w.text(q[0], size, f, Vector3(q[1] + 0.08, y + 4.55, -0.25), blue * 0.4, 1200)
	var st := into(lens); var k := 20   # the almond between the words
	for i in k:
		var a := -1.0 + 2.0 * i / k; var b := -1.0 + 2.0 * (i + 1) / k; var u := (1 - a * a) * 1.75; var v := (1 - b * b) * 1.75; var o := Vector3(eye, y + 4.4, 0.05)
		Build.quad(st, f * (o + Vector3(a * 3.7, -u, 0)), f * (o + Vector3(a * 3.7, u, 0)), f * (o + Vector3(b * 3.7, v, 0)), f * (o + Vector3(b * 3.7, -v, 0)), Vector2(), Vector2(), Vector2(), Vector2())
	for x in [-0.32, 0.0, 0.32]: w.W.isle_lights.append(f * Vector3(x * wide, y - 3.0, 4.0))
var lens := Build.flat(Color(0.03, 0.16, 0.50), 1.0)
# the round glass hall at gate 1 under a flat disc of a roof
func _rotunda(s: float) -> void:
	t = stand(s, 8.0); var R := 12.0; var H := 17.5; var c := Vector3(0, 0, -1.5); var n := 40; var st := into(tower); lens.emission_enabled = true; lens.metallic_specular = 0.0; lens.emission = Color(0.10, 0.45, 0.95); lens.emission_energy_multiplier = 0.18
	for i in n:
		var a := deg_to_rad(-115 + 230.0 * i / n); var b := deg_to_rad(-115 + 230.0 * (i + 1) / n); var p := c + Vector3(sin(a) * R, 0, cos(a) * R); var q := c + Vector3(sin(b) * R, 0, cos(b) * R); var up := Vector3.UP
		Build.quad(st, t * (p + up * 5.4), t * (p + up * H), t * (q + up * H), t * (q + up * 5.4), Vector2(R * a, 5.4), Vector2(R * a, H), Vector2(R * b, H), Vector2(R * b, 5.4))
		Build.quad(into(brown if absf(a + b) > 0.62 else pane), t * p, t * (p + up * 5.4), t * (q + up * 5.4), t * q, Vector2(R * a, 0), Vector2(R * a, 5.4), Vector2(R * b, 5.4), Vector2(R * b, 0))
		if i % 4 == 0: box(frame, p.x, H / 2 + 2.7, p.z, 0.26, H - 5.4, 0.26)
	for q: Array in [[R + 2.6, H, 1.0, tile], [R + 1.9, H + 1.0, 0.5, brown], [R + 0.3, 5.1, 0.7, tile], [R + 0.25, 11.0, 0.3, frame]]:
		var m := MeshInstance3D.new(); m.mesh = w.cyl(q[0], q[0], q[2], 48); m.material_override = q[3]; m.transform = t * Transform3D(Basis.IDENTITY, c + Vector3.UP * (q[1] + q[2] / 2)); w.add_child(m)
	var cone := MeshInstance3D.new(); cone.mesh = w.cyl(R + 1.8, 2.0, 1.6, 48); cone.material_override = brown; cone.transform = t * Transform3D(Basis.IDENTITY, c + Vector3.UP * (H + 2.3)); w.add_child(cone)
	box(frame, 0, 3.9, R - 0.4, 9.5, 0.35, 2.6); w.text("بوابة 1   Gate 1", 0.95, t, Vector3(0, 4.7, R + 0.95), Color(0.95, 0.95, 0.93), 420, 0.8)
	for x in [-6, 0, 6]: w.W.isle_lights.append(t * Vector3(x, 4.4, R + 1.5)); w.W.isle_lights.append(t * Vector3(x, 12.0, 6.0))
	crowd_(8, 14.5)
func _shops() -> void:
	for k: Array in [["CIB", 186.0, -11.0, Color("0b3f7a")], ["ألف Alef", 240.0, -19.0, Color("c4161c")], ["Seoudi سعودي", 502.0, 2.0, Color("0c7a3c")]]:
		t = stand(near(k[1], k[2]), 5.0); box(Build.flat(k[3], 0.45), 0, 6.9 if k[1] > 200 else 6.2, 0.55, 13.0 if k[1] > 200 else 8.0, 2.5, 0.5); w.text(k[0], 1.7, t, Vector3(0, 6.95 if k[1] > 200 else 6.25, 0.84), Color(0.95, 0.95, 0.93), 700, 0.7)
