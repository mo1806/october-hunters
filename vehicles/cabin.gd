class_name Cabin extends Node3D
# The inside of a car: dashboard, live dials, turning steering wheel, seats, doors, console, mirror. Built to the size of each car.
# Car space: nose to -z. S = hip point of the front seats (x is taken as half the distance between them).
var wheel: Node3D
var lever: Node3D
var needles := []
var dials: SubViewport
var dial_mat: StandardMaterial3D
var gauge: Gauge
var sides: Array = []           # the two outside mirrors, only for the person inside
var glass: MeshInstance3D
static var mirrors := true
static var mat := {}
static var soft_cache := {}
const TRIM := {"evo9": Color(0.028, 0.028, 0.031), "lancermid": Color(0.026, 0.026, 0.03), "e36": Color(0.035, 0.033, 0.032), "w124": Color(0.115, 0.075, 0.045), "logan": Color(0.07, 0.072, 0.077), "nexia": Color(0.085, 0.085, 0.09), "corolla80": Color(0.10, 0.062, 0.040), "lada2107b": Color(0.045, 0.036, 0.030), "vaz2104": Color(0.05, 0.045, 0.04)}
const SEAT := {"evo9": Color(0.035, 0.035, 0.04), "lancermid": Color(0.10, 0.010, 0.012), "e36": Color(0.04, 0.04, 0.042), "w124": Color(0.24, 0.155, 0.085), "logan": Color(0.10, 0.11, 0.14), "nexia": Color(0.13, 0.13, 0.145), "corolla80": Color(0.18, 0.11, 0.065), "lada2107b": Color(0.13, 0.065, 0.035), "vaz2104": Color(0.055, 0.055, 0.06)}

static func stuff(c: Color, rough: float, grain: float, tile: float) -> StandardMaterial3D:
	var k := [c, rough, grain, tile]
	if mat.has(k): return mat[k]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic_specular = 0.32; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if grain > 0:
		if not mat.has("grain"):
			var f := FastNoiseLite.new(); f.noise_type = FastNoiseLite.TYPE_CELLULAR; f.frequency = 0.09; var t := NoiseTexture2D.new(); t.noise = f; t.seamless = true; t.width = 256; t.height = 256; t.as_normal_map = true; t.bump_strength = 5.0; t.generate_mipmaps = true; mat["grain"] = t
		m.normal_enabled = true; m.normal_texture = mat["grain"]; m.normal_scale = grain; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * tile
	mat[k] = m; return m
# box with round edges
static func soft(h: Vector3, r: float, n := 6) -> ArrayMesh:
	var key := [h.snapped(Vector3.ONE * 0.001), r, n]
	if soft_cache.has(key): return soft_cache[key]
	var b := BoxMesh.new(); b.size = h * 2; b.subdivide_width = n; b.subdivide_height = n; b.subdivide_depth = n; var a := b.get_mesh_arrays(); var v: PackedVector3Array = a[0]; var nn: PackedVector3Array = a[1]; r = minf(r, minf(h.x, minf(h.y, h.z))); var c := h - Vector3.ONE * r
	for i in v.size():
		var q := v[i] / h; q = Vector3(q.x * (1 - 0.0), q.y, q.z); var s := Vector3(signf(q.x) * pow(absf(q.x), 0.45), signf(q.y) * pow(absf(q.y), 0.45), signf(q.z) * pow(absf(q.z), 0.45)) * h   # more points near the edges
		var e := s.clamp(-c, c); var d := s - e
		if d.length() < 0.0001: v[i] = s; continue
		d = d.normalized(); v[i] = e + d * r; nn[i] = d
	a[0] = v; a[1] = nn; a[Mesh.ARRAY_TANGENT] = null; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); soft_cache[key] = o; return o
var bag := {}                   # material -> SurfaceTool
func put(m: Mesh, mt: Material, t: Transform3D) -> void:
	if not bag.has(mt): bag[mt] = SurfaceTool.new()
	(bag[mt] as SurfaceTool).append_from(m, 0, t)
