class_name Places
# Showrooms, restaurants, banks and the rest, at their real spots along the road. Data: data/places.json (dev/bake_places.py).
# The map only has where and what they are called, so the buildings follow eight templates plus a few shapes of their own.
# Plot frame: x along the road, z towards it, origin in the middle of the front wall.
var w: Node3D
var t: Transform3D
var bag := {}   # material -> SurfaceTool of the place being built
var p: Dictionary
static var D := {}
var mats := {}
var rng := RandomNumberGenerator.new()
static func data() -> Dictionary:
	if D.is_empty(): D = JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))
	return D
# [along the road, left +1 / right -1, name] in driving order, for the name that shows while passing
static func names() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json"))
static func room(world: Node3D) -> void:   # before anything is built: filler houses and plants leave the plots, show cars move in
	var W: Dictionary = world.W
	for k: String in world.P.cut:
		if k == "infill" and W.has("sat"): continue   # the plots were kept free when the houses were placed
		var skip := {}; var keep := []
		for i in world.P.cut[k] + W.get("cut", {}).get(k, []): skip[int(i)] = true
		for i in W[k].size():
			if not skip.has(i): keep.append(W[k][i])
		W[k] = keep
	for q: Dictionary in world.P.places:
		if q.kind != "show": continue
		var f := frame(world, q); var n := int(q.w / 4.6)
		for i in n:
			var o: Vector3 = f * Vector3((i - (n - 1) * 0.5) * 4.4, 0, 6.2); var d: Vector3 = f.basis * Vector3(0.45, 0, 1).normalized(); W.slots.append([o.x, o.z, atan2(d.x, d.z), float((i * 5 + int(q.s)) % 6), 0.0])
static func frame(world: Node3D, q: Dictionary) -> Transform3D: return world.face(q.s, q.off, 0.0, 0.0 if q.off > 0 else PI)
static func build(world: Node3D) -> void:
	var o := Places.new(); o.w = world
	for q: Dictionary in world.P.places: o.p = q; o.t = frame(world, q); o.rng.seed = int(q.s) * 7 + 3; o.call("_" + q.kind); o._flush()
	o._signs()
func paint(c: Variant, rough := 0.45, metal := 0.0) -> Material:
	var k := [c, rough, metal]
	if not mats.has(k): mats[k] = Build.flat(Color(c) if c is String else c, rough, metal)
	return mats[k]
func own(k: String, f: Callable) -> Material:
	if not mats.has(k): mats[k] = f.call()
	return mats[k]
func b(m: Material, x: float, y: float, z: float, sx: float, sy: float, sz: float, turn := 0.0) -> void:   # y is the bottom
	if not bag.has(m): bag[m] = w.start()
	w.bx(bag[m], t * Transform3D(Basis(Vector3.UP, turn), Vector3(x, 0, z)), Vector3(0, y + sy * 0.5, 0), Vector3(sx, sy, sz))
func bar(m: Material, a: Vector3, c: Vector3, r: float) -> void:
	if not bag.has(m): bag[m] = w.start()
	var d := (c - a).normalized(); w.bx(bag[m], t * Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT), (a + c) * 0.5), Vector3.ZERO, Vector3(r, r, a.distance_to(c)))
func rod(m: Material, x: float, y: float, z: float, r: float, h: float, r2 := -1.0, n := 14) -> void:
	var i := MeshInstance3D.new(); i.mesh = w.cyl(r, r if r2 < 0 else r2, h, n); i.material_override = m; i.transform = t * Transform3D(Basis.IDENTITY, Vector3(x, y + h * 0.5, z)); w.add_child(i)
func _flush() -> void:
	for m in bag: w.done(bag[m], m)
	bag.clear()
func glass() -> Material: return own("glass", func(): return Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(2.2, 3.0), "body": Color(0.10, 0.14, 0.17), "blinds": 0.0, "frame_w": 0.06}))
func shop_(kind := 0) -> Material: return own("window%d%s" % [kind, p.col], func(): return Build.shader("res://shaders/room.gdshader", {"kind": kind, "brand": Color(p.col)}))   # a lit room behind the pane
func office() -> Material: return own("office", func(): return Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.6, 1.9), "body": Color(0.07, 0.13, 0.19), "blinds": 0.12}))
func plaster() -> Material: return own("plaster", func(): return Build.pbr("concrete_wall_009", 2.6, Color(0.95, 0.90, 0.80)))
func floor_() -> Material: return own("floor", func(): return Build.pbr("concrete_pavement", 1.6, Color(0.90, 0.86, 0.80)))
func base(front := 7.0) -> void: b(floor_(), 0, -0.05, (front - p.d) * 0.5, p.w + 3, 0.17, p.d + front + 1)
# board letters: the first line big, the second one under it
func word(s: String, x: float, y: float, z: float, wide: float, high: float, c: Variant = null, glow := 0.0) -> void:
	var l := s.split("\n"); var size := minf(high * (0.80 if l.size() == 1 else 0.42), wide / maxf(1.0, _long(l) * 0.50))
	w.text(s, size, t, Vector3(x, y, z), Color(p.ink) if c == null else Color(c), 1100, glow)
func _long(l: PackedStringArray) -> float:
	var n := 0.0
	for q in l: n = maxf(n, q.length())
	return n
func totem(x: float, h := 7.5, z := 9.0) -> void:   # the tall sign by the kerb, readable from both directions
	var m := paint(p.col); var s: String = (p.sign as String).split("\n")[0]
	b(paint("#3a3c40"), x, 0, z, 0.5, h - 2.4, 0.4); b(m, x, h - 2.6, z, 0.5, 2.4, 4.6); b(paint(p.alt), x, h - 2.85, z, 0.55, 0.25, 4.7)
	for k in [PI / 2, -PI / 2]:
		var o := t; t = t * Transform3D(Basis(Vector3.UP, k), Vector3(x + 0.27 * signf(k), 0, z)); word(s, 0, h - 1.4, 0.0, 4.2, 1.7); t = o
