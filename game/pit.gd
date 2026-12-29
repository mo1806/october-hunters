class_name Pit extends Node3D
# Realistic races only: the barrier opens before a real petrol station, a wide road bends through its forecourt and back. A broken car is mended
# while it drives under the workshop roof, without stopping. In other races the barrier stays closed and none of this exists.
# s = metres along the whole road, off = metres to the left of the race lane.
const SITES := [
	{"s": 6875.0, "off": -27.2, "ramp": 110.0, "name": "موبيل", "col": "#a9a9a6", "band": "#c8141c", "ink": "#0a1c6b", "stream": 7},
	{"s": 9340.5, "off": -25.0, "ramp": 110.0, "name": "تشيل أوت", "col": "#1f2a36", "band": "#e2571e", "ink": "#f6b21b", "stream": 2},
	{"s": 13440.0, "off": -34.5, "ramp": 130.0, "name": "تشيل أوت", "col": "#1f2a36", "band": "#e2571e", "ink": "#f6b21b", "stream": 13}]
const BAY := 20.0               # half the length of the straight part
const HALF := 4.6               # half the width of the way
const EDGE := -3.26             # where the way starts: its right side is the main barrier
const RAIL := 7.86
const Y := 0.122
static func ends(q: Dictionary) -> float: return q.ramp + BAY       # from the middle to either end
static func path(q: Dictionary, s: float) -> float:
	var d := absf(s - q.s)
	return lerpf(EDGE, q.off, (1.0 - cos(PI * clampf((ends(q) - d) / q.ramp, 0.0, 1.0))) * 0.5)
static func half(q: Dictionary, s: float) -> float:   # half the width across the road, wider where the way slants
	var g := path(q, s + 0.5) - path(q, s - 0.5); return HALF * sqrt(1.0 + g * g)
static func split(q: Dictionary) -> float:   # metres from the middle to where the main barrier stands again
	var d := ends(q)
	while path(q, q.s + d) + half(q, q.s + d) > -9.9: d -= 0.5
	return d
static func gate(s: float) -> bool:   # does this bit of the right barrier open
	for q: Dictionary in SITES:
		var d := absf(s - q.s)
		if d > ends(q) + 6.0: continue
		return d < snappedf(ends(q), 6.0) - 3.0 and d > split(q) - 3.0  # include the half-length of the six-metre barrier collider
	return false
static func on(s: float, off: float) -> bool:   # is this place on the way, with room for a stroll
	for q: Dictionary in SITES:
		if absf(s - q.s) < ends(q) and off < -9.0 and absf(off - path(q, s)) < HALF + 1.4: return true
	return false
static func clear(s: float, before := 0.0) -> float:   # moves things that stand beside the road out of the way of the opening
	for q: Dictionary in SITES:
		if s > q.s - ends(q) - 20.0 and s - before < q.s + ends(q) + 20.0: return q.s + ends(q) + 25.0 + before
	return s
var race: Race
var open: Array[Dictionary] = []
var told := {}
var cut := {}                  # service road -> its share of the traffic before we closed it
var beat := 0
func _ready() -> void:
	for q: Dictionary in SITES:
		if q.s - ends(q) > race.START + 150.0 and q.s + ends(q) < race.FINISH - 150.0: open.append(q)
	for q in open:
		_road(q); _walls(q); _shed(q); _signs(q)
		if q.stream < race.traffic.share.size(): cut[q.stream] = race.traffic.share[q.stream]; race.traffic.share[q.stream] = 0.0   # the service road is cut here
	_doors(true)
func _exit_tree() -> void:
	_doors(false)
	if is_instance_valid(race.traffic): for k in cut: race.traffic.share[k] = cut[k]
func _doors(way: bool) -> void:   # pieces of the road come and go, so this is looked at again and again
	for n in get_tree().get_nodes_in_group("pit_gate"):
		var mine := false
		for q in open: mine = mine or absf(n.get_meta("s") - q.s) < 260.0
		var shut := not (way and mine)
		if n is StaticBody3D: n.collision_layer = 1 if shut else 0
		elif n.visible != shut: n.visible = shut
func inside(r: Racer) -> bool:
	for q in open:
		if absf(r.s - q.s) < ends(q) and absf(r.off - path(q, r.s)) < HALF + 0.8: return true
	return false
