extends "res://visual/isle.gd"
# Arkan Plaza, modelled by eye from public photos. The two older bars with the walking street stand where the map has them; the map gives the newer
# part only as one plot, so how its buildings stand in there is composed: the low block with the gate, the slabs with their slanted end walls, the stone cinema, the louvred house.
var beige := Build.pbr("concrete_wall_009", 2.8, Color(0.88, 0.79, 0.60)); var brown := Build.pbr("concrete_wall_009", 2.8, Color(0.70, 0.61, 0.49)); var bronze := Build.flat(Color("4a3a2c"), 0.36, 0.5)
var dark := Build.flat(Color(0.075, 0.078, 0.088), 0.5, 0.2); var gate_grey: ShaderMaterial; var tiles: ShaderMaterial; var slab: ShaderMaterial
var people := []; var warm := Color(1.0, 0.88, 0.66)
func into(m: Material) -> SurfaceTool:
	if not surfaces.has(m): surfaces[m] = w.start()
	return surfaces[m]
func crowd_(n: int, x: float, z: float) -> void:
	for i in n: var d := t.basis.x * (1 if i % 2 == 0 else -1); people.append([t * Vector3(x + (i - n * 0.5) * 2.7, 0.19, z + sin(i * 8.3) * 1.2), Vector2(d.x, d.z), 3.1 + i % 3])
func raise_all(world: Node3D) -> void:
	w = world; t = w.face(3800, 136)
	gate_grey = Build.shader("res://shaders/panels.gdshader", {"a": Color(0.082, 0.120, 0.150), "b": Color(0.030, 0.045, 0.060), "tile": Vector2(0.34, 0.34), "share": 0.42, "noise": w.noise})
	tiles = Build.shader("res://shaders/panels.gdshader", {"a": Color(0.42, 0.35, 0.27), "b": Color(0.28, 0.22, 0.165), "tile": Vector2(1.5, 0.75), "share": 0.42, "noise": w.noise})
	slab = Build.shader("res://shaders/panels.gdshader", {"a": Color(0.095, 0.097, 0.105), "b": Color(0.075, 0.077, 0.085), "tile": Vector2(1.6, 0.42), "noise": w.noise})
	_bars(); _low(); _slab(58, 78, -140, -14, 6); _slab(106, 126, -142, -34, 7); _slab(-46, -27, -140, -62, 6); _cinema(); _louvres(); _wall(); _plaza()
func _shell(x0: float, x1: float, z0: float, z1: float, y: float, n: int, fh: float, bay: float, m: Material, o := {}) -> void:
	var d := {"stone": m, "pier": 1.0, "band": 1.15, "depth": 0.75, "glass": Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.55, 3.6), "blinds": 0.42, "body": Color(0.11, 0.13, 0.15), "frame_w": 0.09})}
	d.merge(o, true); w._shell(w.rect(t, x0, x1, z0, z1), y, n, fh, bay, d)
# the older part: two bars that step up towards their middle, plain stair towers between, a walking street
func _bars() -> void:
	for b: Array in [[-60.6, -40.6, -60.6, -32.4], [-2.5, 17.2, -9.5, 17.2]]:
		for q: Array in [[-182.0, -157.8, 4, true], [-207.0, -184.5, 5, false], [-239.0, -211.0, 6, false], [-265.0, -243.0, 5, false], [-291.8, -268.0, 4, true]]:
			var x0: float = b[2] if q[3] else b[0]; var x1: float = b[3] if q[3] else b[1]; _shell(x0, x1, q[0], q[1], 0, q[2], 4.0, 4.5, beige, {"pier": 0.95, "band": 1.0})
			var top: float = q[2] * 4.0; box(beige, (x0 + x1) / 2, top + 1.15, q[1] - 0.3, x1 - x0, 0.35, 0.6); for i in 6: box(beige, x0 + 0.6 + i * (x1 - x0 - 1.2) / 5, top + 0.75, q[1] - 0.3, 0.8, 0.9, 0.6)
			for i in int((x1 - x0) / 4): box(strip, x0 + 2 + i * 4, top + 1.5, q[1] - 0.1, 0.22, 0.3, 0.22)
		for z: float in [-183.2, -209.0, -241.0, -266.5]: box(beige, (b[0] + b[1]) / 2, 13.6, z, b[1] - b[0] + 1.6, 27.2, 4.6); for f in 6: for s in [-1.0, 1.0]: box(w.glassy, (b[0] + b[1]) / 2 + s * ((b[1] - b[0]) / 2 + 0.82), 3 + f * 4.0, z, 0.06, 1.7, 1.0)
	box(paving, -21, 0.06, -222, 24, 0.16, 146)
	for i in 8: var z := -166.0 - i * 16; _planter(-28, z); _planter(-14, z - 6); if i % 2 == 0: terrace(-21, z - 3)
	for x: float in [-29.0, -13.4]: box(tiles, x, 2.2, -154.5, 7.0, 4.4, 1.1)
	w.text("arkan", 1.9, t, Vector3(-29, 2.6, -153.9), warm, 700, 1.0); w.text("اركان", 1.9, t, Vector3(-13.4, 2.6, -153.9), warm, 700, 1.0)
	for i in 4: box(w.stone, -21, 0.12 + i * 0.12, -146.5 - i * 1.1, 26, 0.24, 6.0)
