extends Node3D
# The places where friends meet: a closed, level yard with nothing in it but them. Three stand in front of real landmarks, two are built here.
# No class name: a small update cannot teach the game new ones.
# at: [s from Mall of Arabia, metres left, x, z] of the middle, in the frame of the landmark (x along the road, z towards it). half: half its size.
const LIST := [
	{"id": "gate", "name": "بوابة مول العرب", "about": "قدام البوابة القديمة", "at": [300.0, 122.0, 55.0, 20.0], "half": Vector2(45, 20)},
	{"id": "glass", "name": "مول العرب الجديد", "about": "قدام الواجهة الإزاز", "at": [300.0, 122.0, 405.0, 18.0], "half": Vector2(45, 19)},
	{"id": "hyper", "name": "هايبر وان", "about": "تحت اليافطة الكبيرة", "at": [5796.0, 184.0, 4.0, 32.0], "half": Vector2(43, 17)},
	{"id": "garage", "name": "جراج تحت الأرض", "about": "نيون وأرضية بتلمع", "at": [300.0, 122.0, 55.0, 20.0], "half": Vector2(30, 19)},
	{"id": "desert", "name": "صحرا الأهرامات", "about": "رمل ونار وسما مفتوحة", "at": [300.0, 122.0, 55.0, 20.0], "half": Vector2(44, 44)}]
const TOP := 0.34                 # the yard lies over the kerbs and lines of the ground below it
const ROW := 7.8                  # the middle of a bay from the edge: a camera behind the car still stands inside
const DEEP := -60.0               # the garage, under the town
const AWAY := 3600.0              # the desert, south of everything
const WALL := 1 << 2              # stops cars and people, but not the eye of a camera
const Strip := preload("res://world/strip.gd")
var strip: Node3D                # two of them race beside the others
var world: Node3D
var k := 0
var half := Vector2(40, 20)
var env: Environment              # the garage has a light of its own
var suns := []
var phone := false
var fire: OmniLight3D
var rock: StandardMaterial3D        # of the pyramids: lit from below by night
var t := 0.0
static func one(i: int) -> Dictionary: return LIST[clampi(i, 0, LIST.size() - 1)]
static func at(w: Node3D, i: int) -> Transform3D:
	var q: Array = one(i).at; var f: Transform3D = w.face(q[0] + w.base(), q[1]); f.origin.y = 0.0; f = f.translated_local(Vector3(q[2], TOP, q[3]))
	if one(i).id == "garage": f.origin.y = DEEP
	if one(i).id == "desert": f = Transform3D(Basis.IDENTITY, f.origin + Vector3(0, -TOP, AWAY))
	return f
func inside() -> bool: return LIST[k].id == "garage"
func build(w: Node3D, i: int) -> void:
	world = w; k = clampi(i, 0, LIST.size() - 1); half = LIST[k].half; phone = Prefs.phone_like(); name = "Yard"; global_transform = at(w, k)
	match LIST[k].id:
		"garage": _garage()
		"desert": _desert()
		_: _open()
	strip = Strip.new(); add_child(strip); strip.build(self, LIST[k].id); light()
func _exit_tree() -> void: _suns(true)
func _suns(on: bool) -> void:
	if on:
		for n in suns: if is_instance_valid(n): n.show()
		suns.clear(); return
	for n in world.get_children(): if n is DirectionalLight3D and n.visible: suns.append(n); n.hide()
func light() -> void:   # after every change of the weather
	_suns(true)
	if inside(): _suns(false)
	if rock: rock.emission_enabled = Weather.night > 0.5; rock.emission_energy_multiplier = 0.55
	for n in find_children("*", "Light3D", true, false): if n.has_meta("dusk"): n.visible = Weather.night > 0.5 or inside()
# ---------- where people stand ----------
func spot(i: int) -> Transform3D:   # twelve bays in two rows that look at each other
	i = posmod(i, 12)
	if LIST[k].id == "desert": var a := PI * 0.5 + (i - 5.5) * 0.36; var o := Vector3(cos(a) * 17.0, 0.03, -sin(a) * 17.0); return global_transform * Transform3D(Basis(Vector3.UP, atan2(o.x, o.z)), o)
	var far := i % 2 == 0; var x := (i / 2 - 2.5) * 6.0; return global_transform * Transform3D(Basis(Vector3.UP, PI if far else 0.0), Vector3(x, 0.03, (-half.y + ROW) if far else (half.y - ROW)))
