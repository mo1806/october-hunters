class_name Walkers
# People on the pavements, in front of the shops and at the stations: some stand, some stroll up and down. Baked figures drawn in
# groups; the walk is done by the card, so they cost the processor nothing.
const CELL := 190.0
static func build(w: Node3D) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 77; var L := Lane.make(Array(w.rt), 4, 0.0); var at := []   # [place, direction, metres to stroll, height]
	for q in [["paths", 0.05], ["fore", 0.055]]:   # paved triangles: along their longest edge
		var a: Array = w.W[q[0]]
		for i in range(0, a.size() - 2, 3):
			var p := [Vector2(a[i][0], a[i][1]), Vector2(a[i + 1][0], a[i + 1][1]), Vector2(a[i + 2][0], a[i + 2][1])]; var area := absf((p[1] - p[0]).cross(p[2] - p[0])) * 0.5
			if area < 2.0: continue
			var o := L.find(Vector3(p[0].x, 0, p[0].y)); var gap := absf(o.y)
			if gap < 13.0 or gap > 130.0: continue
			var e := 0; for k in 3: if p[k].distance_to(p[(k + 1) % 3]) > p[e].distance_to(p[(e + 1) % 3]): e = k
			var d: Vector2 = p[(e + 1) % 3] - p[e]; var n := mini(3, int(area / 45.0) + int(rng.randf() < fmod(area / 45.0, 1.0)))
			for k in n:
				var u := rng.randf(); var v := rng.randf()
				if u + v > 1.0: u = 1.0 - u; v = 1.0 - v
				var c: Vector2 = p[0] + (p[1] - p[0]) * u + (p[2] - p[0]) * v; at.append([Vector3(c.x, q[1], c.y), d.normalized(), minf(d.length() * 0.35, 14.0) if rng.randf() < 0.55 else 0.0])
	for q: Dictionary in w.P.places:   # by the doors
		if absf(q.off) > 130: continue
		var f := Places.frame(w, q); var n := rng.randi_range(2, 5) if q.kind != "gate" else 2
		for i in n: var o: Vector3 = f * Vector3(rng.randf_range(-0.4, 0.4) * q.w, 0.12, rng.randf_range(2.0, 5.0)); var g := f.basis.x; at.append([o, Vector2(g.x, g.z) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(4.0, minf(12.0, q.w * 0.4)) if rng.randf() < 0.4 else 0.0])
	var heaps: Array[PackedVector2Array] = []   # nobody stands inside the heaped sand under the monorail
	for q: Dictionary in w.W.strips:
		for i in range(0, q.a.size() - 1): heaps.append(PackedVector2Array([Vector2(q.a[i][0], q.a[i][1]), Vector2(q.a[i + 1][0], q.a[i + 1][1]), Vector2(q.b[i + 1][0], q.b[i + 1][1]), Vector2(q.b[i][0], q.b[i][1])]))
	at = at.filter(func(a: Array) -> bool:
		var c := Vector2(a[0].x, a[0].z)
		for h in heaps: if c.distance_squared_to(h[0]) < 1600.0 and Geometry2D.is_point_in_polygon(c, h): return false
		return true)
	if w.W.has("base"):   # nor on the way through a petrol station
		at = at.filter(func(a: Array) -> bool: var o := L.find(a[0]); return not Pit.on(o.x + w.W.base, o.y))
	at.append_array(w.W.get("visitors",[]))
	var groups := {}
	for a in at:
		var s: int = a[3] if a.size() > 3 else 0 if a[2] > 0.0 else rng.randi_range(1, 3); var k := [rng.randi() % 5, s, floori(a[0].x / CELL), floori(a[0].z / CELL)]
		if not groups.has(k): groups[k] = []
		var yaw := atan2(a[1].x, a[1].y) + (0.0 if s in [0, 9] else rng.randf() * TAU); groups[k].append([Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * rng.randf_range(0.94, 1.05)), a[0]), Color(rng.randf(), a[2], rng.randf_range(1.0, 1.45), 0)])
	for k in groups:
		var g: Array = groups[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = figure(Person.LOOKS[k[0]], k[1]); mm.instance_count = g.size(); var mid := Vector3.ZERO
		for x in g: mid += x[0].origin / g.size()
		for i in g.size(): mm.set_instance_transform(i, Transform3D(g[i][0].basis, g[i][0].origin - mid)); mm.set_instance_custom_data(i, g[i][1])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = mid; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.visibility_range_end = 150.0 + CELL * 0.4; n.lod_bias = 0.5; n.extra_cull_margin = 14.0; n.set_meta("folk", true); w.add_child(n)
	print("people on the pavements: ", at.size(), " in ", groups.size(), " groups")
static var mats := {}
static func warm() -> void:   # the figures need the tree, so they are made before the pieces, which are built elsewhere
	for who in Person.LOOKS.slice(0, 5):
		Person.still(who)
		for s in [0, 1, 2, 3, 9]: figure(who, s)
static func figure(who: String, stance: int) -> Mesh:
	var key := who + str(stance)
	if mats.has(key): return mats[key]
	var src: ArrayMesh = Person.still(who, stance); var im := ImporterMesh.new()
	for i in src.get_surface_count():
		var m: StandardMaterial3D = src.surface_get_material(i); var mk := who + "m" + str(i)
		if not mats.has(mk): mats[mk] = Build.shader("res://shaders/walker.gdshader", {"alb": m.albedo_texture, "hair": 1.0 if m.transparency else 0.0})
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i), [], {}, mats[mk])
	im.generate_lods(60.0, 60.0, []); mats[key] = im.get_mesh(); return mats[key]