func box(c: Vector3, h: Vector3, r: float, mt: Material, turn := Vector3.ZERO, n := 6) -> void: put(soft(h, r, n), mt, Transform3D(Basis.from_euler(turn), c))
static func tube(r0: float, r1: float, h: float, n := 20) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = r0; c.bottom_radius = r1; c.height = h; c.radial_segments = n; c.rings = 1; return c
func build(n: Node3D, id: String) -> void:
	var S := Car.seat_of(n, id); var W: Array = n.get_meta("wheels"); var w := minf(absf(W[0][0].x), absf(W[2][0].x)) - 0.03; var fl := 0.17; var trim := stuff(TRIM.get(id, Color(0.04, 0.04, 0.045)), 0.82, 0.35, 26.0); var dark := stuff(Color(0.014, 0.014, 0.016), 0.7, 0.2, 30.0); var cloth := stuff(SEAT.get(id, Color(0.06, 0.06, 0.07)), 0.95, 0.55, 38.0); var carpet := stuff(Color(0.018, 0.018, 0.020), 1.0, 0.9, 60.0); var chrome := stuff(Color(0.55, 0.55, 0.56), 0.22, 0.0, 1.0); chrome.metallic = 0.9; var gloss := stuff(Color(0.008, 0.008, 0.010), 0.16, 0.0, 1.0)
	var old := id in ["w124", "corolla80", "lada2107b", "vaz2104"]; var sx := S.x; var top := S.y + 0.415; var z0 := S.z
	# dashboard: one skin swept from door to door, with a hood over the dials
	var prof := [Vector2(-1.16, 0.05), Vector2(-1.02, 0.02), Vector2(-0.86, 0.005), Vector2(-0.70, 0.0), Vector2(-0.625, -0.004), Vector2(-0.595, -0.016), Vector2(-0.580, -0.040), Vector2(-0.583, -0.075), Vector2(-0.592, -0.12), Vector2(-0.602, -0.17), Vector2(-0.612, -0.215), Vector2(-0.625, -0.245), Vector2(-0.66, -0.265), Vector2(-0.76, -0.27)]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 64
	for i in N + 1:
		var x := lerpf(-w - 0.03, w + 0.03, float(i) / N); var hd := 1.0 - smoothstep(0.155, 0.215, absf(x + sx)); var ctr := 1.0 - smoothstep(0.13, 0.19, absf(x))
		for k in prof.size():
			var p: Vector2 = prof[k]; var up := smoothstep(-0.95, -0.66, p.x) * (1.0 if k < 7 else 0.0); var y := p.y + hd * 0.062 * up; var z := p.x + (hd * 0.045 if k in [4, 5, 6] else 0.0) - (hd * 0.030 if k in [7, 8, 9] else 0.0) + ctr * 0.025 * (1.0 if k > 6 and k < 12 else 0.0)
			st.set_uv(Vector2(x, k * 0.05)); st.add_vertex(Vector3(x, top + y, z0 + z))
	for i in N:
		for k in prof.size() - 1: var a := i * prof.size() + k; var b := a + prof.size(); st.add_index(a); st.add_index(b); st.add_index(a + 1); st.add_index(b); st.add_index(b + 1); st.add_index(a + 1)
	st.generate_normals(); put(st.commit(), trim, Transform3D())
	# dials
	dial_mat = StandardMaterial3D.new(); dial_mat.albedo_color = Color(0.01, 0.01, 0.012); dial_mat.roughness = 0.25; dial_mat.emission_enabled = false; var q := QuadMesh.new(); q.size = Vector2(0.33, 0.128); var qm := MeshInstance3D.new(); qm.mesh = q; qm.material_override = dial_mat; qm.position = Vector3(-sx, top - 0.032, z0 - 0.600); qm.rotation.x = -0.24; qm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(qm)
	# middle: vents, radio, knobs
	var f := z0 - 0.553
	for x in [-w + 0.09, -0.066, 0.066, w - 0.09]:
		var zz := f - (0.026 if absf(x) > 0.2 else 0.0); box(Vector3(x, top - 0.072, zz), Vector3(0.060, 0.030, 0.008), 0.007, dark, Vector3.ZERO, 3)
		for k in 4: box(Vector3(x, top - 0.090 + k * 0.012, zz + 0.008), Vector3(0.053, 0.0022, 0.005), 0.002, gloss, Vector3(0.5, 0, 0), 1)
	box(Vector3(0, top - 0.140, f - 0.010), Vector3(0.095, 0.027, 0.008), 0.004, gloss, Vector3.ZERO, 3); var lit := stuff(Color(0.01, 0.02, 0.02), 0.3, 0.0, 1.0); lit.emission_enabled = true; lit.emission = Color(0.9, 0.35, 0.05) if old else Color(0.1, 0.6, 0.8); lit.emission_energy_multiplier = 0.8; box(Vector3(0.01, top - 0.134, f - 0.001), Vector3(0.050, 0.010, 0.002), 0.001, lit, Vector3.ZERO, 1)
	for x in [-0.078, 0.078]: put(tube(0.011, 0.013, 0.018), chrome, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, top - 0.140, f + 0.004)))
	for x in [-0.062, 0.0, 0.062]: put(tube(0.017, 0.020, 0.022), dark, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, top - 0.198, f - 0.014))); box(Vector3(x, top - 0.190, f - 0.002), Vector3(0.0015, 0.007, 0.001), 0.001, chrome, Vector3.ZERO, 1)
	box(Vector3(sx, top - 0.165, f - 0.040), Vector3(0.19, 0.052, 0.010), 0.008, trim); box(Vector3(sx, top - 0.128, f - 0.028), Vector3(0.028, 0.006, 0.004), 0.003, dark, Vector3.ZERO, 2)   # glove box
	if old: box(Vector3(sx - 0.02, top - 0.088, f - 0.034), Vector3(0.20, 0.012, 0.005), 0.004, stuff(Color(0.10, 0.035, 0.012), 0.25, 0.0, 1.0))
	# tunnel, console, lever, handbrake
	box(Vector3(0, fl + 0.10, z0 - 0.15), Vector3(0.115, 0.115, 0.75), 0.05, carpet); box(Vector3(0, fl + 0.215, z0 - 0.33), Vector3(0.085, 0.022, 0.30), 0.02, trim)
	lever = Node3D.new(); lever.position = Vector3(0, fl + 0.235, z0 - 0.36); add_child(lever); put(tube(0.028, 0.050, 0.05), dark, Transform3D(Basis(), lever.position + Vector3(0, 0.02, 0)))
	for a in [[tube(0.006, 0.007, 0.15), chrome, 0.09], [soft(Vector3(0.021, 0.027, 0.021), 0.018), dark, 0.175]]: var m := MeshInstance3D.new(); m.mesh = a[0]; m.material_override = a[1]; m.position.y = a[2]; lever.add_child(m)
	box(Vector3(0.045, fl + 0.265, z0 + 0.02), Vector3(0.013, 0.013, 0.12), 0.012, dark, Vector3(0.22, 0, 0))
	# floor and pedals
	box(Vector3(0, fl - 0.02, z0 + 0.10), Vector3(w, 0.02, 1.15), 0.01, carpet); box(Vector3(0, fl + 0.25, z0 - 1.02), Vector3(w, 0.28, 0.02), 0.01, carpet, Vector3(-0.35, 0, 0))
	for p in [[-sx - 0.13, 0.036], [-sx - 0.01, 0.040], [-sx + 0.11, 0.022]]: box(Vector3(p[0], fl + 0.13, z0 - 0.84), Vector3(p[1], 0.040 if p[1] > 0.03 else 0.070, 0.008), 0.006, dark, Vector3(-0.6, 0, 0), 2)
	# seats
	for x in [-sx, sx]:
		box(Vector3(x, S.y - 0.135, z0 - 0.10), Vector3(0.235, 0.075, 0.27), 0.06, cloth, Vector3(0.10, 0, 0))
		for e in [-1.0, 1.0]: box(Vector3(x + e * 0.205, S.y - 0.095, z0 - 0.11), Vector3(0.045, 0.065, 0.25), 0.042, trim, Vector3(0.10, 0, 0)); box(Vector3(x + e * 0.205, S.y + 0.22, z0 + 0.215), Vector3(0.045, 0.24, 0.080), 0.042, trim, Vector3(0.30, 0, 0))
		box(Vector3(x, S.y + 0.215, z0 + 0.250), Vector3(0.21, 0.30, 0.060), 0.055, cloth, Vector3(0.30, 0, 0)); box(Vector3(x, S.y + 0.645, z0 + 0.365), Vector3(0.125, 0.085, 0.045), 0.04, cloth, Vector3(0.22, 0, 0))
		for e in [-0.05, 0.05]: put(tube(0.006, 0.006, 0.12, 8), chrome, Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(x + e, S.y + 0.545, z0 + 0.35)))
	box(Vector3(0, S.y - 0.12, z0 + 0.86), Vector3(w - 0.06, 0.09, 0.26), 0.07, cloth); box(Vector3(0, S.y + 0.17, z0 + 1.13), Vector3(w - 0.06, 0.28, 0.07), 0.06, cloth, Vector3(0.30, 0, 0))
	# doors
	for e in [-1.0, 1.0]:
		var x: float = e * (w + 0.005); box(Vector3(x, S.y + 0.06, z0 + 0.12), Vector3(0.022, 0.325, 0.98), 0.02, trim); box(Vector3(x - e * 0.022, S.y + 0.10, z0 - 0.12), Vector3(0.012, 0.115, 0.40), 0.012, cloth); box(Vector3(x - e * 0.045, S.y + 0.02, z0 - 0.10), Vector3(0.034, 0.024, 0.21), 0.022, trim)
		put(tube(0.075, 0.075, 0.012, 28), dark, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - e * 0.024, S.y - 0.14, z0 - 0.50))); box(Vector3(x - e * 0.030, S.y + 0.215, z0 - 0.22), Vector3(0.006, 0.012, 0.045), 0.005, chrome, Vector3.ZERO, 2)
		put(tube(0.012, 0.012, 0.03, 12), chrome, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - e * 0.035, S.y - 0.02, z0 - 0.30)))
	box(Vector3(0, S.y + 0.755, z0 - 0.60), Vector3(0.115, 0.032, 0.012), 0.012, dark, Vector3(0.10, -0.22, 0)); put(tube(0.006, 0.006, 0.07, 8), dark, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, S.y + 0.80, z0 - 0.625))); var mq := QuadMesh.new(); mq.size = Vector2(0.205, 0.045); var mir := stuff(Color(0.75, 0.78, 0.80), 0.03, 0.0, 1.0); mir.metallic = 1.0; glass = MeshInstance3D.new(); glass.mesh = mq; glass.material_override = mir; glass.transform = Transform3D(Basis.from_euler(Vector3(0.10, -0.22, 0)), Vector3(-0.0028, S.y + 0.755, z0 - 0.5865)); glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; glass.visibility_range_end = 12.0; add_child(glass)
	var am := ArrayMesh.new()
	for m in bag: (bag[m] as SurfaceTool).set_material(m); (bag[m] as SurfaceTool).commit(am)
	bag.clear(); var body := MeshInstance3D.new(); body.mesh = am; body.visibility_range_end = 45.0; body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(body)
	# steering wheel
	wheel = Node3D.new(); wheel.position = Vector3(-sx, S.y + 0.30, z0 - 0.47); wheel.rotation.x = -0.36; add_child(wheel); var t := TorusMesh.new(); t.inner_radius = 0.170 if not old else 0.178; t.outer_radius = 0.200 if not old else 0.198; t.rings = 40; t.ring_segments = 12; var ws := Node3D.new(); ws.name = "Spin"; wheel.add_child(ws)
	var add := func(m: Mesh, mt: Material, tr: Transform3D) -> void: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; i.transform = tr; i.visibility_range_end = 30.0; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; ws.add_child(i)
	add.call(t, dark, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)); add.call(soft(Vector3(0.062, 0.050, 0.020), 0.018), trim if not old else dark, Transform3D(Basis(), Vector3(0, -0.005, -0.012)))
	for a in ([0.12, PI - 0.12, -PI / 2] if not old else [0.0, PI]): add.call(soft(Vector3(0.066, 0.014 if not old else 0.020, 0.007), 0.006), dark if not old else chrome, Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 0.115, sin(a) * 0.115, -0.010)))
	add.call(tube(0.013, 0.013, 0.004), chrome, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0.009))); var col := MeshInstance3D.new(); col.mesh = tube(0.030, 0.040, 0.22); col.material_override = dark; col.rotation.x = PI / 2; col.position.z = -0.12; wheel.add_child(col)