func holds(p: Vector3, more := 1.5) -> bool:
	var q := global_transform.affine_inverse() * p
	if q.y < -1.5 or q.y > 30.0: return false
	return Vector2(q.x, q.z).length() < 62.0 + more if LIST[k].id == "desert" else absf(q.x) < half.x + more and absf(q.z) < half.y + more
func clamp_eye(p: Vector3) -> Vector3:   # where a camera may stand
	var q := global_transform.affine_inverse() * p; var m := Vector2(56, 56) if LIST[k].id == "desert" else half - Vector2(0.6, 0.6)
	q.x = clampf(q.x, -m.x, m.x); q.z = clampf(q.z, -m.y, m.y); q.y = clampf(q.y, 0.15, 3.9 if inside() else 16.0)
	if LIST[k].id == "desert": q.y = maxf(q.y, dune(q.x, q.z) + 0.3)
	return global_transform * q
# ---------- pieces ----------
var bodies := {}
func solid(size: Vector3, pos: Vector3, layer := 1, turn := 0.0) -> void:
	if not bodies.has(layer):
		var b := StaticBody3D.new(); b.collision_layer = layer; b.collision_mask = 0; b.set_meta("grip", 1.0); b.set_meta("kind", "road" if layer == 1 else "rail"); b.physics_material_override = PhysicsMaterial.new(); b.physics_material_override.friction = 0.1; add_child(b); bodies[layer] = b
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; c.position = pos; c.rotation.y = turn; bodies[layer].add_child(c)
func box(size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D: return Build.box(self, size, pos, m)
func glow(c: Color, e: float) -> StandardMaterial3D: var m := Build.flat(c, 0.4); m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e; return m
func _floor(m: Material, metres := 1.0) -> void:   # in pieces: a phone lights each with a few lamps only
	var nx := ceili(half.x / 11.0) ; var nz := ceili(half.y / 11.0)
	for i in nx * 2:
		for j in nz * 2:
			var x0 := -half.x + i * half.x / nx; var x1 := x0 + half.x / nx; var z0 := -half.y + j * half.y / nz; var z1 := z0 + half.y / nz; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			Build.quad(st, Vector3(x0, 0, z1), Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector2(x0, z1) / metres, Vector2(x0, z0) / metres, Vector2(x1, z0) / metres, Vector2(x1, z1) / metres); st.generate_tangents(); Build.add(self, st.commit(), m)
	solid(Vector3(half.x * 2 + 2, 2, half.y * 2 + 2), Vector3(0, -1, 0))
func _fence(h := 4.0) -> void:
	for s in [-1.0, 1.0]: solid(Vector3(half.x * 2 + 2, h, 1), Vector3(0, h / 2, s * (half.y + 0.3)), WALL); solid(Vector3(1, h, half.y * 2 + 2), Vector3(s * (half.x + 0.3), h / 2, 0), WALL)
func _bays(paint: Material) -> void:
	var list: Array[Transform3D] = []
	for z in [-1.0, 1.0]: for i in 7: list.append(Transform3D(Basis.from_scale(Vector3(0.1, 0.006, 5.2)), Vector3((i - 3) * 6.0, 0.006, z * (half.y - ROW))))
	var b := BoxMesh.new(); Build.many(self, b, paint, list, 160.0)
func _lamp(p: Vector3, c: Color, e: float, r: float, dusk := true) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.light_specular = 0.35; l.light_size = 0.2; l.light_cull_mask = Weather.OUT
	if dusk: l.set_meta("dusk", true)
	add_child(l); return l
func _strings(posts: Array, bulbs: Material) -> void:   # poles with small lamps hanging between them
	var dark := Build.flat(Color(0.07, 0.07, 0.08), 0.5, 0.4); var ball: Array[Transform3D] = []; var wire: Array[Transform3D] = []; var pole: Array[Transform3D] = []; var h := 4.7
	for i in posts.size():
		var a: Vector3 = posts[i]; var b: Vector3 = posts[(i + 1) % posts.size()]; var n := maxi(3, int(a.distance_to(b) / 1.1)); var last := Vector3.INF; pole.append(Transform3D(Basis.from_scale(Vector3(0.09, h, 0.09)), a + Vector3.UP * h / 2))
		for j in n + 1:
			var f := j / float(n); var p := a.lerp(b, f) + Vector3.UP * (h - 0.05 - 0.85 * 4.0 * f * (1.0 - f))
			if last != Vector3.INF: wire.append(Transform3D(Basis.looking_at(p - last) * Basis.from_scale(Vector3(0.015, 0.015, p.distance_to(last))), (p + last) / 2))
			if j < n: ball.append(Transform3D(Basis.IDENTITY, p - Vector3.UP * 0.07))
			last = p
	var b := BoxMesh.new(); Build.many(self, b, dark, pole); Build.many(self, b, dark, wire, 70.0); var s := SphereMesh.new(); s.radius = 0.055; s.height = 0.11; s.radial_segments = 8; s.rings = 4; Build.many(self, s, bulbs, ball, 220.0)
func _words(s: String, size: float, p: Vector3, turn: float, c: Color) -> void:
	var l := Label3D.new(); l.text = s; l.font = world.font; l.font_size = 128; l.pixel_size = size / 128.0; l.modulate = c; l.outline_size = 0; l.shaded = false; l.double_sided = false; l.position = p; l.rotation.y = turn; add_child(l)
func _board(x: float, z: float, turn: float) -> void:   # the wall for the group picture
	var b := Basis(Vector3.UP, turn); var o := Vector3(x, 0, z); var dark := Build.flat(Color(0.035, 0.045, 0.065), 0.45, 0.1); var rim := glow(Color("ffc315"), 1.6)
	for q in [[Vector3(9.0, 3.3, 0.25), Vector3(0, 1.75, 0), dark], [Vector3(9.0, 0.07, 0.29), Vector3(0, 3.42, 0), rim], [Vector3(9.0, 0.07, 0.29), Vector3(0, 0.12, 0), rim]]: var m := box(q[0], o + b * q[1], q[2]); m.rotation.y = turn
	var f := b * Vector3(0, 0, 0.16); _words("OCTOBER", 1.15, o + f + Vector3.UP * 2.45, turn, Color("f5f6f3")); _words("HUNTERS", 1.15, o + f + Vector3.UP * 1.15, turn, Color("ffc315")); solid(Vector3(9.0, 3.4, 0.4), o + Vector3.UP * 1.7, 1, turn)
# ---------- in front of a landmark ----------
func lot() -> Material: return Build.shader("res://shaders/road.gdshader", {"alb": Build.tex("asphalt_pit_lane_diff"), "nor": Build.tex("asphalt_pit_lane_nor"), "arm": Build.tex("asphalt_pit_lane_arm"), "macro": Build.tex("aerial_asphalt_01_diff"), "noise": world.noise, "half_width": 90000.0, "lanes": 90000, "painted": 0.0})
func _open() -> void:
	_floor(lot()); _fence(); _bays(Build.flat(Color(0.72, 0.72, 0.70), 0.7)); var kerb := Build.pbr("concrete_wall_009", 1.6, Color(0.86, 0.84, 0.80))
	for s in [-1.0, 1.0]: box(Vector3(half.x * 2 + 1.0, 0.85, 0.5), Vector3(0, -0.12, s * (half.y + 0.25)), kerb); box(Vector3(0.5, 0.85, half.y * 2), Vector3(s * (half.x + 0.25), -0.12, 0), kerb)
	var posts := []; var nx := roundi(half.x * 2 / 15.0); var nz := roundi(half.y * 2 / 13.0); var hx := half.x + 0.25; var hz := half.y + 0.25
	for i in nx: posts.append(Vector3(-hx + i * 2 * hx / nx, 0, -hz))
	for i in nz: posts.append(Vector3(hx, 0, -hz + i * 2 * hz / nz))
	for i in nx: posts.append(Vector3(hx - i * 2 * hx / nx, 0, hz))
	for i in nz: posts.append(Vector3(-hx, 0, hz - i * 2 * hz / nz))
	_strings(posts, glow(Color(1.0, 0.80, 0.50), 3.2)); _board(-half.x + 1.4, 0, PI / 2)
	for x in ([-0.5, 0.5] if phone else [-0.66, 0.0, 0.66]): for z in [-1.0, 1.0]: _lamp(Vector3(x * half.x, 5.0, z * half.y * 0.55), Color(1.0, 0.86, 0.66), 15.0, 26.0)
	if phone: _lamp(Vector3(0, 6.5, 0), Color(1.0, 0.86, 0.66), 20.0, 26.0)   # the middle, where everybody stands
# ---------- under the ground ----------
func _garage() -> void:
	var H := 4.3; var slab := Build.pbr("concrete_pavement", 3.4, Color(0.66, 0.68, 0.71)); slab.roughness_texture = null; slab.roughness = 0.22; slab.metallic_specular = 0.6; slab.normal_scale = 0.25
	var wall := Build.pbr("concrete_wall_008", 3.5, Color(0.56, 0.60, 0.66)); var dark := Build.flat(Color(0.13, 0.14, 0.16), 0.7); var tube := glow(Color(0.80, 0.93, 1.0), 5.0); var amber := glow(Color("ff980e"), 3.4); var yellow := Build.flat(Color(0.85, 0.55, 0.02), 0.45); var white := Build.flat(Color(0.8, 0.8, 0.8), 0.5)
	_floor(slab); _bays(white); box(Vector3(half.x * 2 + 1, 0.4, half.y * 2 + 1), Vector3(0, H + 0.2, 0), dark)
	for s in [-1.0, 1.0]:
		if s < 0: box(Vector3(half.x * 2 + 1, H, 0.5), Vector3(0, H / 2, s * (half.y + 0.25)), wall)
		else:   # open to the strip: a beam on pillars
			box(Vector3(half.x * 2 + 1, H - 3.5, 0.5), Vector3(0, (H + 3.5) / 2, half.y + 0.25), wall); for x in [-30.0, -18.0, -6.0, 6.0, 18.0, 30.0]: box(Vector3(0.5, 3.6, 0.5), Vector3(x, 1.8, half.y + 0.25), wall)
		box(Vector3(0.5, H, half.y * 2), Vector3(s * (half.x + 0.25), H / 2, 0), wall); solid(Vector3(half.x * 2 + 2, 6, 1), Vector3(0, 3, s * (half.y + 0.5)), 1 if s < 0 else WALL); solid(Vector3(1, 6, half.y * 2 + 2), Vector3(s * (half.x + 0.5), 3, 0))
		if s < 0: box(Vector3(half.x * 2, 0.09, 0.05), Vector3(0, 1.05, s * (half.y - 0.02)), amber)
		box(Vector3(0.05, 0.09, half.y * 2), Vector3(s * (half.x - 0.02), 1.05, 0), amber)
		for x in [-24.0, -12.0, 0.0, 12.0, 24.0]:
			var p := Vector3(x, 0, s * 7.4); box(Vector3(0.7, H, 0.7), p + Vector3.UP * H / 2, wall); solid(Vector3(0.7, H, 0.7), p + Vector3.UP * H / 2); box(Vector3(0.74, 0.5, 0.74), p + Vector3.UP * 0.55, yellow); box(Vector3(0.75, 0.16, 0.75), p + Vector3.UP * 0.55, dark)
			for q in [0.0, PI]: _words("B%d" % (int(x / 12.0) + 3), 0.42, p + Vector3(0, 2.1, 0.36 * (1 if q == 0.0 else -1)), q, Color(0.9, 0.92, 0.95))
		for x in range(-4, 5): box(Vector3(0.14, 0.06, half.y * 0.8), Vector3(x * 6.6, H - 0.12, s * half.y * 0.5), tube)
		if s < 0: _words("تجمّع أكتوبر", 1.1, Vector3(0, 2.6, s * (half.y - 0.03)), PI if s > 0 else 0.0, Color("f5f6f3"))
	for x in range(-4, 5): box(Vector3(0.3, 0.35, half.y * 2), Vector3(x * 6.6 + 3.3, H - 0.17, 0), dark)
	_board(-half.x + 0.9, 0, PI / 2); solid(Vector3(half.x * 2, 1, half.y * 2), Vector3(0, H + 0.5, 0))
	for x in ([-15.0, 15.0] if phone else [-20.0, 0.0, 20.0]): for z in [-1.0, 1.0]: _lamp(Vector3(x, 3.5, z * half.y * 0.5), Color(0.84, 0.93, 1.0), 7.5, 20.0, false)
	if phone: _lamp(Vector3(0, 3.8, 0), Color(0.84, 0.93, 1.0), 7.5, 20.0, false)
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.02, 0.025, 0.03); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.69, 0.78, 0.88); env.ambient_light_energy = 0.95; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.glow_enabled = true; env.glow_intensity = 0.4; env.glow_bloom = 0.02; env.adjustment_enabled = true; env.adjustment_contrast = 1.1; env.adjustment_saturation = 1.12
	if not phone and Prefs.d.quality > 0: env.ssao_enabled = true; env.ssao_radius = 0.7; env.ssao_intensity = 2.2; env.ssr_enabled = true; env.ssr_max_steps = 48
	var pr := ReflectionProbe.new(); pr.size = Vector3(half.x * 2, H * 2, half.y * 2); pr.position.y = 1.6; pr.box_projection = true; pr.interior = true; pr.intensity = 0.7; pr.update_mode = ReflectionProbe.UPDATE_ONCE; add_child(pr)
