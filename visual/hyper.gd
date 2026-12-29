extends "res://visual/isle.gd"
# Hyper One on its own outline from the map, clad as it is today (grey tiles that get denser towards the top), modelled by eye from public photos.
# Two rounded corners with a dark glass drum between two red sails; HYPER 1 on the wall along the road, the Arabic name on the one round the corner.
var red := Build.flat(Color(0.52, 0.016, 0.030), 0.36, 0.1); var cloth := Build.flat(Color(0.26, 0.022, 0.035), 0.8)
var blue := Color(0.045, 0.085, 0.40); var one := Color(0.62, 0.085, 0.045); var frame := Build.flat(Color(0.05, 0.055, 0.06), 0.4, 0.4); var steel := Build.flat(Color(0.42, 0.43, 0.44), 0.45, 0.6)
var people := []
const H := 14.0
func raise_all(world: Node3D) -> void:
	w = world; var site: Transform3D = w.face(5796, 184); t = site
	var skin := Build.shader("res://shaders/panels.gdshader", {"a": Color(0.76, 0.74, 0.69), "b": Color(0.36, 0.37, 0.41), "tile": Vector2(1.15, 0.62), "share": 0.14, "rise": 1.0, "top": 14.0, "vary": 0.05, "noise": w.noise})
	var drum_glass := Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(0.95, 1.55), "body": Color(0.010, 0.022, 0.030), "blinds": 0.0, "frame_w": 0.05, "frame": Color(0.02, 0.025, 0.03)})
	var hall := Build.shader("res://shaders/room.gdshader", {"kind": 0, "brand": Color(0.45, 0.05, 0.06)})
	var p := []   # the outline of the map, with its two rounded corners
	for q: Array in [[-54, -92.5], [-53.4, -0.3], [33.5, -0.3]]: p.append(q)
	for i in 9: var a := deg_to_rad(100.0 - i * 24.0); p.append([41.5 + cos(a) * 10.5, -10.0 + sin(a) * 10.5])
	for i in 9: var a := deg_to_rad(12.0 - i * 24.0); p.append([39.0 + cos(a) * 10.5, -86.0 + sin(a) * 10.5])
	var g := []
	for q: Array in p: var v := t * Vector3(q[0], 0, q[1]); g.append([v.x, v.z])
	g = w.ccw(g); var u := 0.0
	for i in p.size():   # tiles; at the rounded corners only above the shops
		var a := Vector3(p[i][0], 0, p[i][1]); var b := Vector3(p[(i + 1) % p.size()][0], 0, p[(i + 1) % p.size()][1]); var l := a.distance_to(b); var y0 := 5.0 if l < 6.0 else -0.3
		var q := [b, b + Vector3.UP * H, a + Vector3.UP * H, a]; q[0].y = y0; q[3].y = y0
		if (b - a).cross(Vector3.UP).dot((a + b) * 0.5 - Vector3(0, 0, -47)) > 0: Build.quad(into(skin), t * q[0], t * q[1], t * q[2], t * q[3], Vector2(u + l, y0), Vector2(u + l, H), Vector2(u, H), Vector2(u, y0))
		else: Build.quad(into(skin), t * q[3], t * q[2], t * q[1], t * q[0], Vector2(u, y0), Vector2(u, H), Vector2(u + l, H), Vector2(u + l, y0))
		u += l
	var rf: SurfaceTool = w.start(); w.cap(rf, g, H - 0.6); w.done(rf, w.cast, 0, false)
	for q: Array in [[-20, -30, 9, 3, 6], [10, -45, 14, 2.4, 8], [-25, -70, 7, 2.8, 7], [25, -62, 6, 2.2, 6]]: box(steel, q[0], H + q[3] / 2 - 0.6, q[1], q[2], q[3], q[4])
	_side(Transform3D.IDENTITY, -50.0, 28.0, hall)                                              # along the road
	_side(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(50.6, 0, -48)), -25.0, 25.0, hall)     # round the corner
	for k: Array in [[41.5, -10.0, PI / 4, "بوابة 1"], [39.0, -86.0, PI * 0.75, "بوابة 2"]]:
		t = site * Transform3D(Basis(Vector3.UP, k[2]), Vector3(k[0], 0, k[1])); var st := into(drum_glass); var R := 11.0; var n := 26
		for i in n:   # the curved glass
			var a := deg_to_rad(-72.0 + 144.0 * i / n); var b := deg_to_rad(-72.0 + 144.0 * (i + 1) / n); var ua := R * a; var ub := R * b
			Build.quad(st, t * Vector3(sin(a) * R, 5.2, cos(a) * R), t * Vector3(sin(a) * R, H + 0.4, cos(a) * R), t * Vector3(sin(b) * R, H + 0.4, cos(b) * R), t * Vector3(sin(b) * R, 5.2, cos(b) * R), Vector2(ua, 5.2), Vector2(ua, H + 0.4), Vector2(ub, H + 0.4), Vector2(ub, 5.2))
			Build.quad(into(hall), t * Vector3(sin(a) * (R - 1.6), 0, cos(a) * (R - 1.6)), t * Vector3(sin(a) * (R - 1.6), 4.4, cos(a) * (R - 1.6)), t * Vector3(sin(b) * (R - 1.6), 4.4, cos(b) * (R - 1.6)), t * Vector3(sin(b) * (R - 1.6), 0, cos(b) * (R - 1.6)), Vector2(ua, 0), Vector2(ua, 4.4), Vector2(ub, 4.4), Vector2(ub, 0))
		for q: Array in [[R + 0.5, 4.3, 5.3], [R + 0.25, H + 0.35, H + 0.9]]:   # canopy ring and the edge of the roof
			var c := CylinderMesh.new(); c.bottom_radius = q[0]; c.top_radius = q[0]; c.height = q[2] - q[1]; c.radial_segments = 48; c.rings = 1
			var m := MeshInstance3D.new(); m.mesh = c; m.material_override = frame; m.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, (q[1] + q[2]) / 2, 0)); w.add_child(m)
		_sail(-10.3, 22.5, 5.6, -1.0, 3.4); _sail(10.3, 22.5, 5.6, 1.0, 3.4)
		w.text(k[3], 1.15, t, Vector3(0, 4.8, R + 0.62), Color.WHITE, 420, 0.8); w.text("هايبر وان", 2.5, t, Vector3(0, 9.6, R + 0.25), Color(0.90, 0.92, 0.95), 700, 0.7)
		doors_(R - 1.3); w.W.isle_lights.append(t * Vector3(0, 3.6, R + 2.5)); crowd_(5, R + 5.0)
		for j in range(-4, 5): box(frame, j * 1.9, 0.5, R + 4.2, 0.14, 0.97, 0.14)
	t = site; _sail(-52.6, 18.5, 4.2, -1.0, 0.6)
	# HYPER 1: slanted letters on rails, the 1 grows out of a broken ring that stands above the roof
	_sign(site, "HYPER", -31.5, -14.9, true); _sign(site * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(50.6, 0, -48)), "هايبر", 4.0, -12.5, false)
	t = site; box(paving, -8, 0.06, 6.2, 88, 0.2, 12.0)
	for i in 14:   # hedge, palms and lanterns in front
		var x := -49.0 + i * 5.8; box(turf, x, 0.42, 11.2, 4.4, 0.7, 0.9); for j in 3: plant(x - 1.5 + j * 1.5, 11.2, 0.62)
		if i % 2 == 0: palm(x + 2.9, 10.6, 0.72)
		elif i % 4 == 1:
			box(frame, x + 2.9, 2.3, 10.4, 0.12, 4.6, 0.12); box(frame, x + 2.9, 4.5, 10.4, 1.7, 0.08, 0.08); for s in [-0.8, 0.8]: box(strip, x + 2.9 + s, 4.2, 10.4, 0.3, 0.45, 0.3)
	for i in 5: terrace(-44 + i * 8.5, 7.4)
	crowd_(9, 5.2, -14.0)
	for x in [-36, -10, 16]: w.W.isle_lights.append(t * Vector3(x, 5.0, 5.0))