func _planter(x: float, z: float) -> void:
	box(dark, x, 0.55, z, 1.7, 0.95, 1.7); box(strip, x, 0.12, z, 1.5, 0.08, 1.5); planting.append(t * Transform3D(Basis(Vector3.UP, x + z).scaled(Vector3.ONE * 1.5), Vector3(x, 0.95, z)))
# three floors with ribbon windows, and the gate in its perforated grey screen
func _low() -> void:
	_shell(-54, 30, -40, 1, 0, 3, 4.35, 8.4, beige, {"pier": 0.9, "band": 1.7, "depth": 0.6, "glass": Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.25, 4.35), "blinds": 0.3, "body": Color(0.10, 0.14, 0.17), "frame_w": 0.08})})
	box(beige, -12, 14.3, -19.5, 60, 1.6, 26); var x := -14.0
	box(gate_grey, x - 7.4, 5.9, 1.4, 5.0, 11.8, 1.2); box(gate_grey, x + 7.4, 5.9, 1.4, 5.0, 11.8, 1.2); box(gate_grey, x, 10.1, 1.4, 9.8, 3.4, 1.2)
	for s in [-1.0, 1.0]: box(beige, x + s * 5.2, 4.3, 2.0, 1.1, 8.6, 2.6); box(beige, x + s * 10.3, 6.2, 1.5, 0.9, 12.4, 1.9)
	box(beige, x, 8.6, 2.0, 11.5, 1.1, 2.6); box(beige, x, 12.3, 1.5, 21.5, 0.8, 1.9); box(dark, x, 4.1, 1.2, 9.4, 8.2, 0.3); box(strip, x, 7.95, 3.0, 9.0, 0.06, 0.1)
	w.text("arkan", 1.35, t, Vector3(x - 0.6, 11.35, 2.06), Color(0.9, 0.91, 0.93), 600, 0.7); w.text("اركان", 1.35, t, Vector3(x + 0.6, 10.35, 2.06), Color(0.9, 0.91, 0.93), 600, 0.7)
	for k: Array in [[-46.0, "كافيه"], [-36.5, "BAKERY"], [4.0, "مكتبة"], [14.0, "OPTICS"], [23.0, "بنك"]]: box(pane, k[0], 1.9, 0.62, 7.4, 3.3, 0.2); box(dark, k[0], 3.95, 0.72, 7.6, 0.8, 0.3); w.text(k[1], 0.55, t, Vector3(k[0], 3.95, 0.9), warm, 260, 0.8)