func umbrellas(n: int, x0: float, z: float) -> void:
	for i in n:
		var x := x0 + i * 3.3; rod(paint("#d9d4c8"), x, 0.1, z, 0.04, 2.4); rod(paint(p.col, 0.8), x, 2.25, z, 1.45, 0.5, 0.05, 8); rod(paint("#6b4a30"), x, 0.75, z, 0.45, 0.06)
		if not w.W.has("visitors"): w.W.visitors = []
		var full := rng.randf() < 0.8
		for a: float in [0.4, 2.5, 4.6]:
			var o := Vector2(cos(a), sin(a)); var cx := x + o.x * 0.95; var cz := z + o.y * 0.95; var turn := PI / 2 - a
			b(paint("#2b2b2d"), cx, 0.52, cz, 0.42, 0.06, 0.42, turn); b(paint("#2b2b2d"), cx + o.x * 0.21, 0.55, cz + o.y * 0.21, 0.42, 0.42, 0.05, turn)
			for q: Vector2 in [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, 0.18)]: var g := q.rotated(-turn); rod(paint("#2b2b2d"), cx + g.x, 0.1, cz + g.y, 0.018, 0.44, -1.0, 6)
			if full and rng.randf() < 0.75: var d: Vector3 = t.basis * Vector3(-o.x, 0, -o.y); w.W.visitors.append([t * Vector3(cx, 0.59, cz), Vector2(d.x, d.z), 0.0, 9])
			if full and rng.randf() < 0.7: rod(paint("#e9e4da", 0.3), x + o.x * 0.26, 0.81, z + o.y * 0.26, 0.035, 0.09, -1.0, 8)

func _show() -> void:   # car showroom: glass box, a dark or brand coloured band around the top
	var W: float = p.w; var d: float = p.d; var h: float = p.h; base(9)
	b(glass(), 0, 0.1, -d * 0.5, W - 1.2, h - 2.2, d - 1.2); b(paint("#e4e4e0"), 0, 0.1, -d + 0.4, W, h - 1, 0.8)
	b(paint(p.col, 0.3, 0.2), 0, h - 2.3, -d * 0.5 + 0.5, W, 2.3, d + 1.0); b(paint(p.alt, 0.3), 0, h - 2.5, 1.02, W + 0.1, 0.22, 0.12); b(paint("#8d9094"), 0, h, -d * 0.5, W - 5, 0.9, d - 6)
	for x in [-1.0, 1.0]: b(paint(p.col, 0.3, 0.2), x * (W * 0.5 - 0.6), 0, 0.4, 1.2, h - 2.3, 1.2)
	for i in int(W / 5.6): b(paint("#c9ccce", 0.3, 0.4), -W * 0.5 + 4.2 + i * 5.6, 0.1, -0.45, 0.18, h - 2.3, 0.3)
	word(p.sign, 0, h - 1.15, 1.06, W * 0.7, 2.0, null, 0.4); totem(W * 0.5 - 1.5, 8.5)
	for x in [-0.3, -0.42, -0.54]: rod(paint("#d5d7d9", 0.3, 0.4), W * x, 0, 11, 0.05, 7.0); b(paint(p.col, 0.8), W * x + 0.62, 5.3, 11, 1.2, 1.6, 0.03)
func _food() -> void:   # restaurant or cafe: low, glazed, awning and tables outside
	var W: float = p.w; var d: float = p.d; var h: float = p.h; base(8)
	b(plaster(), 0, 0, -d * 0.5, W, h, d); b(shop_(1), 0, 0.12, 0.02, W - 2.4, 3.3, 0.14)
	b(paint(p.col), 0, h - 1.75, 0.35, W + 0.3, 1.9, 0.9); b(paint(p.alt), 0, h - 1.95, 0.4, W + 0.3, 0.2, 1.0); b(paint(p.alt), W * 0.5 - 0.9, 0, 0.2, 1.9, h + 1.4, 1.3)
	for k in 7:   # striped awning
		var u := (W - 3.4) / 7.0; var x := -W * 0.5 + 1.0 + u * (k + 0.5); bar(paint(p.col if k % 2 else "#ece8de", 0.8), Vector3(x, 3.35, 0.3), Vector3(x, 2.75, 2.3), 0.08); b(paint(p.col if k % 2 else "#ece8de", 0.8), x, 2.72, 1.55, u, 0.16, 2.1)
	for x in [-1.0, 1.0]: b(shop_(1), x * (W * 0.5 + 0.02), 0.2, -d * 0.35, 0.1, 3.1, d * 0.5)
	b(paint("#9a9c9e", 0.4, 0.3), -W * 0.25, h, -d * 0.6, 2.4, 1.3, 1.8); b(paint("#9a9c9e", 0.4, 0.3), W * 0.1, h, -d * 0.7, 1.6, 1.0, 1.6)
	word(p.sign, -0.8, h - 0.8, 0.83, W * 0.78, 1.75, null, 0.4); umbrellas(int(W / 4.2), -W * 0.5 + 2.4, 4.8)
	if W > 17: totem(W * 0.5 - 0.5, 7.0)