func into(m: Material) -> SurfaceTool:
	if not surfaces.has(m): surfaces[m] = w.start()
	return surfaces[m]
func doors_(z: float) -> void:
	box(pane, 0, 1.75, z, 7.6, 3.4, 0.16)
	for j in 6: box(frame, -3.8 + j * 1.52, 1.75, z + 0.12, 0.08, 3.4, 0.08)
func crowd_(n: int, z: float, x0 := 0.0) -> void:
	for i in n: var d := t.basis.x * (1 if i % 2 == 0 else -1); people.append([t * Vector3(x0 + (i - n * 0.5) * 3.1, 0.19, z + sin(i * 8.3) * 1.0), Vector2(d.x, d.z), 3.1 + i % 3])
# shops below with a sign each and a red awning, wide dark windows above them
func _side(f: Transform3D, x0: float, x1: float, hall: Material) -> void:
	var was := t; t = t * f; var x := x0; var i := 0; var names := ["جاد", "", "تاجر السعادة", "", "صيدلية", "", "مخبوزات", "بن", "", "نظارات", "موبايل", ""]; var cols := ["b8431c", "e2e0da", "1b3d86", "23262b", "0d6b43", "e7b21d"]
	while x < x1 - 5.0:
		var W := 4.9 + fmod(i * 1.9, 2.6); var c := x + W / 2
		Build.quad(into(hall), t * Vector3(x + 0.35, 0, 0.08), t * Vector3(x + 0.35, 3.0, 0.08), t * Vector3(x + W - 0.35, 3.0, 0.08), t * Vector3(x + W - 0.35, 0, 0.08), Vector2(x, 0), Vector2(x, 3), Vector2(x + W, 3), Vector2(x + W, 0)); box(frame, c, 1.5, 0.02, W - 0.4, 3.1, 0.06)
		box(Build.flat(Color(cols[i % 6]), 0.5) if i < 6 else frame, c, 3.55, 0.16, W - 0.7, 0.85, 0.22)
		if names[i % 12] != "": w.text(names[i % 12], 0.6, t, Vector3(c, 3.55, 0.30), Color(0.95, 0.94, 0.9) if i % 6 != 1 else Color(0.1, 0.1, 0.12), 230, 0.6)
		var st := into(cloth); Build.quad(st, t * Vector3(x + 0.1, 4.1, 1.6), t * Vector3(x + 0.1, 5.3, 0.1), t * Vector3(x + W - 0.1, 5.3, 0.1), t * Vector3(x + W - 0.1, 4.1, 1.6), Vector2(), Vector2(), Vector2(), Vector2()); box(cloth, c, 4.02, 1.55, W - 0.2, 0.3, 0.06)
		for s in [0.1, W - 0.1]: box(cloth, x + s, 4.55, 0.65, 0.05, 0.7, 1.1)
		x += W + 0.25; i += 1
	x = x0 + 0.6; i = 0
	while x < x1 - 4.0:   # the window band
		var W: float = [7.6, 4.6, 6.4, 5.4][i % 4]; var c := x + W / 2
		if i % 5 == 2: box(frame, c, 7.2, 0.1, W, 3.0, 0.24); w.text("icon" if i % 2 else "ايكون", 1.5, t, Vector3(c, 7.2, 0.26), Color(0.85, 0.86, 0.87), 380)
		else:
			box(w.glassy, c, 7.2, 0.06, W, 3.0, 0.16)
			for j in int(W / 1.2) + 1: box(frame, x + j * W / int(W / 1.2), 7.2, 0.16, 0.06, 3.0, 0.06)
			for y in [5.7, 8.7]: box(steel, c, y, 0.12, W + 0.1, 0.1, 0.2)
		x += W + 0.9; i += 1
	t = was
