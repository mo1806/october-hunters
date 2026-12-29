class_name Colliders
# Invisible crash shapes for the corridor, made from the same data as the picture. Layer 1. Meta "grip": 1 asphalt, less on sand and grass.
const CELL := 250.0
var w: Node3D
var D: Dictionary
var cells := {}
var posts := {}
var walls := {}
var into: Node3D                # where the bodies go; the world when not set
static func build(world: Node3D) -> void:
	var c := Colliders.new(); c.w = world; c.D = world.W; c._all()
func _near(x: float, z: float, d: float) -> bool:   # is a place close enough to the race road to matter
	var p := Vector2(x, z)
	for i in range(0, w.rt.size(), 12):
		if w.rt[i].distance_squared_to(p) < d * d: return true
	return false
func body(x: float, z: float) -> StaticBody3D:
	var k := Vector2i(floori(x / CELL), floori(z / CELL))
	if not cells.has(k): cells[k] = _static(0.6, "solid")
	return cells[k]
func _static(grip: float, kind: String) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.set_meta("grip", grip); b.set_meta("kind", kind)
	var m := PhysicsMaterial.new(); m.friction = 0.5; b.physics_material_override = m; (into if into else w).add_child(b); return b
func put(sh: Shape3D, t: Transform3D) -> void:
	var b := body(t.origin.x, t.origin.z); var o := b.create_shape_owner(b); b.shape_owner_set_transform(o, t); b.shape_owner_add_shape(o, sh)   # without a node for each of the 14 000
func post(x: float, z: float, r: float, h: float) -> void:
	var k := Vector2(r, h); var s: CylinderShape3D = posts.get(k)   # one shape for all posts of a size
	if not s: s = CylinderShape3D.new(); s.radius = r; s.height = h; posts[k] = s
	put(s, Transform3D(Basis.IDENTITY, Vector3(x, h / 2, z)))
func box(t: Transform3D, s: Vector3) -> void:
	var b := BoxShape3D.new(); b.size = s; put(b, t)
func mesh(f: PackedVector3Array, grip: float, kind: String) -> void:
	if f.is_empty(): return
	var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(f); var b := _static(grip, kind); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c)
func ribbon(f: PackedVector3Array, p: PackedVector3Array, prof: PackedVector2Array) -> void:
	var prev := []
	for i in p.size():
		var t := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]; var r := Vector3(-t.z, 0, t.x).normalized(); var row := []
		for q in prof: row.append(p[i] + r * q.x + Vector3.UP * q.y)
		if i > 0:
			for k in prof.size() - 1: f.append_array([prev[k], row[k], row[k + 1], prev[k], row[k + 1], prev[k + 1]])
		prev = row
func _rail() -> StaticBody3D:
	var b := _static(0.8, "rail"); b.physics_material_override = PhysicsMaterial.new(); b.physics_material_override.friction = 0.06; b.physics_material_override.bounce = 0.05; return b
func rails(L: Lane) -> void:   # smooth thick walls behind the barriers, high enough that nobody flies over
	var s := 0.0; var b: StaticBody3D; var n := 0; var long := 6.0; var door: StaticBody3D
	while s < L.length - 1.0:
		if n % 40 == 0:
			b = _rail()
		for side in [1.0, -1.0]:
			var a: Vector3 = L.at(s, (w.RAIL + 1.0) * side); var c: Vector3 = L.at(minf(s + long, L.length), (w.RAIL + 1.0) * side); var d := c - a; var z := snappedf(d.length() + 0.3, 0.1); var h: BoxShape3D = walls.get(z); var t := Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), (a + c) * 0.5 + Vector3.UP * 6.6)
			if not h: h = BoxShape3D.new(); h.size = Vector3(2.0, 14.0, z); walls[z] = h
			if side < 0 and Pit.gate(s + long * 0.5):   # opens in realistic races, see game/pit.gd
				if not door or s - float(door.get_meta("s")) > 300.0: door = _rail(); door.set_meta("s", s); door.add_to_group("pit_gate")
				var c2 := CollisionShape3D.new(); c2.shape = h; c2.transform = t; door.add_child(c2)
			else: var o := b.create_shape_owner(b); b.shape_owner_set_transform(o, t); b.shape_owner_add_shape(o, h)   # without a node for each of the 10 000
		s += long; n += 1
	for q in [4.0, L.length - 4.0]: var f := L.frame(q); box(Transform3D(f.basis, f.origin + Vector3.UP * 2.0), Vector3(20, 4.6, 1.0))   # nobody drives off at the ends