func _mac() -> void:   # drive-in burger place with the two yellow arches on a pole
	_food(); var y := paint(p.alt, 0.35); var r := paint(p.col)
	for z in [-6.0, -10.0]: b(y, 0, p.h, z * 0.4, p.w + 0.5, 0.3, 0.3)
	var x: float = -p.w * 0.5 + 1.5; b(paint("#55575a"), x, 0, 9.0, 0.5, 8.6, 0.5); b(r, x, 8.2, 9.0, 0.6, 1.5, 6.0)
	for side in [-1.0, 1.0]:
		var prev := Vector3(x, 9.8, 9.0 + side * 0.1)
		for i in range(1, 13):
			var a := PI * i / 12.0; var q := Vector3(x, 9.8 + sin(a) * 4.6, 9.0 + side * (0.1 + 1.45 * (1.0 - cos(a)))); bar(y, prev, q, 0.55); prev = q
	for k in [PI / 2, -PI / 2]:
		var o := t; t = t * Transform3D(Basis(Vector3.UP, k), Vector3(x + 0.32 * signf(k), 0, 9.0)); word(p.sign, 0, 8.95, 0, 5.4, 1.3); t = o
func _bank() -> void:   # two floors of stone with deep windows, a coloured corner and cash machines
	var W: float = p.w; var d: float = p.d; var h: float = p.h; base(7)
	b(own("bankglass", func(): return Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.6, 3.4), "body": Color(0.05, 0.10, 0.15), "blinds": 0.2})), 0, 0.1, -d * 0.5, W - 1.4, h - 1.5, d - 1.4)
	b(plaster(), 0, h - 1.9, -d * 0.5, W, 2.2, d); b(plaster(), 0, h * 0.40, -d * 0.5, W, 0.7, d); b(plaster(), 0, 0, -d * 0.5, W, 0.7, d)
	for i in int(W / 3.6) + 1: b(plaster(), -W * 0.5 + 0.5 + i * (W - 1.0) / int(W / 3.6), 0, -0.35, 0.95, h, 0.8)
	for x in [-1.0, 1.0]:
		for z in 4: b(plaster(), x * (W * 0.5 - 0.4), 0, -0.5 - z * (d - 1.0) / 3.0, 0.8, h, 0.95)
	b(paint(p.col), W * 0.5 - 2.4, 0, 0.35, 5.2, h + 1.5, 1.2); b(paint(p.alt), W * 0.5 - 5.2, 0, 0.35, 0.35, h + 1.5, 1.25); b(paint(p.col), -2.6, h - 1.75, 0.18, W - 6.4, 1.8, 0.4)
	word(p.sign, -2.6, h - 0.85, 0.40, W * 0.6, 1.6, null, 0.4); word((p.sign as String).split("\n")[0], W * 0.5 - 2.4, h - 0.6, 0.98, 4.6, 1.8, null, 0.4)
	for i in 3: b(paint(p.col), W * 0.5 - 3.8 + i * 1.4, 0.1, 1.1, 1.1, 2.1, 0.7); b(paint("#cfe4ef", 0.2), W * 0.5 - 3.8 + i * 1.4, 1.2, 1.46, 0.6, 0.45, 0.04)
	totem(-W * 0.5 + 1.0, 6.6)
func _fuel() -> void:
	var W: float = p.w; base(8); var c := paint(p.col); var r := paint(p.alt)
	b(c, 0, 5.2, -7, W * 0.72, 0.9, 14); b(r, 0, 5.45, 0.04, W * 0.72 + 0.1, 0.28, 0.12)
	for x in [-1.0, 0.0, 1.0]:
		b(paint("#e8e8e6"), x * W * 0.26, 0, -7, 0.6, 5.2, 0.6)
		for z in [-4.0, -10.0]: b(r, x * W * 0.26, 0.1, z, 1.1, 1.9, 0.7); b(paint("#20242a"), x * W * 0.26, 1.3, z, 1.14, 0.5, 0.5); b(floor_(), x * W * 0.26, 0.1, z, 2.6, 0.18, 1.5)
	b(glass(), 0, 0.1, -p.d + 4, W * 0.56, 3.4, 7); b(c, 0, 3.4, -p.d + 4.2, W * 0.58, 1.2, 8); b(r, 0, 3.3, -p.d + 8.25, W * 0.58, 0.2, 0.1)
	word(p.sign, -W * 0.24, 5.68, 0.14, W * 0.2, 1.1); totem(W * 0.5 - 1.0, 9.0) if p.off > 0 else totem(W * 0.5 + 2.5, 9.0, -2.5)   # right of the road the forecourt is kept free for cars, see game/pit.gd
	if "Mobil" in p.sign: word("On the Run", 0, 4.0, -p.d + 8.3, 12, 1.1, "#d01020")
func _shop() -> void:   # supermarket or big store: panelled box, glazed entrance, one long board
	var W: float = p.w; var d: float = p.d; var h: float = p.h; base(9); var m := own("panel" + p.alt, func(): return Build.shader("res://shaders/panels.gdshader", {"a": Color(p.alt) * 0.9, "b": Color(p.alt) * 0.72, "tile": Vector2(1.5, 1.1), "share": 0.3, "noise": w.noise}))
	b(m, 0, 0, -d * 0.5, W, h, d); b(paint("#77797c"), 0, h, -d * 0.5, W + 0.3, 0.35, d + 0.3)
	b(shop_(), 0, 0.1, 0.05, W * 0.86, 3.5, 0.25); b(paint(p.col), 0, 3.6, 0.6, W * 0.9, 0.35, 2.4)
	b(paint(p.col), 0, 4.6, 0.2, W * 0.66, 3.2, 0.5); b(paint("#dfe1e2"), 0, 0, 1.0, 9.0, 4.3, 2.2); b(shop_(), 0, 0.1, 2.06, 7.6, 3.6, 0.15)
	for x in [-1.0, 1.0]: b(paint(p.col), x * W * 0.44, 0, 0.3, 2.6, h + 1.6, 1.0)
	for i in 4: b(paint("#9a9c9e", 0.4, 0.3), -W * 0.3 + i * W * 0.2, h, -d * 0.5, 2.6, 1.6, 2.2)
	word(p.sign, 0, 6.2, 0.48, W * 0.6, 3.0, null, 0.4); totem(-W * 0.5 + 1.5, 8.5)