func live(on: bool, car: Car) -> void:   # the dials are drawn only for the person looking at them
	if on == (dials != null): return
	if not on:
		dials.queue_free(); dials = null; gauge = null; dial_mat.emission_enabled = false; glass.material_override = plain
		for q in sides: q.queue_free()
		sides.clear(); return
	plain = glass.material_override
	if Rear.now and Rear.now.car == car:
		glass.material_override = _show(-1.0, 1.0)
		for z in [-1.0, 1.0]:   # each shows its own side of the road behind, on the mirror the car already has
			var g := door_mirror(car.body, car.id, car.size, z)
			if not g: continue
			var f := MeshInstance3D.new(); f.mesh = g; f.position.z = 0.004; f.material_override = _show(-0.42, 1.0 if z < 0 else 0.42); add_child(f); sides.append(f)
	dials = SubViewport.new(); dials.size = Vector2i(1024, 398); dials.disable_3d = true; dials.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(dials); gauge = Gauge.new(); gauge.car = car; gauge.size = Vector2(1024, 398); dials.add_child(gauge)
	dial_mat.emission_enabled = true; dial_mat.emission_texture = dials.get_texture(); dial_mat.emission_energy_multiplier = 1.5; dial_mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD; dial_mat.emission = Color.BLACK
var plain: Material
static var found := {}
static var glass_of := {}
const NO_GLASS := {"swift": [Vector3(0.895, 0.988, -0.462), Vector2(0.098, 0.060)]}
static func _fill(p: PackedVector3Array, mid: Vector3) -> PackedVector3Array:   # a plate as wide as the frame around it
	var flat := PackedVector2Array(); var o := PackedVector3Array()
	for x in p: flat.append(Vector2(x.x, x.y))
	var hull := Geometry2D.convex_hull(flat); var rim: Array[Vector3] = []
	for h in hull:
		for x in p:
			if Vector2(x.x, x.y).is_equal_approx(h): rim.append(mid + (x - mid) * 0.95); break
	for i in rim.size() - 1: o.append_array([mid, rim[i], rim[i + 1]])
	return o