func ahead(s: float, far: float) -> Dictionary:   # the next opening, or the one we are in
	for q in open:
		if s > q.s - ends(q) - far and s < q.s + ends(q): return q
	return {}
func _physics_process(_d: float) -> void:
	beat += 1
	if beat % 15 == 0: _doors(true)
	if race.state != "go": return
	for r in race.racers:
		if not r.local or r.time > 0: continue
		var c := r.car
		for q in open:
			if absf(r.s - q.s) < 9.0 and absf(r.off - q.off) < HALF + 0.5:
				if c.health < 0.995 or c.dents.size() or r.fx.has("flat"):
					c.repair(); r.fx.erase("flat")
					if race.huds.has(r): race.say(r, "العربية اتصلّحت", Color(0.5, 1, 0.6), 2.2); race.snd("pick", r)
			elif r.human and c.health < 0.6 and not told.has([r, q.s]) and r.s > q.s - ends(q) - 900.0 and r.s < q.s - ends(q) - 150.0:
				told[[r, q.s]] = true; race.say(r, "صيانة في بنزينة %s بعد %d م على اليمين" % [q.name, snappedi(int(q.s - ends(q) - r.s), 50)], Color(1, 0.85, 0.4), 3.0)
# ---------- building ----------
func _asphalt() -> Material:
	return Build.shader("res://shaders/road.gdshader", {"alb": Build.tex("asphalt_pit_lane_diff"), "nor": Build.tex("asphalt_pit_lane_nor"), "arm": Build.tex("asphalt_pit_lane_arm"), "macro": Build.tex("aerial_asphalt_01_diff"), "noise": race.world.noise, "half_width": 90000.0, "lanes": 90000, "painted": 0.0})
func _st() -> SurfaceTool:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st
func _show(st: SurfaceTool, m: Material, shadow := true) -> void:
	st.generate_tangents(); var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; n.visibility_range_end = 900.0; add_child(n)
	if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _p(s: float, off: float, y: float) -> Vector3: var v := race.lane.at(s, off); v.y += y - 0.10; return v
func _strip(st: SurfaceTool, q: Dictionary, s0: float, s1: float, left: Callable, right: Callable, y: float, faces: Variant = null) -> void:
	var s := s0
	while s < s1 - 0.01:
		var e := minf(s + 2.0, s1); var a := _p(s, left.call(s), y); var b := _p(s, right.call(s), y); var c := _p(e, right.call(e), y); var d := _p(e, left.call(e), y)
		Build.quad(st, a, d, c, b, Vector2(a.x, a.z), Vector2(d.x, d.z), Vector2(c.x, c.z), Vector2(b.x, b.z))
		if faces != null: faces.append_array([a, d, c, a, c, b])
		s = e
func _road(q: Dictionary) -> void:
	var L := ends(q); var m := split(q); var st := _st(); var f := []
	var left := func(s: float) -> float: return -7.3 if absf(s - q.s) > m else path(q, s) + half(q, s)
	var right := func(s: float) -> float: return minf(-7.3, path(q, s) - half(q, s))
	for w in [[q.s - L, q.s - m - 0.01], [q.s - m, q.s + m], [q.s + m + 0.01, q.s + L]]: _strip(st, q, w[0], w[1], left, right, Y, f)
	_show(st, _asphalt(), false)
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.set_meta("grip", 1.0); b.set_meta("kind", "road"); var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(PackedVector3Array(f)); var c := CollisionShape3D.new(); c.shape = sh; b.add_child(c); add_child(b)
	st = _st()   # painted edges, and arrows pointing in
	for k in [1.0, -1.0]: _strip(st, q, q.s - m, q.s + m, func(s: float) -> float: return path(q, s) + k * (HALF - 0.45) + 0.07, func(s: float) -> float: return path(q, s) + k * (HALF - 0.45) - 0.07, Y + 0.012)
	for a: float in [q.s - m + 4.0, q.s - m + 26.0, q.s - 14.0]:
		_strip(st, q, a, a + 3.0, func(s: float) -> float: return path(q, s) + 0.12, func(s: float) -> float: return path(q, s) - 0.12, Y + 0.012)
		_strip(st, q, a + 3.0, a + 5.0, func(s: float) -> float: return path(q, s) + (a + 5.0 - s) * 0.35, func(s: float) -> float: return path(q, s) - (a + 5.0 - s) * 0.35, Y + 0.012)
	_show(st, Build.flat(Color(0.78, 0.78, 0.74), 0.7), false)