func _care() -> void:   # hospital: white slab with window bands, a blue-white cross and a covered emergency entrance
	var W: float = p.w; var d: float = p.d; var h: float = p.h; base(9); var wh := own("ward", func(): return Build.pbr("concrete_wall_009", 2.8, Color(1.25, 1.24, 1.20))); var n := int(h / 3.8)
	b(office(), 0, 0.1, -d * 0.5, W - 0.8, h - 0.4, d - 0.8)
	for f in n + 1: b(wh, 0, f * h / n - (0.0 if f == 0 else 1.1), -d * 0.5, W, 1.7, d)
	for i in 9: b(wh, -W * 0.5 + 0.7 + i * (W - 1.4) / 8, 0, -0.3, 1.4, h, 0.8)
	b(paint(p.col), W * 0.5 - 4.5, 0, 0.5, 7.0, h + 3.4, 2.0); b(paint("#f4f4f2"), W * 0.5 - 4.5, h - 3.6, 1.55, 1.3, 4.6, 0.15); b(paint("#f4f4f2"), W * 0.5 - 4.5, h - 1.95, 1.55, 4.6, 1.3, 0.16)
	b(paint("#c8141c"), -W * 0.2, 4.0, 4.0, 16, 0.9, 7.6)
	for x in [-1.0, 1.0]: b(paint("#e4e4e0"), -W * 0.2 + x * 7.2, 0, 7.0, 0.5, 4.0, 0.5)
	word("طوارئ EMERGENCY", -W * 0.2, 4.45, 7.85, 14, 0.8, "#ffffff"); b(paint("#dfe1e2"), -4, h + 0.4, -d * 0.4, 12, 2.6, 8)
	b(paint(p.col), -4.2, h - 0.2, 0.2, 27, 3.6, 0.5); word(p.sign, -4.2, h + 1.6, 0.5, 25, 3.3, null, 0.4)
func _firm() -> void:   # head office: glass tower between two stone cores
	var W: float = p.w; var d: float = p.d; var h: float = p.h; base(9)
	b(office(), 0, 0.1, -d * 0.5, W - 5, h, d - 1.5)
	for x in [-1.0, 1.0]: b(plaster(), x * (W * 0.5 - 1.8), 0, -d * 0.5, 3.6, h + 1.6, d)
	for f in range(1, int(h / 3.7) + 1): b(paint("#cfd2d4", 0.3, 0.3), 0, f * 3.7, -d * 0.5, W - 4.6, 0.28, d - 1.2)
	b(paint("#dfe1e2"), 0, h, -d * 0.5, W - 4, 0.8, d); b(paint(p.col), 0, 3.6, 2.4, 12, 0.7, 5.4); b(paint(p.col), 0, h + 0.8, 0.0, W * 0.7, 3.4, 0.6); b(paint(p.alt), 0, h + 0.5, 0.05, W * 0.7, 0.35, 0.7)
	for x in [-5.0, 5.0]: rod(paint("#dfe1e2"), x, 0, 4.6, 0.25, 3.6)
	word(p.sign, 0, h + 2.5, 0.34, W * 0.64, 3.0, null, 0.4)
func _gate() -> void:   # compound or school gate: two towers, a beam with the name, guard box and barriers
	var W: float = p.w; var h: float = p.h; var s := own("gate" + p.alt, func(): return Build.pbr("concrete_wall_009", 2.4, Color(p.alt))); base(6); var c := paint(p.col)
	for x in [-1.0, 1.0]:
		b(s, x * W * 0.36, 0, -2.0, 3.2, h + 1.8, 3.2); b(c, x * W * 0.36, h + 1.8, -2.0, 3.8, 0.5, 3.8); b(c, x * W * 0.36, 1.0, -0.36, 1.2, h - 1.6, 0.1)
		b(s, x * W * 0.47, 0, -2.0, W * 0.16, 2.6, 0.5); bar(paint("#e8e8e6"), Vector3(x * 1.4, 1.05, 0.5), Vector3(x * 7.0, 1.15, 0.5), 0.12); b(paint("#d8b018"), x * 7.3, 0, 0.5, 0.5, 1.2, 0.5)
	b(s, 0, h - 1.4, -2.0, W * 0.72, 2.6, 2.0); b(c, 0, h - 1.2, -0.95, W * 0.62, 2.2, 0.2); b(paint("#e9e6dc"), 0, 0, -2.0, 2.2, 2.7, 2.4); b(glass(), 0, 1.0, -0.76, 1.8, 1.1, 0.06)
	word(p.sign, 0, h - 0.1, -0.83, W * 0.58, 2.1, null, 0.4)
func _mallgate() -> void:
	_gate()
	var road:=paint("#504f4b",.9)
	var line:=paint("#f4ebce")
	var hedge:=paint("#456338")
	var steel:=paint("#535553",.5,.4)
	b(road,0,-.07,-46,109,.107,82)
	for side in [-1,1]:
		for j in 12:
			b(line,side*6.55,.04,-8-j*6.5,.14,.012,4.)
		for j in 5:
			var z:float=-17.-15*j
			b(hedge,side*30,.04,z-4,37,.65,1.2)
			rod(steel,side*11,.04,z-4,.085,6.5)
			b(steel,side*11,6.54,z-4,2.3,.12,.32)
			b(line,side*11,6.49,z-4,2.15,.055,.3)
		for j in 31:
			b(line if j%2 else steel,side*8,.04,-6-j*2,.45,.2,2)
	for j in 11:
		b(line,0,.045,-9-j*.7,11,.009,.31)