static func _root(home: Dictionary, k: Vector3i) -> Vector3i:
	while home[k] != k: k = home[k]
	return k
# The glass of the car's own mirror, cut out of its body so that it has the right shape; a plain plate when the model has none.
static func door_mirror(body: Node3D, id: String, size: Vector3, side: float) -> Mesh:
	var key := "%s%d" % [id, int(side)]
	if found.has(key): return found[key]
	var seat := Car.seat_of(body, id); var best := PackedVector3Array(); var top := -INF
	for m in body.get_children():
		if not (m is MeshInstance3D) or not m.mesh: continue
		var at: Transform3D = m.transform
		for i in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(i); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			var tris := []; var home := {}   # corner -> the piece it belongs to
			for t in range(0, ix.size() - 2, 3):
				var p := at * v[ix[t]]
				if p.x * side < size.x * 0.36 or p.y < size.y * 0.50 or p.y > size.y * 0.86 or p.z < seat.z - 1.3 or p.z > seat.z - 0.1: continue
				var q := at * v[ix[t + 1]]; var r := at * v[ix[t + 2]]; var n := (q - p).cross(r - p)
				if n.length() > 2e-9 and absf(n.z) > n.length() * 0.80: tris.append([p, q, r, n * signf(n.z)])
			for t in tris:
				var root: Variant = null
				for c in 3:
					var k := Vector3i((t[c] * 2000.0).round())
					if not home.has(k): home[k] = k
					var h := _root(home, k)
					if root == null: root = h
					else: home[h] = root
			var pieces := {}
			for t in tris:
				var k := _root(home, Vector3i((t[0] * 2000.0).round()))
				if not pieces.has(k): pieces[k] = {"n": Vector3.ZERO, "p": PackedVector3Array()}
				pieces[k].n += t[3] * 0.5; pieces[k].p.append_array([t[0], t[1], t[2]])
			for g: Dictionary in pieces.values():   # the glass is one flat piece, the size of a hand, with free air beside it
				var area: float = g.n.length()
				if area < 0.004 or area > 0.05: continue
				var d: Vector3 = g.n / area; var mid := Vector3.ZERO; var box_ := AABB(g.p[0], Vector3.ZERO); var bent := 0.0
				for p in g.p: mid += p / g.p.size(); box_ = box_.expand(p)
				for p in g.p: bent = maxf(bent, absf(d.dot(p - mid)))
				if bent > 0.012 or box_.size.x < 0.08 or box_.size.x > 0.34 or box_.size.y < 0.045 or box_.size.y > 0.28: continue
				var ring: bool = area < box_.size.x * box_.size.y * 0.35 and box_.size.x > 0.18 and box_.size.y > 0.12   # only the frame: the model has no glass in it
				if not ring and area < box_.size.x * box_.size.y * 0.55: continue
				var score: float = mid.z * 2.0 + mid.x * side + area * 5.0
				if score > top: top = score; best = _fill(g.p, mid) if ring else g.p
	if NO_GLASS.has(id):   # an open shell: an oval plate inside it
		var o: Array = NO_GLASS[id]; best = PackedVector3Array(); var mid := Vector3(o[0].x * side, o[0].y, o[0].z)
		var edge := func(q: int) -> Vector3: var x: float = cos(TAU * q / 24) * o[1].x; return mid + Vector3(x, sin(TAU * q / 24) * o[1].y, x * side * 0.36)   # turned to the driver
		for q in 24: best.append_array([mid, edge.call(q), edge.call(q + 1)])
	var b := AABB()
	if best.size():
		b = AABB(best[0], Vector3.ZERO)
		for p in best: b = b.expand(p)
	glass_of[key] = b.size
	if best.is_empty(): return null   # no flat glass on this model: leave its body alone
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in best: st.set_uv(Vector2((p.x - b.position.x) / b.size.x, 1.0 - (p.y - b.position.y) / b.size.y)); st.add_vertex(p)
	found[key] = st.commit(); return found[key]