# an office slab on two floors of shops: square windows, an open frame along the roof, and slanted walls at the end towards the road
func _slab(x0: float, x1: float, z0: float, z1: float, n: int) -> void:
	_shell(x0 - 3.5, x1 + 3.5, z0, z1 - 4.5, 0, 2, 4.2, 6.0, brown, {"pier": 1.2, "band": 1.0}); _shell(x0, x1, z0, z1 - 1.2, 8.4, n, 3.75, 4.1, brown, {"open": true, "pier": 1.05, "band": 1.25})
	var top := 8.4 + n * 3.75; var m := (x0 + x1) / 2
	for s: float in [-1.0, 1.0]:   # the end walls rise towards the gap between them
		var a := m + s * (x1 - x0 + 1.0) / 2; var b := m + s * 4.4; var f := z1 + 0.6; var k := z1 - 5.6; var h0 := top + 3.2; var h1 := top + 7.4; var st := into(brown)
		var l := minf(a, b); var r := maxf(a, b); var hl := h0 if s < 0 else h1; var hr := h1 if s < 0 else h0
		for q: Array in [[Vector3(l, 0, f), Vector3(l, hl, f), Vector3(r, hr, f), Vector3(r, 0, f)], [Vector3(r, 0, k), Vector3(r, hr, k), Vector3(l, hl, k), Vector3(l, 0, k)], [Vector3(l, 0, k), Vector3(l, hl, k), Vector3(l, hl, f), Vector3(l, 0, f)], [Vector3(r, 0, f), Vector3(r, hr, f), Vector3(r, hr, k), Vector3(r, 0, k)], [Vector3(l, hl, f), Vector3(l, hl, k), Vector3(r, hr, k), Vector3(r, hr, f)]]:
			Build.quad(st, t * q[0], t * q[1], t * q[2], t * q[3], Vector2(q[0].x + q[0].z, q[0].y), Vector2(q[1].x + q[1].z, q[1].y), Vector2(q[2].x + q[2].z, q[2].y), Vector2(q[3].x + q[3].z, q[3].y))
	box(dark, m, (top + 1.0) / 2, z1 - 1.0, 8.8, top + 1.0, 1.0)
	for f in n: box(w.glassy, m, 10.6 + f * 3.75, z1 - 0.42, 8.4, 1.9, 0.14)
	box(pane, m, 2.0, z1 - 0.40, 8.2, 3.6, 0.16)
	var q := z0 + 3.0
	while q < z1 - 6.0:   # small lamps at the foot and the head of the piers
		for s in [x0 - 0.12, x1 + 0.12]: box(strip, s, top + 0.5, q, 0.16, 0.5, 0.3); box(strip, s, 9.3, q, 0.16, 0.4, 0.3)
		q += 8.2
func _cinema() -> void:
	var st := into(tiles); var x0 := -18.0; var x1 := 26.0; var z0 := -104.0; var z1 := -62.0; var m := (x0 + x1) / 2
	for q: Array in [[Vector3(x0, 0, z1), Vector3(x0, 22, z1), Vector3(m, 25.5, z1), Vector3(m, 0, z1)], [Vector3(m, 0, z1), Vector3(m, 25.5, z1), Vector3(x1, 22, z1), Vector3(x1, 0, z1)], [Vector3(x1, 0, z1), Vector3(x1, 22, z1), Vector3(x1, 22, z0), Vector3(x1, 0, z0)], [Vector3(x0, 0, z0), Vector3(x0, 22, z0), Vector3(x0, 22, z1), Vector3(x0, 0, z1)], [Vector3(x0, 22, z1), Vector3(x0, 22, z0), Vector3(m, 25.5, z0), Vector3(m, 25.5, z1)], [Vector3(m, 25.5, z1), Vector3(m, 25.5, z0), Vector3(x1, 22, z0), Vector3(x1, 22, z1)]]:
		Build.quad(st, t * q[0], t * q[1], t * q[2], t * q[3], Vector2(q[0].x - q[0].z, q[0].y), Vector2(q[1].x - q[1].z, q[1].y), Vector2(q[2].x - q[2].z, q[2].y), Vector2(q[3].x - q[3].z, q[3].y))
	box(dark, x1 + 0.6, 15, z1 - 3, 0.7, 11, 2.4)
	for i in 4: w.text("CIMA"[i], 2.0, t, Vector3(x1 - 2, 19.0 - i * 2.4, z1 + 0.15), warm, 700, 1.0)