func _statue() -> void:   # a robed figure on a stepped plinth in a round garden; the face is left plain
	var st := own("plinth", func(): return Build.pbr("concrete_wall_009", 2.0, Color(1.1, 1.0, 0.86))); var bz := paint(Color(0.17, 0.115, 0.06), 0.42, 0.6); var c := Vector3(0, 0, -7)
	rod(own("garden", func(): return Build.flat(Color(0.05, 0.10, 0.025), 0.95)), 0, 0, c.z, 8.0, 0.28, -1, 40)
	for i in 3: rod(st, 0, 0.2 + i * 0.35, c.z, 4.6 - i * 0.9, 0.4, -1, 36)
	b(st, 0, 1.2, c.z, 2.6, 3.0, 2.6); b(st, 0, 4.2, c.z, 3.1, 0.35, 3.1); word(p.sign, 0, 2.9, c.z + 1.32, 2.3, 0.9, "#4a3516")
	rod(bz, 0, 4.5, c.z, 0.92, 3.1, 0.62, 18); rod(bz, 0, 7.5, c.z, 0.70, 1.0, 0.30, 18); rod(bz, 0, 8.45, c.z, 0.30, 0.7, 0.26, 16); rod(bz, 0, 8.7, c.z - 0.06, 0.42, 0.55, 0.30, 16)
	for x in [-1.0, 1.0]: bar(bz, Vector3(x * 0.62, 8.2, c.z), Vector3(x * 0.85, 6.9, c.z + 0.1), 0.34); bar(bz, Vector3(x * 0.85, 6.9, c.z + 0.1), Vector3(x * 0.25, 6.7, c.z + 0.75), 0.28)
	for i in 10: var a := TAU * i / 10.0; rod(paint("#e0dccf"), cos(a) * 7.4, 0, c.z + sin(a) * 7.4, 0.12, 0.9)
func _slides() -> void:   # water park: slide towers and coloured tubes over blue pools
	var W: float = p.w; var d: float = p.d; b(paint("#efe6d0"), 0, 0, -0.3, W, 2.4, 0.5); b(own("pool", func(): return Build.flat(Color(0.02, 0.30, 0.42), 0.05)), 0, 0.02, -d * 0.45, W * 0.8, 0.2, d * 0.5)
	b(paint(p.col), 0, 0, 0.1, 13, 6.4, 1.4); word(p.sign, 0, 4.6, 0.85, 12, 2.4, null, 0.4); word("ملاهي مائية", 0, 2.6, 0.85, 8, 1.2, "#ffffff")
	var cols := [p.alt, p.ink, "#1f9e54", p.col, "#8a3aa8"]
	for k in 5:
		var x := -W * 0.36 + k * W * 0.18; var z := -d * 0.55 - (k % 2) * 6.0; var h := 11.0 + (k % 3) * 3.2; var m := paint(cols[k], 0.25); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: b(paint("#d8dadb", 0.4, 0.3), x + q.x * 1.6, 0, z + q.y * 1.6, 0.3, h, 0.3)
		b(paint("#d8dadb", 0.4, 0.3), x, h - 0.2, z, 4.0, 0.3, 4.0); b(paint(cols[(k + 1) % 5], 0.6), x, h + 2.2, z, 4.4, 0.4, 4.4)
		for q in [-1.0, 1.0]: b(paint("#d8dadb", 0.4, 0.3), x + q * 1.8, h, z, 0.15, 2.3, 0.15)
		var prev := Vector3(x, h + 0.5, z + 2.0); var turns := 1.5 + (k % 2)
		for i in range(1, 41):   # the tube winds down in front of its tower
			var f := i / 40.0; var a := -PI / 2 + f * TAU * turns; var q := Vector3(x + cos(a) * 3.6 * minf(1, f * 5), lerpf(h + 0.5, 0.7, f), z + 6.0 + sin(a) * 3.8); bar(m, prev, q, 1.15); prev = q
			if i % 10 == 0 and q.y > 1.5: b(paint("#d8dadb", 0.4, 0.3), q.x, 0, q.z, 0.25, q.y, 0.25)