# ---------- the desert ----------
var hills: FastNoiseLite
func dune(x: float, z: float) -> float:   # level in the middle, then sand that rises too steeply for a car
	var r := Vector2(x, z).length(); var a := smoothstep(30.0, 50.0, r) * (hills.get_noise_2d(x, z) * 1.3 + 0.9); var rim := smoothstep(46.0, 72.0, r) * (4.6 + 2.2 * hills.get_noise_2d(x * 0.6 + 90.0, z * 0.6)); return (a + rim * (1.0 - smoothstep(84.0, 118.0, r)) - 0.6 * smoothstep(100.0, 118.0, r)) * maxf(smoothstep(8.0, 14.0, absf(z - 36.0)), smoothstep(-48.0, -66.0, x))   # a level way through for the strip
func _desert() -> void:
	hills = FastNoiseLite.new(); hills.seed = 9; hills.frequency = 0.028; var step := 3.0; var n := 80; var h := []
	for i in n + 1:
		var row := PackedVector3Array()
		for j in n + 1: var x := (i - n / 2) * step; var z := (j - n / 2) * step; row.append(Vector3(x, dune(x, z), z))
		h.append(row)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var f := PackedVector3Array()
	for i in n:
		for j in n:
			for p: Vector3 in [h[i][j], h[i + 1][j], h[i + 1][j + 1], h[i][j], h[i + 1][j + 1], h[i][j + 1]]: st.set_uv(Vector2(p.x, p.z)); st.add_vertex(p); f.append(p)
	st.index(); st.generate_normals(); st.generate_tangents(); var sand := Build.shader("res://shaders/ground.gdshader", {"alb": Build.tex("dense_sand_diff"), "nor": Build.tex("dense_sand_nor"), "arm": Build.tex("dense_sand_arm"), "noise": world.noise, "tint": Color(1.02, 0.93, 0.82)}); Build.add(self, st.commit(), sand)
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; body.set_meta("grip", 0.82); body.set_meta("kind", "sand"); var c := CollisionShape3D.new(); var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(f); c.shape = s; body.add_child(c); add_child(body)
	for i in 24: var a := TAU * i / 24.0; solid(Vector3(16.6, 26, 1), Vector3(sin(a) * 62.0, 11, cos(a) * 62.0), WALL, a)
	rock = Build.pbr("concrete_wall_008", 9.0, Color(0.86, 0.70, 0.48)); rock.emission = Color(1.0, 0.62, 0.26); rock.emission_texture = rock.albedo_texture   # Giza, seen from the desert side
	for q in [[-190.0, -430.0, 146.0, 230.0], [95.0, -560.0, 143.0, 215.0], [330.0, -600.0, 66.0, 108.0]]:
		var m := CylinderMesh.new(); m.top_radius = 0.0; m.bottom_radius = q[3] * 0.7071; m.height = q[2]; m.radial_segments = 4; m.rings = 1; m.cap_top = false; var y := Build.add(self, m, rock, Vector3(q[0], q[2] / 2 - 1.0, q[1])); y.rotation.y = PI / 4; y.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; y.visibility_range_end = 0.0
	_strings(range(10).map(func(i): return Vector3(sin(TAU * i / 10.0) * 25.0, 0, cos(TAU * i / 10.0) * 25.0)), glow(Color(1.0, 0.80, 0.50), 3.2)); for i in 10: solid(Vector3(0.2, 4.7, 0.2), Vector3(sin(TAU * i / 10.0) * 25.0, 2.35, cos(TAU * i / 10.0) * 25.0))
	var wood := Build.flat(Color(0.16, 0.085, 0.045), 0.9); var stone := Build.pbr("concrete_wall_008", 0.8, Color(0.55, 0.50, 0.44)); var ember := glow(Color(1.0, 0.30, 0.05), 5.0)
	for i in 10: var a := TAU * i / 10.0; var g := box(Vector3(0.42, 0.3, 0.32), Vector3(sin(a) * 0.95, 0.12, cos(a) * 0.95), stone); g.rotation = Vector3(0.1 * sin(i * 3.0), a, 0.1)
	for i in 5: var g := box(Vector3(0.13, 1.1, 0.13), Vector3(sin(TAU * i / 5.0) * 0.24, 0.4, cos(TAU * i / 5.0) * 0.24), wood); g.rotation = Vector3(-0.55 * cos(TAU * i / 5.0), 0, 0.55 * sin(TAU * i / 5.0))
	box(Vector3(0.7, 0.08, 0.7), Vector3(0, 0.06, 0), ember); solid(Vector3(2.0, 0.6, 2.0), Vector3(0, 0.3, 0)); add_child(_flames())
	for i in 4: var a := TAU * i / 4.0 + 0.4; var g := box(Vector3(2.0, 0.4, 0.42), Vector3(sin(a) * 3.4, 0.2, cos(a) * 3.4), wood); g.rotation.y = a; solid(Vector3(2.0, 0.42, 0.42), Vector3(sin(a) * 3.4, 0.21, cos(a) * 3.4), 1, a)
	fire = _lamp(Vector3(0, 1.5, 0), Color(1.0, 0.58, 0.26), 9.0, 19.0, false); for i in 3: _lamp(Vector3(sin(TAU * i / 3.0) * 17.0, 4.6, cos(TAU * i / 3.0) * 17.0), Color(1.0, 0.82, 0.58), 6.0, 22.0)
	_board(-22.0, 6.0, PI / 2 + 0.2)
