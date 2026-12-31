extends Node3D
# The drag strip beside every place where friends meet: two lanes, a tree of lamps, a quarter mile and room to stop. It is built with the place, so nothing loads when two of them race.
# No class name: a small update cannot teach the game new ones.
# x, z: the middle of the start line in the frame of the yard. way: 1 = towards x+, -1 = towards x-. up: over the floor of the yard.
const WHERE := {"gate": {"x": -40.0, "z": 27.3, "way": 1}, "glass": {"x": 40.0, "z": 26.5, "way": -1}, "hyper": {"x": 0.0, "z": 34.5, "way": -1}, "garage": {"x": -24.0, "z": 26.4, "way": 1}, "desert": {"x": -30.0, "z": 36.0, "way": 1, "up": 0.05}}
const LONG := [402.0, 201.0]     # a quarter and an eighth of a mile
const REST := 115.0              # behind the finish of the long one: here the cars are stopped
const BACK := 12.0
const HALF := 5.6                # to the barrier
const WIDE := 6.9                # of the floor
const LANE := 2.7                # the middle of a lane from the middle
var yard: Node3D
var id := ""
var high := 4.0
var lamps := []                  # [left, right] -> [amber, amber, amber, green, red], each [mesh, lit, dark]
var gate: Node3D                 # over the finish, moved for the short one
func build(y: Node3D, id_: String) -> void:
	yard = y; id = id_; name = "Strip"; var q: Dictionary = WHERE[id]; transform = Transform3D(Basis(Vector3.UP, -PI / 2 * q.way), Vector3(q.x, q.get("up", 0.0), q.z)); high = 6.4 if id == "garage" else 5.8
	_floor(); _paint(); _sides(); _tree(); _arch(-1.2, "DRAG", Color("ffc315")); gate = _arch(LONG[0], "FINISH", Color("f5f6f3")); _light()
	if id == "garage": _tunnel()
# ---------- where things are ----------
func where(p: Vector3) -> Vector2: var q := global_transform.affine_inverse() * p; return Vector2(-q.z, q.x)   # metres from the start line, metres to the right
func holds(p: Vector3) -> bool: var q := where(p); var y := (global_transform.affine_inverse() * p).y; return q.x > -BACK - 2.0 and q.x < LONG[0] + REST + 2.0 and absf(q.y) < WIDE + 1.0 and y > -1.5 and y < 12.0
func grid(side: int, size: Vector3) -> Transform3D: return global_transform * Transform3D(Basis.IDENTITY, Vector3(LANE * (1 if side else -1), 0.03, size.z / 2 + 0.15))   # the nose at the line
func yaw() -> float: return global_rotation.y
func at(s: float, off: float, y: float) -> Vector3: return global_transform * Vector3(off, y, -s)
func length(m: float) -> void: gate.position.z = -m
# ---------- building ----------
func _floor() -> void:
	var m: Material = yard.lot(); var n := ceili((LONG[0] + REST + BACK) / 22.0); var step := (LONG[0] + REST + BACK) / n
	for i in n:   # in pieces: a phone lights each with a few lamps only
		var a := BACK - i * step; var b := a - step; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); Build.quad(st, Vector3(-WIDE, 0, a), Vector3(-WIDE, 0, b), Vector3(WIDE, 0, b), Vector3(WIDE, 0, a), Vector2(-WIDE, a), Vector2(-WIDE, b), Vector2(WIDE, b), Vector2(WIDE, a)); st.generate_tangents(); Build.add(self, st.commit(), m)
	_solid(Vector3(WIDE * 2, 2, step * n + 2), Vector3(0, -1, BACK - step * n / 2))
func _solid(size: Vector3, pos: Vector3) -> void: var t := transform * Transform3D(Basis.IDENTITY, pos); yard.solid(Vector3(size.z, size.y, size.x), t.origin)
func _many(m: Material, a: Array, far := 0.0) -> void:   # boxes: [size, middle]
	var l: Array[Transform3D] = []; for q in a: l.append(Transform3D(Basis.from_scale(q[0]), q[1]))
	Build.many(self, BoxMesh.new(), m, l, far)