func _mosque() -> void:   # stone prayer hall with arched windows, a dome and one or two minarets with a crescent
	var W: float = p.w; var d: float = p.d; var h: float = p.h; base(6); var s := own("mosque" + p.col, func(): return Build.pbr("concrete_wall_009", 2.4, Color(p.col) * 1.12)); var tr := paint(p.alt, 0.5); var gold := paint(Color(0.55, 0.36, 0.09), 0.3, 0.8); var dark := paint("#22282e", 0.2)
	b(s, 0, 0, -d * 0.5, W, h, d); b(tr, 0, h - 0.7, -d * 0.5, W + 0.3, 0.4, d + 0.3); b(s, 0, h, -d * 0.5, W + 0.1, 0.8, d + 0.1)
	for i in int(W / 1.4): b(s, -W * 0.5 + 0.7 + i * 1.4, h + 0.8, -0.1, 0.7, 0.6, 0.3)
	var n := maxi(3, int(W / 4.4)); var u := W / n
	for i in n:
		var x := -W * 0.5 + u * (i + 0.5)
		if absf(x) < u * 0.6: continue
		b(dark, x, 1.6, 0.03, 1.2, h * 0.42, 0.12); _arc(dark, x, 1.6 + h * 0.42, 0.03, 0.6); b(tr, x, 1.35, 0.06, 1.7, 0.22, 0.2)
	b(s, 0, 0, 0.5, u * 1.5, h * 0.92, 1.6); b(dark, 0, 0.1, 1.32, u * 0.8, h * 0.42, 0.1); _arc(dark, 0, 0.1 + h * 0.42, 1.32, u * 0.4); b(tr, 0, h * 0.92, 0.5, u * 1.6, 0.3, 1.8); word(p.sign, 0, h * 0.80, 1.34, u * 1.4, 1.3)
	var r := minf(W, d) * 0.24; rod(s, 0, h, -d * 0.5, r * 1.06, r * 0.55, -1, 24); _dome(tr if p.alt != p.col else s, Vector3(0, h + r * 0.55, -d * 0.5), r); _moon(gold, Vector3(0, h + r * 1.62, -d * 0.5), 0.5)
	for x in ([-1.0, 1.0] if W > 30 else [1.0]):
		var q: float = x * (W * 0.5 - 1.4); var z := -1.6; var m := maxf(h * 2.3, 20.0); b(s, q, 0, z, 2.6, m * 0.45, 2.6); rod(s, q, m * 0.45, z, 1.1, m * 0.33, -1, 8); b(tr, q, m * 0.45, z, 3.1, 0.35, 3.1); rod(tr, q, m * 0.78, z, 1.7, 0.35, -1, 8); rod(s, q, m * 0.78, z, 0.75, m * 0.13, -1, 8); rod(tr, q, m * 0.91, z, 0.9, m * 0.10, 0.05, 12); _moon(gold, Vector3(q, m * 1.01, z), 0.35)
func _arc(m: Material, x: float, y: float, z: float, r: float) -> void:   # half round top of an opening
	for i in 5: var a := (i + 0.5) / 5.0; b(m, x, y + r * i / 5.0, z, 2.0 * r * sqrt(1.0 - a * a), r / 5.0 + 0.01, 0.1)
func _dome(m: Material, o: Vector3, r: float) -> void:
	var i := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = r; s.height = r * 1.1; s.is_hemisphere = true; s.radial_segments = 28; s.rings = 10; i.mesh = s; i.material_override = m; i.transform = t * Transform3D(Basis.IDENTITY, o); w.add_child(i)
func _moon(m: Material, o: Vector3, r: float) -> void:
	bar(m, o - Vector3.UP * 0.2, o + Vector3.UP * r, 0.07); var prev := Vector3.ZERO
	for i in 9:
		var a := lerpf(-3.9, 0.76, i / 8.0); var q := o + Vector3(cos(a) * r, r * 2.0 + sin(a) * r, 0)
		if i: bar(m, prev, q, 0.10)
		prev = q
func _ball() -> void:   # a football on a stepped plinth in a round garden
	var c := Vector3(0, 0, -5.0); rod(own("garden", func(): return Build.flat(Color(0.05, 0.10, 0.025), 0.95)), 0, 0, c.z, 7.5, 0.28, -1, 40); var g := paint(p.col); var gold := paint(Color(0.60, 0.40, 0.10), 0.3, 0.8)
	for i in 3: rod(plaster(), 0, 0.2 + i * 0.4, c.z, 4.2 - i * 0.8, 0.45, -1, 32)
	rod(g, 0, 1.4, c.z, 1.7, 2.6, 0.9, 20); rod(gold, 0, 4.0, c.z, 1.0, 0.3, 1.3, 20); word(p.sign, 0, 2.7, c.z + 1.5, 3.0, 1.4)
	var i := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 2.2; s.height = 4.4; s.radial_segments = 32; s.rings = 16; i.mesh = s; i.material_override = paint("#ecebe6", 0.35); i.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 6.3, c.z)); w.add_child(i)
	for k in 12:   # black patches where a football has them
		var f := (1.0 + sqrt(5.0)) * 0.5; var v: Vector3 = [Vector3(0, 1, f), Vector3(0, -1, f), Vector3(0, 1, -f), Vector3(0, -1, -f), Vector3(1, f, 0), Vector3(-1, f, 0), Vector3(1, -f, 0), Vector3(-1, -f, 0), Vector3(f, 0, 1), Vector3(-f, 0, 1), Vector3(f, 0, -1), Vector3(-f, 0, -1)][k].normalized()
		var j := MeshInstance3D.new(); j.mesh = w.cyl(0.62, 0.70, 0.12, 5); j.material_override = paint("#141416", 0.35); j.transform = t * Transform3D(Basis(Quaternion(Vector3.UP, v)), Vector3(0, 6.3, c.z) + v * 2.13); w.add_child(j)
func _stop() -> void:   # microbus or bus station: long shelters, benches, the board with where they go; the microbuses wait in rows
	var W: float = p.w; var d: float = p.d; var h: float = p.h; b(own("yard", func(): return Build.pbr("concrete_pavement", 2.4, Color(0.42, 0.42, 0.43))), 0, -0.05, -d * 0.5 + 1.5, W + 4, 0.13, d + 5); var c := paint(p.col); var y := paint(p.alt); var st := paint("#8d9094", 0.4, 0.5)
	var n := maxi(1, int(W / 13.0))
	for i in n:
		var x := -W * 0.5 + W * (i + 0.5) / n
		for q in [-4.0, 4.0]: b(st, x + q, 0, -d + 2.0, 0.18, 3.1, 0.18)
		b(c, x, 3.1, -d + 2.4, 10.0, 0.22, 3.4); b(y, x, 3.0, -d + 4.1, 10.0, 0.3, 0.1); b(st, x, 0.45, -d + 1.7, 7.0, 0.08, 0.5)
		for q in [-3.0, 0.0, 3.0]: b(st, x + q, 0, -d + 1.7, 0.08, 0.45, 0.4)
	for x in [-1.0, 1.0]: b(st, x * minf(W * 0.3, 7.0), 0, 0.6, 0.25, h, 0.25)
	b(c, 0, h - 1.4, 0.6, minf(W * 0.8, 17.0), 1.9, 0.3); b(y, 0, h - 1.55, 0.62, minf(W * 0.8, 17.0), 0.16, 0.34); word(p.sign, 0, h - 0.45, 0.78, minf(W * 0.74, 16.0), 1.6, null, 0.4)