func _walls(q: Dictionary) -> void:
	var L := ends(q); var m := split(q); var st := _st(); var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.set_meta("grip", 0.6); b.set_meta("kind", "rail"); b.physics_material_override = PhysicsMaterial.new(); b.physics_material_override.friction = 0.06; b.physics_material_override.bounce = 0.05; add_child(b)
	var prof := [Vector2(0, 0), Vector2(0.03, 0.08), Vector2(0.17, 0.30), Vector2(0.22, 0.86), Vector2(0.38, 0.86), Vector2(0.43, 0.30), Vector2(0.57, 0.08), Vector2(0.60, 0)]
	for side in [-1.0, 1.0]:
		var reach := L + 3.0 if side < 0 else m; var s: float = q.s - reach
		while s < q.s + reach - 0.01:
			var e := minf(s + 2.0, q.s + reach); var o0: float = path(q, s) + half(q, s) * side; var o1: float = path(q, e) + half(q, e) * side; var v := 0.0
			for i in prof.size() - 1:
				var g: Vector2 = prof[i]; var h: Vector2 = prof[i + 1]; var l := g.distance_to(h); var y0 := Y - 0.03
				var p := [_p(s, o0 + g.x * side, y0 + g.y), _p(s, o0 + h.x * side, y0 + h.y), _p(e, o1 + h.x * side, y0 + h.y), _p(e, o1 + g.x * side, y0 + g.y)]; var uv := [Vector2(s, v), Vector2(s, v + l), Vector2(e, v + l), Vector2(e, v)]; v += l
				if side > 0: Build.quad(st, p[0], p[1], p[2], p[3], uv[0], uv[1], uv[2], uv[3])
				else: Build.quad(st, p[3], p[2], p[1], p[0], uv[3], uv[2], uv[1], uv[0])
			var thick := 2.0 if side < 0 else 0.6; var a := _p(s, o0 + thick * 0.5 * side, 0.1); var c := _p(e, o1 + thick * 0.5 * side, 0.1); var d := c - a
			var box := BoxShape3D.new(); box.size = Vector3(thick, 14.0, d.length() + 0.3); var cs := CollisionShape3D.new(); cs.shape = box; cs.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), (a + c) * 0.5 + Vector3.UP * 6.6); b.add_child(cs)
			s = e
	var cm := Build.pbr("concrete_wall_008", 1.7, Color(1.0, 0.98, 0.94)); _show(st, cm)
	for k in [-1.0, 1.0]:   # rounded cushion where the main barrier begins again
		var t := race.lane.frame(q.s + k * (m + 0.6), -8.9); var y := StandardMaterial3D.new(); y.albedo_color = Color(0.42, 0.24, 0.01); y.roughness = 0.9; y.metallic_specular = 0.1
		var cy := CylinderMesh.new(); cy.top_radius = 1.0; cy.bottom_radius = 1.0; cy.height = 1.05; var n := MeshInstance3D.new(); n.mesh = cy; n.material_override = y; add_child(n); n.global_transform = t; n.position.y += 0.52
		var band := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 1.015; bm.bottom_radius = 1.015; bm.height = 0.26; band.mesh = bm; band.material_override = Build.flat(Color(0.03, 0.03, 0.03), 0.6); n.add_child(band)
		var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 1.0; sh.height = 6.0; cs.shape = sh; cs.transform = Transform3D(Basis.IDENTITY, t.origin + Vector3.UP * 3.0); b.add_child(cs)
