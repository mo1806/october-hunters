class_name Mono extends Node3D
# Three driverless trains of four cars. The right-hand beam runs with the race, the left-hand one against it. They stop at the stations; at the end
# of the beam a train waits until nobody is near either end, and starts again from the other one.
const TOP := 2.40            # top of the beam above the height kept in the data
const PITCH := 12.15         # from the middle of one car to the next
const FAST := 23.0
const PULL := 1.1
# [beam, metres from its start, direction]: about one every 3 km each way
const PLAN := [[1, 900.0, 1.0], [1, 3800.0, 1.0], [1, 6980.0, 1.0], [1, 10200.0, 1.0], [1, 13600.0, 1.0], [1, 17200.0, 1.0], [1, 20600.0, 1.0], [1, 23900.0, 1.0], [0, 2400.0, -1.0], [0, 5880.0, -1.0], [0, 9300.0, -1.0], [0, 12700.0, -1.0], [0, 16100.0, -1.0], [0, 19500.0, -1.0], [0, 22900.0, -1.0], [0, 26000.0, -1.0]]
class Track:
	var p := PackedVector3Array(); var at := PackedFloat32Array(); var length := 0.0
	func add(q: Vector3) -> void:
		if p.size():
			var l := p[-1].distance_to(q)
			if l < 0.05: return
			length += l
		p.append(q); at.append(length)
	func pos(s: float) -> Vector3:
		s = clampf(s, 0.01, length - 0.01); var i := clampi(at.bsearch(s), 1, at.size() - 1); return p[i - 1].lerp(p[i], (s - at[i - 1]) / (at[i] - at[i - 1]))
	func near(q: Vector3) -> float:
		var best := INF; var o := 0.0
		for i in p.size():
			var d := p[i].distance_squared_to(q)
			if d < best: best = d; o = at[i]
		return o
class Train:
	var road: Track; var cars: Array[Node3D] = []; var s := 0.0; var v := 0.0; var way := 1.0; var from := 0.0; var to := 0.0; var stops: Array[float] = []; var wait := 0.0; var left := -1.0
	var ahead: Train   # the next one on the same beam, or null
	func step(d: float, seen := false) -> void:
		if wait > 0.0: wait -= d; return
		var goal := to if way > 0 else from
		if absf(goal - s) < 0.3:   # end of the beam
			var start := from if way > 0 else to
			if not seen and (not ahead or absf(ahead.s - start) > 2600.0): s = start; v = FAST; left = -1.0
			return
		for q in stops:
			if q != left and (q - s) * way > -0.5 and (q - s) * way < (goal - s) * way: goal = q
		var stop := goal
		if ahead and (ahead.s - s) * way > 0.0 and (ahead.s - s) * way - 80.0 < (goal - s) * way: stop = ahead.s - 80.0 * way
		var gap := maxf((stop - s) * way, 0.0); v = move_toward(v, minf(FAST, sqrt(2.0 * PULL * gap)), PULL * d * (3.0 if gap < 0.5 * v * v / PULL else 1.0)); s += way * minf(v * d, gap)
		if stop == goal and gap < 0.25 and goal in stops: v = 0.0; wait = 14.0; left = goal
	func place() -> void:
		for i in 4:
			var m := s + (1.5 - i) * PITCH * way; var a := road.pos(m + 4.2 * way); var b := road.pos(m - 4.2 * way); var f := (a - b).normalized(); cars[i].transform = Transform3D(Basis.looking_at(f if i < 3 else -f), (a + b) * 0.5 + Vector3.UP * TOP)
var trains: Array[Train] = []
static func tracks(W: Dictionary, shift := Vector2.ZERO) -> Array[Track]:   # both from the start of the road to its end: 0 on the left, 1 on the right
	var o: Array[Track] = []
	for q: Array in W.two:
		var t := Track.new()
		for x: Array in q: t.add(Vector3(x[0] - shift.x, x[1], x[2] - shift.y))
		o.append(t)
	return o