# ---------- blue road signs for what the trees or other buildings hide ----------
func _signs() -> void:
	var L := [[], []]; var all := []
	for q: Dictionary in w.P.places:
		if absf(q.off) > 84: all.append([q.s, q.off, (q.name as String)])
	for q: Dictionary in w.P.known:
		if absf(q.off) > 150: all.append([q.s, q.off, q.name])
	all.sort_custom(func(x, y): return x[0] < y[0]); p = {"ink": "#f4f4f2"}
	var navy := paint(Color(0.010, 0.05, 0.19), 0.7); var rim := paint("#e8e8e6")
	for q: Array in all:
		var side := signf(q[1]); var row: Array = L[0 if side > 0 else 1]; var s: float = q[0] - 150.0
		if row.size() and s - row[-1][0] < 45.0 and row[-1][1].size() < 3: row[-1][1].append(q[2]); continue   # neighbours share a sign
		row.append([maxf(s, 60.0), [q[2]]])
	for i in 2:
		for q: Array in L[i]:
			var x := -9.3 if i == 0 else 9.3; var n: int = q[1].size(); var h := n * 0.85 + 0.25; t = w.face(q[0], 0, 0, -PI / 2); t.origin.y += w.lift(q[0])
			b(paint("#8d9094", 0.4, 0.5), x - 1.2, 0, -0.1, 0.12, 2.6 + h, 0.12); b(paint("#8d9094", 0.4, 0.5), x + 1.2, 0, -0.1, 0.12, 2.6 + h, 0.12); b(rim, x, 2.5, 0, 3.9, h + 0.1, 0.06); b(navy, x, 2.55, 0.02, 3.8, h, 0.06)
			for k in n: w.text(("← " if i == 0 else "") + q[1][k] + (" →" if i == 1 else ""), minf(0.62, 6.6 / (q[1][k].length() + 2.0)), t, Vector3(x, 2.55 + h - 0.55 - k * 0.85, 0.06), Color(0.95, 0.95, 0.95), 260)
	_flush()

# Frontage on the October approach. All positions are local to the surveyed street.
func _campus_walk(width:float) -> void:
	var lawn:=paint("#447344")
	var trim:=paint("#ddcfad")
	var metal:=paint("#393633",.4,.55)
	var light:=paint("#ffe6af")
	for s in [-1,1]:
		b(trim,s*(width*.25+3),.12,8,width*.5-7,.29,9)
		b(lawn,s*(width*.25+3),.41,8,width*.5-7,.06,8.75)
		for j in int(width/14):
			var x:float=s*(7.1+j*6.8)
			rod(metal,x,.43,11.7,.055,2.65)
			rod(light,x,3.08,11.7,.18,.4)
			rod(metal,x,3.48,11.7,.22,.1)
			b(lawn,x,.45,4.5,3.2,.46,.83)
	if not w.W.has("visitors"): w.W.visitors=[]
	for j in 10:
		var d:Vector3=t.basis.x*(1 if j%2 else -1)
		w.W.visitors.append([t*Vector3((j-4.5)*width*.081,.12,13.6+(j%3)*.68),Vector2(d.x,d.z),2.3+j%3])
func _must() -> void:
	base(18)
	var ivory:=paint("#e9dfc9")
	var sand:=paint("#c1b497")
	var gold:=paint("#b59756",.32,.56)
	var green:=paint("#104c3b")
	var tint:=own("campus",func():return Build.shader("res://visual/atrium.gdshader",{}))
	b(ivory,0,.1,-16.5,78,12.85,27)
	b(sand,0,13,-16.5,78.5,.44,27.4)
	for s in [-1,1]:
		b(ivory,s*15,.18,-10,10,15.6,17)
		for j in 3:
			var x:float=s*(12.1+j*2.62)
			b(tint,x,1.8,-1.37,1.27,12.2,.32)
			for k in 4: b(sand,x,2+k*3.,-1.16,1.39,.15,.12)
		for j in 7:
			var x:float=s*(21.1+j*2.7)
			b(tint,x,1,-2.84,1.65,10.7,.46)
			b(sand,x+1.24*s,0,-2.76,.28,13.36,.52)
			for k in 3: b(ivory,x,3.61+k*3.77,-2.5,1.97,.35,.38)
		b(ivory,s*9.4,1.04,1,2,15.36,9)
		rod(gold,s*7.38,1.07,4.4,.66,13.78)
		for y in [1.05,14.55]: rod(sand,s*7.38,y,4.4,.91,.38)
	for j in 8: b(sand,0,.12,5.5+j*.42,20.8,1.04-.13*j,.44)
	b(ivory,0,.12,1,20.83,1,8.7)
	b(tint,0,1.1,-2.6,17,14,.55)
	for j in range(-5,6): b(gold,j*1.52,1.13,-2.27,.085,13.6,.09)
	for y in [4.35,8.1,11.77]: b(gold,0,y,-2.23,16.6,.13,.1)
	b(ivory,0,14.8,.9,21,3.51,9.6)
	b(sand,0,18.3,.9,21.4,.25,10.1)
	b(green,0,15.35,5.75,2.18,2.5,.19)
	word("MUST",0,16.55,5.86,2,.88,"#f4da87",1)
	word("جامعة مصر\nللعلوم والتكنولوجيا",5.53,16.61,5.76,8,2.64,"#173a31")
	word("Misr University for\nScience & Technology",-5.53,16.61,5.76,8,2.46,"#173a31")
	# Stepped pyramid with a low lantern at the apex.
	for j in 22:
		var r:=26.-j*.92
		b(sand,0,13.35+.36*j,-17,r,.405,r)
	rod(gold,0,21.18,-17,2.84,.56)
	_dome(paint("#537166"),Vector3(0,21.68,-17),2.8)
	for j in range(-4,5):
		rod(gold,j*2.33,18.41,5,.037,3.15)
		b(green if j%2 else ivory,j*2.33+.58,20.38,5,1.12,1.09,.045,.18)
	_campus_walk(78)