func _louvres() -> void:
	_shell(135, 154, -92, -24, 0, 5, 4.2, 6.0, dark, {"pier": 0.4, "band": 0.6}); var i := 0; var z := -91.0
	while z < -24.0:
		for x in [134.4, 154.6]: box(bronze if i % 3 else dark, x, 12.5, z, 0.9, 17.0 - fmod(i * 2.7, 3.0), 0.22)
		z += 1.15; i += 1
	for j in 16: box(bronze if j % 3 else dark, 135.4 + j * 1.2, 12.5, -23.4, 0.22, 17.0 - fmod(j * 2.7, 3.0), 0.9)
	box(strip, 144.5, 4.0, -23.0, 18.0, 0.08, 0.2); w.text("ARKAN", 1.0, t, Vector3(144.5, 4.9, -22.8), warm, 400, 0.9)
# the long low sign: dark stone, a top that climbs slowly, lit letters, a corner mark at each end
func _wall() -> void:
	var st := into(slab); var x0 := 80.0; var x1 := 132.0; var z := 2.0; var h0 := 3.0; var h1 := 4.6
	for q: Array in [[Vector3(x0, 0, z), Vector3(x0, h0, z), Vector3(x1, h1, z), Vector3(x1, 0, z)], [Vector3(x1, 0, z - 1), Vector3(x1, h1, z - 1), Vector3(x0, h0, z - 1), Vector3(x0, 0, z - 1)], [Vector3(x0, h0, z), Vector3(x0, h0, z - 1), Vector3(x1, h1, z - 1), Vector3(x1, h1, z)], [Vector3(x0, 0, z - 1), Vector3(x0, h0, z - 1), Vector3(x0, h0, z), Vector3(x0, 0, z)], [Vector3(x1, 0, z), Vector3(x1, h1, z), Vector3(x1, h1, z - 1), Vector3(x1, 0, z - 1)]]:
		Build.quad(st, t * q[0], t * q[1], t * q[2], t * q[3], Vector2(q[0].x, q[0].y), Vector2(q[1].x, q[1].y), Vector2(q[2].x, q[2].y), Vector2(q[3].x, q[3].y))
	w.text("arkan", 3.0, t, Vector3(99, 2.55, z + 0.14), warm, 1100, 1.0); w.text("اركان", 3.0, t, Vector3(110.5, 2.55, z + 0.14), warm, 1100, 1.0)
	box(strip, 92.6, 1.55, z + 0.1, 0.22, 0.95, 0.12); box(strip, 93.1, 1.18, z + 0.1, 1.2, 0.22, 0.12); box(strip, 117.2, 3.55, z + 0.1, 0.22, 0.95, 0.12); box(strip, 116.7, 3.92, z + 0.1, 1.2, 0.22, 0.12)
	box(w.stone, 106, 0.45, z + 2.0, 54, 0.9, 0.5); box(strip, 106, 0.86, z + 2.27, 53.6, 0.05, 0.06); box(turf, 106, 0.7, z + 1.1, 52, 0.7, 1.3)
	for i in 34: plant(80.8 + i * 1.53, z + 1.15, 0.5)
	for x in [90, 106, 122]: w.W.isle_lights.append(t * Vector3(x, 3.4, z + 3.5))
func _plaza() -> void:
	box(paving, 52, 0.05, -20, 212, 0.15, 60)
	for q: Array in [[36, 4], [44, 4], [36, -10], [44, -10], [36, -24], [44, -24], [88, -10], [98, -10], [88, -24], [98, -24]]: _planter(q[0], q[1])
	for q: Array in [[-48, 5.4], [-39, 5.4], [-30, 5.4], [3, 5.4], [11, 5.4], [19, 5.4], [40, -4], [40, -17], [93, -16], [93, -30], [58, 4.6], [68, 4.6]]: terrace(q[0], q[1])
	for x in [-54, -26, -2, 28, 50, 82, 134, 148]: palm(x, 6.2, 1.1)
	for x in [-40, -14, 12, 40, 68]: w.W.isle_lights.append(t * Vector3(x, 4.4, 4.0))
	crowd_(12, -10, 8.6); crowd_(8, 40, 1.5); crowd_(7, 66, 7.4)