func _shed(q: Dictionary) -> void:
	var g := Node3D.new(); add_child(g); g.global_transform = race.lane.frame(q.s, q.off); var body := Build.flat(Color(q.col), 0.85); var band := Build.flat(Color(q.band).darkened(0.25), 0.85); var grey := Build.flat(Color(0.55, 0.56, 0.58), 0.45, 0.3)
	for z in [-7.0, 0.0, 7.0]:
		for x in [-5.6, 5.6]: Build.box(g, Vector3(0.35, 5.2, 0.35), Vector3(x, 2.6, z), grey)
	Build.box(g, Vector3(12.4, 0.8, 17.0), Vector3(0, 5.5, 0), body); Build.box(g, Vector3(12.5, 0.22, 17.1), Vector3(0, 5.2, 0), band)
	var glow := Build.flat(Color(0.95, 0.97, 1.0), 0.5); glow.emission_enabled = true; glow.emission = Color(0.95, 0.97, 1.0); glow.emission_energy_multiplier = 2.5
	for x in [-3.0, 3.0]: Build.box(g, Vector3(0.3, 0.06, 14.0), Vector3(x, 5.06, 0), glow)
	for k in [1.0, -1.0]: _word(g, "صيانة   %s" % q.name, 0.85, Vector3(0, 5.6, 8.56 * k), Color(q.ink), 0.0 if k > 0 else PI)
	if Weather.night > 0:   # two lamps on the bends, behind the outer barrier
		for k in [-62.0, 62.0]:
			var f := race.lane.frame(q.s + k, path(q, q.s + k) - half(q, q.s + k) - 1.2); var e := Node3D.new(); add_child(e); e.global_transform = f; Build.box(e, Vector3(0.16, 9.0, 0.16), Vector3(0, 4.5, 0), grey); Build.box(e, Vector3(1.6, 0.1, 0.3), Vector3(0.8, 9.0, 0), grey)
			var z := SpotLight3D.new(); z.light_cull_mask = Weather.OUT; z.light_color = Color(1.0, 0.82, 0.60); z.light_energy = 70.0; z.spot_range = 30.0; z.spot_angle = 70.0; z.spot_attenuation = 1.1; z.spot_angle_attenuation = 0.7; z.position = Vector3(1.5, 8.9, 0); z.rotation.x = -PI / 2; z.distance_fade_enabled = true; z.distance_fade_begin = 120.0; z.distance_fade_length = 40.0; e.add_child(z)
	if Weather.night > 0: var l := OmniLight3D.new(); l.light_energy = 3.0; l.omni_range = 14.0; l.position = Vector3(0, 4.4, 0); g.add_child(l)
func _word(g: Node3D, s: String, size: float, at: Vector3, c: Color, turn := 0.0) -> void:
	var l := Label3D.new(); l.text = s; l.font = race.world.font; l.font_size = 128; l.pixel_size = size / 128.0; l.outline_size = 0; l.modulate = c; l.double_sided = false; l.position = at; l.rotation.y = turn; l.visibility_range_end = maxf(120.0, size * 420.0); g.add_child(l)
func _signs(q: Dictionary) -> void:
	var blue := Build.flat(Color(0.006, 0.03, 0.20), 0.95); blue.metallic_specular = 0.08; var white := Build.flat(Color(0.8, 0.8, 0.8), 0.6); var grey := Build.flat(Color(0.42, 0.44, 0.46), 0.5)
	for a in [[500.0, "صيانة وبنزين\n٥٠٠ م"], [250.0, "صيانة وبنزين\n٢٥٠ م"], [2.0, "صيانة"]]:
		var s: float = q.s - ends(q) - a[0]
		if s < race.START + 20.0: continue
		var g := Node3D.new(); add_child(g); g.global_transform = race.lane.frame(s, -10.0); Build.box(g, Vector3(0.14, 3.6, 0.14), Vector3(0, 1.8, -0.06), grey)
		Build.box(g, Vector3(3.3, 2.1, 0.05), Vector3(0, 4.4, -0.03), white); Build.box(g, Vector3(3.14, 1.94, 0.05), Vector3(0, 4.4, 0.03), blue); _word(g, a[1], 0.62, Vector3(0, 4.4 if a[0] > 9.0 else 4.85, 0.1), Color(0.95, 0.95, 0.95))
		if a[0] < 9.0:   # an arrow up to the right
			var w := Build.flat(Color(0.8, 0.8, 0.8), 0.6); Build.box(g, Vector3(1.1, 0.16, 0.02), Vector3(-0.05, 3.95, 0.07), w).rotation.z = PI / 5
			for k in [0.0, 1.0]: Build.box(g, Vector3(0.5, 0.16, 0.02), Vector3(0.27 + 0.14 * k, 4.27 - 0.13 * k, 0.07), w).rotation.z = PI / 5 + (0.7 if k else -0.7)