func _paint() -> void:
	var a := []; var dark := []; var end: float = LONG[0] + REST
	for s in range(0, int(end), 12): a.append([Vector3(0.14, 0.006, 6.0), Vector3(0, 0.006, -s - 3.0)])
	for x in [-HALF + 0.35, HALF - 0.35]: for s in range(-int(BACK), int(end), 20): a.append([Vector3(0.12, 0.006, 20.0), Vector3(x, 0.006, -s - 10.0)])
	a.append([Vector3(HALF * 2 - 0.7, 0.007, 0.35), Vector3(0, 0.007, 0.0)])
	for f in LONG: for i in 14: for j in 2: (a if (i + j) % 2 else dark).append([Vector3(0.75, 0.007, 0.6), Vector3((i - 6.5) * 0.75, 0.008, -f - j * 0.6)])
	_many(Build.flat(Color(0.78, 0.78, 0.76), 0.7), a); _many(Build.flat(Color(0.02, 0.02, 0.02), 0.7), dark)
	var rub := []; for x in [-LANE, LANE]: for w in [-0.75, 0.75]: rub.append([Vector3(0.24, 0.004, 34.0), Vector3(x + w, 0.004, -15.0)])   # everybody spins the tyres here
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.01, 0.01, 0.012, 0.55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.6; _many(m, rub)
func _sides() -> void:
	var red := []; var pale := []; var end: float = LONG[0] + REST; var i := 0; var s := -BACK
	while s < end:
		for x in [-HALF - 0.2, HALF + 0.2]: (red if i % 2 else pale).append([Vector3(0.36, 0.8, 3.94), Vector3(x, 0.4, -s - 2.0)])
		s += 4.0; i += 1
	for x in range(-5, 6): (red if x % 2 else pale).append([Vector3(1.05, 0.9, 0.6), Vector3(x * 1.06, 0.45, -end)]); (red if x % 2 else pale).append([Vector3(1.05, 0.8, 0.4), Vector3(x * 1.06, 0.4, BACK)])
	_many(Build.flat(Color(0.48, 0.02, 0.02), 0.5), red); _many(Build.flat(Color(0.74, 0.74, 0.72), 0.6), pale)
	for x in [-HALF - 0.2, HALF + 0.2]: _solid(Vector3(0.4, 1.6, end + BACK), Vector3(x, 0.8, (BACK - end) / 2))
	for z in [BACK + 0.2, -end - 0.2]: _solid(Vector3(HALF * 2 + 1, 2.4, 0.8), Vector3(0, 1.2, z))
	var glow := []; for k in range(0, int(end), 8): for x in [-HALF - 0.2, HALF + 0.2]: glow.append([Vector3(0.10, 0.07, 1.6), Vector3(x, 0.84, -k)])
	_many(yard.glow(Color("ff980e"), 2.6), glow)