func _show(k: float, o: float) -> StandardMaterial3D:
	var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.albedo_color = Color(0.80, 0.82, 0.84); mm.albedo_texture = Rear.now.get_texture(); mm.uv1_scale.x = k; mm.uv1_offset.x = o; mm.cull_mode = BaseMaterial3D.CULL_DISABLED; return mm
func turn(a: float) -> void: if wheel: wheel.get_child(0).rotation.z = a
class Gauge extends Control:
	var car: Car
	var font: Font = load("res://assets/fonts/Cairo.ttf")
	func _process(_d: float) -> void: queue_redraw()
	func dial(o: Vector2, R: float, x: float, marks: int, step: int, red: float, name_: String) -> void:
		var a0 := deg_to_rad(140); var a1 := deg_to_rad(400); draw_circle(o, R, Color(0.012, 0.013, 0.016)); draw_arc(o, R, 0, TAU, 64, Color(0.35, 0.36, 0.38), 4, true)
		if red < 1: draw_arc(o, R * 0.90, lerpf(a0, a1, red), a1, 16, Color(0.8, 0.05, 0.03), 9, true)
		for i in marks * 2 + 1:
			var a := lerpf(a0, a1, i / (marks * 2.0)); var v := Vector2.from_angle(a); draw_line(o + v * R * 0.94, o + v * R * (0.82 if i % 2 == 0 else 0.88), Color(0.9, 0.92, 0.95), 5 if i % 2 == 0 else 2.5, true)
			if i % 2 == 0: draw_string(font, o + v * R * 0.66 + Vector2(-40, 11), str(i / 2 * step), HORIZONTAL_ALIGNMENT_CENTER, 80, 28, Color(0.9, 0.92, 0.95))
		draw_string(font, o + Vector2(-60, R * 0.50), name_, HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color(0.6, 0.62, 0.66)); var n := Vector2.from_angle(lerpf(a0, a1, clampf(x, 0, 1.02))); draw_line(o - n * R * 0.16, o + n * R * 0.84, Color(1.0, 0.22, 0.06), 8, true); draw_circle(o, 19, Color(0.05, 0.05, 0.055))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.004, 0.004, 0.005)); var c := car; dial(Vector2(250, 200), 182, c.rpm / 9000.0, 9, 1, c.spec.redline / 9000.0, "x1000"); dial(Vector2(774, 200), 182, absf(c.speed) * 3.6 / 280.0, 14, 20, 2.0, "km/h")
		draw_string(font, Vector2(452, 230), "R" if c.gear < 0 else str(c.gear), HORIZONTAL_ALIGNMENT_CENTER, 120, 96, Color(1, 0.7, 0.25)); draw_rect(Rect2(462, 300, 100, 12), Color(0.12, 0.12, 0.13)); draw_rect(Rect2(462, 300, 100 * clampf(c.nitro, 0, 1), 12), Color(0.2, 0.65, 1.0))
		if c.health < 0.55: draw_circle(Vector2(512, 100), 15, Color(1, 0.45, 0.05))