func _caf() -> void:
	base(17)
	var white:=paint("#ebe5d8")
	var teal:=paint("#17546a",.16,.5)
	var lime:=paint("#8cac48")
	var frame:=paint("#abbfc3",.35,.7)
	b(white,0,0,-13,63,17.85,20)
	for i in range(-14,15):
		var x:=i*2.05
		var z:=1.7-.005*x*x
		var yaw:=atan(.01*x)
		for j in 5:
			b(teal,x,.21+j*3.54,z,2.11,3.46,.28,yaw)
			b(frame,x,.18+j*3.54,z+.15,2.12,.092,.14,yaw)
		b(frame,x+1,0,z+.18-.01*x,.067,18,.13)
		b(white,x,17.85,z,2.14,.43,1.15,yaw)
	for s in [-1,1]: b(white,s*30.66,0,-3.15,3.4,19,4.5)
	b(lime,0,3.78,4,17,.46,5)
	for x in [-7,7]: rod(white,x,.1,6,.19,3.68)
	word("CAF",0,14.8,2.08,13,5.6,"#fff2b7",1)
	word("الاتحاد الأفريقي لكرة القدم",0,10.94,2.08,21,1.65,"#ffffff",1)
	_campus_walk(62)
func _retail() -> void:
	base(12)
	var a:bool=p.name=="دولفين مول"
	var trim:=paint("#ece9de")
	var c:=paint("#23547c" if a else "#72554a")
	var shop:=shop_()
	var half:float=p.w*.5
	b(plaster(),0,.1,-p.d*.5,p.w,p.h,p.d)
	b(c,0,4.45,.53,p.w,8,1.15)
	for i in int(p.w/4.):
		var x:float=-half+2+i*4.
		b(shop,x,.12,.32,3.82,4.22,.21)
		b(office(),x,5,1.16,3.78,5,.18)
		b(trim,x-2,.11,1.12,.3,12.29,.6)
		b(c,x,3.77,1.58,3.95,.38,3.05)
	for i in [-1,1]:
		b(trim,i*(half-2),0,.58,4.1,p.h+1.1,4)
		b(c,i*13,0,2.38,2.05,13.2,3.9)
	b(own("atrium",func():return Build.shader("res://visual/atrium.gdshader",{})),0,0,2,24,12,.31)
	b(trim,0,4.49,4.14,26,.31,4.4)
	b(c,0,11,2.42,28,5.88,2.61)
	word("دولفين مول" if a else "فاميلي مول",0,15.2,3.8,25,3.55,"#ff6554" if a else "#ffe2a7",1)
	word("DOLPHIN MALL" if a else "FAMILY MALL",0,12.62,3.8,25,2.36,"#ffffff",1)
	for j in range(-6,7): b(trim,j*1.84,.12,2.21,.074,10.9,.12)
	for y in [3.7,7.4]: b(trim,0,y,2.21,24,.16,.12)
	for side in [-1,1]:
		for j in 4:
			var x:float=side*(17+j*7)
			b(trim,x,.12,7,4,.47,1.4)
			b(paint("#455f33"),x,.59,7,3.8,.62,1.21)
			rod(c,x+side*2.85,.12,7,.063,3.6)
			rod(trim,x+side*2.85,3.72,7,.23,.4)
	if not w.W.has("visitors"): w.W.visitors=[]
	for j in 15:
		var dir:Vector3=t.basis.x*(-1 if j%2 else 1)
		w.W.visitors.append([t*Vector3((j-7)*4.,.12,8.9+j%3),Vector2(dir.x,dir.z),3.5])
func _terminal() -> void:
	base(14)
	b(office(),0,0,-15,107,12,27)
	for j in range(-10,11):
		b(plaster(),j*5,0,-1,.51,13,.9)
		bar(paint("#ddd8c9"),Vector3(j*5,.14,4),Vector3(j*5,13,8),.41)
	b(paint("#e8e5dd"),0,12.42,-8,111,1.17,34)
	b(paint("#1c435e"),0,9.6,1.1,49,3,.34)
	word(p.sign,0,11.1,1.4,45,3)
func _hotel() -> void:
	_firm()
	for s in [-1,1]:
		for i in 5:
			b(plaster(),s*(6.62+i*4.74),.15,.05,.38,p.h,.87)
			for j in 7: b(paint("#e5d9c2"),s*(8.84+i*4.74),4.2+j*3.68,.62,4.42,.19,1.5)
func _civic() -> void:
	_firm()
	for j in range(-4,5):
		b(plaster(),j*5.8,0,1,1.13,p.h,2.92)
	b(paint("#e0d3b4"),0,p.h,1,58,.74,4.8)