func _init(W: Dictionary, shift := Vector2.ZERO) -> void:
	name = "Mono"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var two := tracks(W, shift); var ends := [_loft(true), _loft(false)]; var art := load("res://assets/mono/art.png"); var mats := []
	for q in [[1.0, Color(1, 0.96, 0.88)], [0.0, Color.WHITE], [1.0, Color(1, 0.02, 0.02)]]: mats.append(Build.shader("res://shaders/train.gdshader", {"art": art, "nose": q[0], "lamp": Vector3(q[1].r, q[1].g, q[1].b)}))
	var black := Build.flat(Color(0.03, 0.03, 0.034), 0.8)
	for q in PLAN:
		var t := Train.new(); t.road = two[q[0]]; t.s = q[1]; t.way = q[2]; t.v = FAST; t.from = 40.0; t.to = t.road.length - 40.0
		for st: Dictionary in W.stations:
			var c := Vector3(st.p[0] - shift.x, 0, st.p[1] - shift.y)
			var h := t.road.near(c + Vector3.UP * 9.4)
			if h > t.from + 60 and h < t.to - 60: t.stops.append(h)
		for i in 4:
			var m := MeshInstance3D.new(); m.mesh = ends[0 if i in [0, 3] else 1]; m.set_meta("end", i); m.material_override = mats[[0, 1, 1, 2][i]]; m.visibility_range_end = 1800.0; add_child(m); t.cars.append(m)
			if i < 3: var g := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(2.75, 3.5, 0.7); g.mesh = bm; g.position = Vector3(0, 0.95, 6.05); g.material_override = black; g.visibility_range_end = 700.0; m.add_child(g)
		trains.append(t); t.place()
	for way in [1.0, -1.0]:
		var row := trains.filter(func(q): return q.way == way); row.sort_custom(func(a, b): return a.s * way < b.s * way)
		for i in row.size(): row[i].ahead = row[(i + 1) % row.size()]
func _process(d: float) -> void:
	var c := get_viewport().get_camera_3d()
	for t in trains:
		var seen := c != null and minf(c.global_position.distance_to(t.road.pos(t.from)), c.global_position.distance_to(t.road.pos(t.to))) < 900.0; t.step(minf(d, 0.1), seen)
		var by := c == null or c.global_position.distance_squared_to(t.road.pos(t.s)) < 4.0e6
		for m in t.cars: m.visible = by
		if by: t.place()
# ---------- the body ----------
const HALF := [[0.0, 0.12], [0.5, 0.12], [0.5, -1.25], [1.15, -1.27], [1.44, -1.08], [1.53, -0.5], [1.57, 0.2], [1.57, 0.8], [1.555, 1.4], [1.51, 1.95], [1.43, 2.38], [1.27, 2.70], [1.0, 2.91], [0.6, 3.03], [0.0, 3.08]]
const RISE := [[0.0, 0.42], [0.1, 0.80], [0.35, 1.12], [1.0, 1.64], [1.9, 2.25], [2.8, 2.70], [3.8, 3.0], [4.6, 3.08], [99.0, 3.08]]
static func _ring(z: float, nose: bool) -> PackedVector3Array:
	var t := z + 7.4 if nose else 9.0; var w := sqrt(maxf(0.0, 1.0 - pow(1.0 - t / 1.5, 2.2))) if t < 1.5 else 1.0; var top := 3.08; var k := smoothstep(1.4, 2.7, t); var o := PackedVector3Array()
	for i in RISE.size() - 1:
		if t >= RISE[i][0] and t < RISE[i + 1][0]: top = lerpf(RISE[i][1], RISE[i + 1][1], (t - RISE[i][0]) / (RISE[i + 1][0] - RISE[i][0]))
	for q in HALF: o.append(Vector3(q[0] * w, 0.12 + (q[1] - 0.12) * ((top - 0.12) / 2.96 if q[1] > 0.12 else k), z))
	for i in range(HALF.size() - 2, 0, -1): o.append(Vector3(-o[i].x, o[i].y, z))
	return o
static func _loft(nose: bool) -> ArrayMesh:
	var zs := [-7.4, -7.37, -7.3, -7.18, -7.0, -6.75, -6.4, -6.05, -5.7, -5.3, -4.9, -4.5, -4.0, -3.5, -2.8, 0.0, 5.9] if nose else [-5.9, 0.0, 5.9]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var n := HALF.size() * 2 - 2
	for z: float in zs:
		for q in _ring(z, nose): st.add_vertex(q)
	for i in zs.size() - 1:
		for k in n:
			var a := i * n + k; var b := i * n + (k + 1) % n
			for x in [a, a + n, b, b, a + n, b + n]: st.add_index(x)
	var last := (zs.size() - 1) * n
	for k in range(1, n - 1): st.add_index(last); st.add_index(last + k + 1); st.add_index(last + k)
	if not nose:
		for k in range(1, n - 1): st.add_index(0); st.add_index(k); st.add_index(k + 1)
	st.generate_normals(); return st.commit()