func _flames() -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = 26 if phone else 46; p.lifetime = 0.75; p.position.y = 0.2; p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4)); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.26; m.direction = Vector3.UP; m.spread = 9.0; m.initial_velocity_min = 1.0; m.initial_velocity_max = 1.9; m.gravity = Vector3(0, 0.8, 0); m.scale_min = 0.6; m.scale_max = 1.2
	var cv := Curve.new(); cv.add_point(Vector2(0, 0.7)); cv.add_point(Vector2(0.3, 1.0)); cv.add_point(Vector2(1, 0.0)); var ct := CurveTexture.new(); ct.curve = cv; m.scale_curve = ct; var g := Gradient.new(); g.set_color(0, Color(1.0, 0.72, 0.28, 0.85)); g.set_color(1, Color(0.9, 0.12, 0.02, 0.0)); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(0.62, 0.95); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.vertex_color_use_as_albedo = true; var r := GradientTexture2D.new(); r.fill = GradientTexture2D.FILL_RADIAL; r.fill_from = Vector2(0.5, 0.5); r.fill_to = Vector2(0.5, 0.0); var rg := Gradient.new(); rg.set_color(0, Color.WHITE); rg.set_color(1, Color(1, 1, 1, 0)); r.gradient = rg; s.albedo_texture = r; q.material = s; p.draw_pass_1 = q; return p
func _process(d: float) -> void:
	if not fire: return
	t += d; fire.light_energy = (9.0 if Weather.night > 0.5 else 2.0) * (1.0 + 0.13 * sin(t * 11.0) + 0.09 * sin(t * 23.0 + 1.0))