# a red sail: one upright edge, one that curves up to the point. `z`: where it stands, its middle
func _sail(x: float, h: float, wide: float, dir: float, z: float) -> void:
	var st := into(red); var n := 20
	for i in n:
		var y0 := h * i / n; var y1 := h * (i + 1) / n; var e0 := wide * sqrt(maxf(0.0, 1.0 - pow(y0 / h, 2.4))) + 0.25; var e1 := wide * sqrt(maxf(0.0, 1.0 - pow(y1 / h, 2.4))) + 0.25; var f := z + 0.75; var b := z - 0.75
		for q: Array in [[Vector3(x, y0, f), Vector3(x, y1, f), Vector3(x + dir * e1, y1, f), Vector3(x + dir * e0, y0, f)], [Vector3(x + dir * e0, y0, b), Vector3(x + dir * e1, y1, b), Vector3(x, y1, b), Vector3(x, y0, b)], [Vector3(x + dir * e0, y0, f), Vector3(x + dir * e1, y1, f), Vector3(x + dir * e1, y1, b), Vector3(x + dir * e0, y0, b)], [Vector3(x, y0, b), Vector3(x, y1, b), Vector3(x, y1, f), Vector3(x, y0, f)]]:
			if dir < 0: q.reverse()
			Build.quad(st, t * q[0], t * q[1], t * q[2], t * q[3], Vector2(), Vector2(), Vector2(), Vector2())
	for y in range(3, int(h), 3): var e := wide * sqrt(maxf(0.0, 1.0 - pow(y / h, 2.4))) + 0.25; box(cloth, x + dir * e / 2, y, z, e - 0.05, 0.05, 1.52)   # joints of the panels