func _tree() -> void:
	var dark := Build.flat(Color(0.03, 0.03, 0.035), 0.5); Build.box(self, Vector3(0.14, 1.2, 0.14), Vector3(0, 0.6, -9.0), dark); Build.box(self, Vector3(0.86, 1.95, 0.18), Vector3(0, 2.0, -9.0), dark); var off := Build.flat(Color(0.10, 0.10, 0.10), 0.3); var ball := SphereMesh.new(); ball.radius = 0.14; ball.height = 0.28; ball.radial_segments = 14; ball.rings = 7
	var lit := [yard.glow(Color(1.0, 0.55, 0.02), 6.0), yard.glow(Color(0.05, 1.0, 0.15), 6.0), yard.glow(Color(1.0, 0.03, 0.02), 6.0)]
	for x in [-0.22, 0.22]:
		var a := []
		for k in 5: var m := Build.add(self, ball, off, Vector3(x, 2.76 - k * 0.38, -8.9)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.append([m, lit[0 if k < 3 else k - 2], off])
		lamps.append(a)
func show_lamps(side: int, on: Array) -> void: for k in 5: var q: Array = lamps[side][k]; q[0].material_override = q[1] if on.has(k) else q[2]
func _arch(s: float, words: String, c: Color) -> Node3D:
	var g := Node3D.new(); g.position.z = -s; add_child(g); var dark := Build.flat(Color(0.03, 0.035, 0.05), 0.45); var w := HALF + 0.55; var h := high - 0.9
	for q in [[Vector3(0.4, h, 0.4), Vector3(-w, h / 2, 0)], [Vector3(0.4, h, 0.4), Vector3(w, h / 2, 0)], [Vector3(w * 2 + 0.4, 1.0, 0.45), Vector3(0, h, 0)]]: Build.box(g, q[0], q[1], dark)
	Build.box(g, Vector3(w * 2 + 0.4, 0.07, 0.5), Vector3(0, h - 0.53, 0), yard.glow(c, 2.4))
	for k in [1, -1]: var l := Label3D.new(); l.text = words; l.font = yard.world.font; l.font_size = 128; l.pixel_size = 0.0066; l.modulate = c; l.outline_size = 0; l.shaded = false; l.double_sided = false; l.position = Vector3(0, h, 0.24 * k); l.rotation.y = 0.0 if k > 0 else PI; g.add_child(l)
	return g
func _light() -> void:
	var dusk := id != "garage"; var c := Color(0.90, 0.95, 1.0)
	for s in ([4.0] if yard.phone else [-4.0, 14.0, 36.0]): var l: OmniLight3D = yard._lamp(transform * Vector3(0, 4.4, -s), c, 9.0, 22.0, dusk); l.shadow_enabled = false
	for s in ([] if yard.phone else [LONG[1], LONG[0]]): yard._lamp(transform * Vector3(0, 4.4, -s + 3.0), c, 9.0, 24.0, dusk)
func _tunnel() -> void:   # the garage has no sky: a hall of its own, open to the side where the others stand
	var end: float = LONG[0] + REST; var wall := Build.pbr("concrete_wall_008", 3.5, Color(0.56, 0.60, 0.66)); var dark := Build.flat(Color(0.13, 0.14, 0.16), 0.7); var tube := []; var line := []; var n := 12; var step := (end + BACK + 2.0) / n
	for i in n: var z := BACK + 1.0 - (i + 0.5) * step; Build.box(self, Vector3(WIDE * 2 + 1, 0.4, step), Vector3(0, high + 0.2, z), dark); Build.box(self, Vector3(0.5, high, step), Vector3(WIDE + 0.25, high / 2, z), wall)
	var a: float = -yard.half.x - WHERE[id].x; var b: float = yard.half.x - WHERE[id].x   # metres of the strip that lie beside the garage
	for q in [[-BACK - 1.0, a, 0.0], [a, b, 3.7], [b, (b + end) / 2, 0.0], [(b + end) / 2, end + 1.0, 0.0]]: Build.box(self, Vector3(0.5, high - q[2], q[1] - q[0]), Vector3(-WIDE - 0.25, (high + q[2]) / 2, -(q[0] + q[1]) / 2), wall)
	for z in [BACK + 1.25, -end - 1.25]: Build.box(self, Vector3(WIDE * 2 + 1, high, 0.5), Vector3(0, high / 2, z), wall)
	for s in range(-8, int(end), 10): tube.append([Vector3(WIDE * 1.5, 0.06, 0.16), Vector3(0, high - 0.05, -s)])
	for s in range(-int(BACK), int(end), 20): line.append([Vector3(0.05, 0.09, 20.0), Vector3(WIDE - 0.02, 1.4, -s - 10.0)])
	_many(yard.glow(Color(0.80, 0.93, 1.0), 5.0), tube); _many(yard.glow(Color("ff980e"), 3.4), line)