func _all() -> void:
	var close := 420.0 if w.first else 130.0
	for r: Dictionary in D.roads:
		if r.k in ["trunk", "motorway"] and r.name != "": continue   # the corridor itself is always there, see whole.gd
		var mid: Array = r.p[r.p.size() / 2]
		if not (_near(mid[0], mid[1], close) or w.first and r.half >= 5): continue
		var p: PackedVector3Array = w.line(r.p, r.y); var e: float = r.half + r.sh; var y: float = r.y
		if r.bridge:
			for i in p.size(): p[i].y = y + r.h[i]
			for a in range(0, p.size() - 1, 80):
				var f := PackedVector3Array(); ribbon(f, p.slice(a, a + 81), PackedVector2Array([Vector2(-e - 0.28, -1), Vector2(-e - 0.28, 0.85), Vector2(-e, 0.85), Vector2(-e, 0), Vector2(e, 0), Vector2(e, 0.85), Vector2(e + 0.28, 0.85), Vector2(e + 0.28, -1)])); mesh(f, 1.0, "road")
		else:
			for a in range(0, p.size() - 1, 80):
				var f := PackedVector3Array(); ribbon(f, p.slice(a, a + 81), PackedVector2Array([Vector2(-e - 0.6, -y - 0.05), Vector2(-e, 0), Vector2(e, 0), Vector2(e + 0.6, -y - 0.05)])); mesh(f, 1.0, "road")
	for k: Array in D.kerbs:   # sloped edges: a car can climb them, with a jolt
		var p: PackedVector3Array = w.line(k, 0.03)
		for a in range(0, p.size() - 1, 100):
			var f := PackedVector3Array(); ribbon(f, p.slice(a, a + 101), PackedVector2Array([Vector2(-0.30, -0.02), Vector2(-0.13, 0.22), Vector2(0.13, 0.22), Vector2(0.30, -0.02)])); mesh(f, 0.9, "kerb")
	for q: Dictionary in D.strips:
		var n: int = q.a.size(); var wide: bool = q.w > 9
		for a in range(0, n - 1, 100):
			var f := PackedVector3Array()
			for i in range(a, mini(a + 100, n - 1)):
				var c := [w.v3(q.a[i], 0.20), w.v3(q.b[i], 0.20), w.v3(q.a[i + 1], 0.20), w.v3(q.b[i + 1], 0.20)]
				if wide:   # the sand under the monorail is heaped in the middle
					var m0: Vector3 = (c[0] + c[1]) * 0.5 + Vector3(0, 0.15, 0); var m1: Vector3 = (c[2] + c[3]) * 0.5 + Vector3(0, 0.15, 0)
					f.append_array([c[0], c[2], m1, c[0], m1, m0, m0, m1, c[3], m0, c[3], c[1]])
				else: f.append_array([c[0], c[2], c[3], c[0], c[3], c[1]])
			mesh(f, 0.55 if wide else 0.9, "sand" if wide else "kerb")
	for q: Array in D.piers: post(q[0], q[1], 1.0, q[4])
	for q: Array in D.get("portals", []): post(q[0], q[1], 0.9, q[4]); post(q[2], q[3], 0.9, q[4])
	for q: Array in D.fly: post(q[0], q[1], 0.9, q[3])
	for q: Array in D.lamps: post(q[0], q[1], 0.14, 8.0 + (q[4] if q.size() > 4 else 0.0))
	for q: Array in D.boards: post(q[0], q[1], 0.62, 9.0)
	for q: Array in D.mupi: box(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], 1.8, q[1])), Vector3(1.25, 3.6, 0.2))
	for q: Array in D.trees + D.palms:
		if _near(q[0], q[1], 110): post(q[0], q[1], 0.17, 3.0)
	for q: Array in D.ball:
		if _near(q[0], q[1], 110): post(q[0], q[1], 0.12, 1.6)
	for s in ([620.0, 2560.0, 3500.0, 5180.0] if w.first else D.get("gantries", []).map(func(g): return g[0])):
		var t: Transform3D = w.face(s, 0, 0, -PI / 2); t.origin.y += w.lift(s)
		for x in [-8.9, 8.9]: box(t * Transform3D(Basis.IDENTITY, Vector3(x, 4, 0)), Vector3(0.3, 8, 1.1))
	for s: Dictionary in D.stations:
		var c := Vector3.ZERO; var n: int = s.p.size() - 1; var ax := Vector3.ZERO
		for i in n:
			c += w.v3(s.p[i]) / n; var e: Vector3 = w.v3(s.p[i + 1]) - w.v3(s.p[i])
			if e.length() > ax.length(): ax = e
		var tall: float = 6.0 + s.get("h", 0.0); var legs: Array = s.get("legs", [0, 0, 0, 0])
		for k in 4:
			if legs[k] != null: box(Transform3D(Basis(Vector3.UP, atan2(-ax.z, ax.x)), c) * Transform3D(Basis.IDENTITY, Vector3([-42.0, -14.0, 14.0, 42.0][k], tall / 2, legs[k])), Vector3(2.4, tall, 5.5))
	for b: Dictionary in D.buildings + D.infill + D.get("isle_units", []):
		if b.has("gone") or b.get("id", 0) == 264889979: continue   # the outline of the whole Mobil plot is not a wall
		if not _near(b.p[0][0], b.p[0][1], 170 if w.first else 45): continue
		var f := PackedVector3Array()
		for i in b.p.size():
			var a: Vector3 = w.v3(b.p[i], -0.3); var c: Vector3 = w.v3(b.p[(i + 1) % b.p.size()], -0.3); var u := Vector3.UP * 7.0
			f.append_array([a, c, c + u, a, c + u, a + u])
		mesh(f, 0.6, "solid")