func _sign(f: Transform3D, s: String, x: float, ring_x: float, latin: bool) -> void:
	t = f; var lean := Transform3D(Basis(Vector3.RIGHT, Vector3(0.20, 1, 0), Vector3.BACK), Vector3.ZERO); var c := Vector3(ring_x, 15.6, 1.1)
	var word := func(q: String, size: float, p: Vector3, col: Color, slant: Transform3D) -> void:
		for k in 7: w.text(q, size, f, Vector3.ZERO, col * (1.0 if k == 6 else 0.6), 2500, 1.0 if k == 6 else 0.0).transform = f * Transform3D(Basis.IDENTITY, p + Vector3(0, 0, k * 0.1)) * slant   # solid letters: a stack of layers
	word.call(s, 8.4 if latin else 8.8, Vector3(x, 12.1, 1.0), blue, lean if latin else Transform3D.IDENTITY); word.call("1", 12.5, c + Vector3(-0.4, -0.6, 0), one, lean)
	var st: SurfaceTool = w.start(); var N := 52
	for i in N:
		var a0 := deg_to_rad(-112 + 292.0 * i / N); var a1 := deg_to_rad(-112 + 292.0 * (i + 1) / N)
		var o := func(a: float, r: float, z: float) -> Vector3: return f * (c + Vector3(cos(a) * r * 0.86, sin(a) * r * 1.16, z))
		for q: Array in [[6.9, 0.4, 5.5, 0.4], [5.5, -0.35, 6.9, -0.35], [6.9, -0.35, 6.9, 0.4], [5.5, 0.4, 5.5, -0.35]]: Build.quad(st, o.call(a0, q[0], q[1]), o.call(a0, q[2], q[3]), o.call(a1, q[2], q[3]), o.call(a1, q[0], q[1]), Vector2(), Vector2(), Vector2(), Vector2())
	var om := Build.flat(one, 0.4); om.cull_mode = BaseMaterial3D.CULL_DISABLED; w.done(st, om, 0, false)
	for y in [10.4, 13.2]: box(steel, x, y, 0.55, 27 if latin else 22, 0.14, 0.14)
	for d in [-3.0, 3.0]: box(steel, c.x + d, 17.0, -1.8, 0.16, 8.2, 0.16, 0.0)
