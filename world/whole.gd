extends "res://world/stretch.gd"
# The whole corridor, 6 October to Lebanon Square (29.7 km). What every race needs is always here: the race road's crash shapes, the ground,
# the sky, the trains. The scenery comes in pieces of about 3 km, built on a second thread while driving and thrown away behind.
# Data: data/road.json, data/w/p*.json (tools/export_full.py, tools/export_land.py). `s` = metres along the race lane from 6 October.
const Piece := preload("res://world/corridor.gd")
static var ROAD := {}
const RAIL := 7.86
# name, start and end of the race, what stands at both ends
const STAGES := [
	{"name": "مول العرب - هايبر وان", "a": 6144.2, "b": 11799.2, "from": "مول العرب", "to": "هايبر وان"},
	{"name": "أكتوبر - مول العرب", "a": 135.0, "b": 6120.0, "from": "مدخل أكتوبر", "to": "مول العرب"},
	{"name": "زايد - الصحراوي - المنصورية", "a": 11810.0, "b": 18300.0, "from": "هايبر وان", "to": "المنصورية"},
	{"name": "المنصورية - المريوطية", "a": 18300.0, "b": 24600.0, "from": "المنصورية", "to": "المريوطية"},
	{"name": "الدائري - ميدان لبنان", "a": 24200.0, "b": 29560.0, "from": "البراجيل", "to": "ميدان لبنان"},
	{"name": "المحور كامل", "a": 135.0, "b": 29560.0, "from": "مدخل أكتوبر", "to": "ميدان لبنان"}]
var rt := PackedVector2Array()      # race lane, already moved so that the race happens near the origin (numbers stay small and exact)
var up := PackedFloat32Array()      # its height
var rs := PackedFloat32Array()
var shift := Vector2.ZERO
var stage := 0
var pieces := {}                    # number -> the piece, in the picture
var W: Dictionary:                  # the first loaded piece, for the checks
	get: return pieces.values()[0].W if pieces.size() else {}
var game := false
signal built(share: float)
var floor_: StaticBody3D
var sand: MeshInstance3D
var solid_: Node3D
var mono: Mono
var probe: ReflectionProbe
var eyes := []                      # more places to keep loaded, for the checks
static func road() -> Dictionary:
	if ROAD.is_empty(): ROAD = JSON.parse_string(FileAccess.get_file_as_string("res://data/road.json"))
	return ROAD
static func base() -> float: return road().a      # where Mall of Arabia - Hyper One begins
func _ready() -> void:
	Ads.mats()   # before any piece is made on the other thread
	rng.seed = 26; font = FontVariation.new(); font.base_font = load("res://assets/fonts/Cairo.ttf"); font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	_sky()
	for n in get_children():
		if n is WorldEnvironment: n.environment.fog_sun_scatter = 0.06; n.environment.fog_density = 0.0006
	var p := PlaneMesh.new(); p.size = Vector2(9000, 8000); p.subdivide_width = 8; p.subdivide_depth = 8
	sand = Build.add(self, p, Build.shader("res://shaders/ground.gdshader", {"alb": Build.tex("dense_sand_diff"), "nor": Build.tex("dense_sand_nor"), "arm": Build.tex("dense_sand_arm"), "noise": noise, "tint": Color(1.02, 0.93, 0.82)}), Vector3(0, -0.03, 0))
	floor_ = StaticBody3D.new(); floor_.collision_layer = 1; floor_.collision_mask = 0; floor_.set_meta("grip", 0.62); floor_.set_meta("kind", "sand"); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(32000, 20, 16000); c.shape = b; c.position.y = -10.03; floor_.add_child(c); add_child(floor_)
	probe = ReflectionProbe.new(); probe.size = Vector3(16000, 60, 16000); probe.max_distance = 400; probe.update_mode = ReflectionProbe.UPDATE_ONCE; probe.enable_shadows = true
	await get_tree().process_frame; Walkers.warm()
	var warmup := Weather.warm(self)
	await show_stage(0)
	warmup.free()
	add_child(probe)
	built.emit(1.0)
# ---------- places along the road ----------
func at(s: float, off := 0.0, y := 0.0) -> Vector3:
	var i := clampi(rs.bsearch(s) - 1, 0, rs.size() - 2); var p := rt[i].lerp(rt[i + 1], (s - rs[i]) / (rs[i + 1] - rs[i])); var t := (rt[mini(i + 2, rs.size() - 1)] - rt[maxi(i - 1, 0)]).normalized()
	return Vector3(p.x + t.y * off, y + lerpf(up[i], up[i + 1], clampf((s - rs[i]) / (rs[i + 1] - rs[i]), 0, 1)), p.y - t.x * off)
func face(s: float, off: float, y := 0.0, turn := 0.0) -> Transform3D:
	var d := at(s + 2) - at(s - 2); return Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x) + turn), at(s, off, y))
func lane_frame(s: float, off: float) -> Transform3D:
	var d := at(s + 1.5) - at(s - 1.5); return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), at(s, off))
func lane() -> Lane: return Lane.make(Array(rt), 4, 0.10, up)
func spot() -> float: return STAGES[stage].a + (1061.0 if stage == 0 else 420.0)   # where the menu shows the car
func piece_at(s: float) -> int:
	var e: Array = road().edge
	for i in e.size() - 1:
		if s < e[i + 1]: return i
	return e.size() - 2
# everything in the picture that a graphics setting may change
func parts() -> Array:
	var o := get_children()
	for k in pieces: o.append_array(pieces[k].get_children())
	return o
# ---------- choosing a stretch ----------
var ready_for := -1
var calls := 0
func show_stage(n: int, on := 0.0) -> void:   # `built` tells how far it is
	n = clampi(n, 0, STAGES.size() - 1); var st: Dictionary = STAGES[n]
	if ready_for != n:
		stage = n; ready_for = n; var R := road(); var first: int = R.first; var a := piece_at(st.a); var b := piece_at(st.b); var lo := Vector2.INF; var hi := -Vector2.INF
		if a != first or b != first:
			for i in R.rt.size():
				var q := Vector2(R.rt[i][0], R.rt[i][1]); var k := piece_at_i(i)
				if k >= a and k <= b: lo = lo.min(q); hi = hi.max(q)
			_move(((lo + hi) * 0.5).round())
		else: _move(Vector2.ZERO)
	wanted.clear(); for s: float in [st.a + on - 60.0, st.a + on + 1300.0]: if not wanted.has(piece_at(maxf(0.0, s))): wanted.append(piece_at(maxf(0.0, s)))
	var want := wanted.duplicate(); calls += 1; var call_ := calls; var t0 := Time.get_ticks_msec(); hold = true; _start()
	while want.any(func(k): return not pieces.has(k)):
		var share := 0.0
		for k in want: share += 1.0 if pieces.has(k) else (making.share_ if making and making.number == k else 0.0)
		built.emit(0.02 + 0.92 * share / want.size()); await get_tree().process_frame
		if call_ != calls: return   # another road was asked for meanwhile: that call goes on
		_step(true)
	hold = false; probe.position = at(st.a + 20.0, 0, 2.2)
	print("stretch ", n, " ready in ", Time.get_ticks_msec() - t0, " ms")
func at_start(n: int, on := 0.0) -> bool:   # is the beginning of this stretch in the picture
	return ready_for == n and pieces.has(piece_at(maxf(0.0, STAGES[n].a + on - 60.0))) and pieces.has(piece_at(STAGES[n].a + on + 1300.0))
var ends := PackedInt32Array()
func piece_at_i(i: int) -> int:
	if ends.is_empty():
		var s := 0.0; var R := road(); ends.append(0)
		for k in range(1, R.rt.size()): s += Vector2(R.rt[k][0], R.rt[k][1]).distance_to(Vector2(R.rt[k - 1][0], R.rt[k - 1][1])); ends.append(piece_at(s))
	return ends[i]
func _move(to: Vector2) -> void:   # the whole world slides so that this place is the middle
	if rt.size() and to == shift: return
	shift = to; var R := road(); rt.clear(); up.clear(); rs.clear()
	for i in R.rt.size(): var q := Vector2(R.rt[i][0], R.rt[i][1]) - to; rs.append(0.0 if i == 0 else rs[-1] + rt[-1].distance_to(q)); rt.append(q); up.append(R.up[i])
	for k in pieces: pieces[k].position = _home(k)
	if making and not thread: making.position = _home(making.number)   # ready, its things are still going in
	if solid_: solid_.queue_free()
	solid_ = Node3D.new(); solid_.name = "Solid"; add_child(solid_); _crash_shapes(); floor_.position = Vector3((R.rt[0][0] + R.rt[-1][0]) * 0.5 - to.x, 0, 700.0 - to.y)
	if mono: mono.queue_free()
	mono = Mono.new(R, to); add_child(mono)
func _home(k: int) -> Vector3: var o: Array = road().org[k]; return Vector3(o[0] - shift.x, 0, o[1] - shift.y)
# ---------- the pieces ----------
var wanted: Array[int] = []
var making: Node3D                  # being built on the other thread
var thread: Thread
var hold := false
var gentle := false                 # a film is on the screen: only a little work each frame
var adding: Array = []              # nodes of a finished piece that still have to go in, a few each frame
var linking: Array[GeometryInstance3D] = []
var signs: Array[Label3D] = []
var going: Array = []               # pieces being taken apart
func _plan(s: float) -> void:
	for k in [piece_at(s), piece_at(minf(s + (1900.0 if Prefs.tiny() else 2900.0), rs[-1])), piece_at(maxf(0.0, s - 350.0))]:
		if not wanted.has(k): wanted.append(k)
func _start() -> void:
	if making: return
	for k in wanted:
		if pieces.has(k): continue
		making = Piece.new(); making.number = k; making.world = self; making.noise = noise; making.font = font; thread = Thread.new(); thread.start(making.build_detached, Thread.PRIORITY_LOW if not hold else Thread.PRIORITY_NORMAL); return
func _step(quick: bool) -> void:
	if making and thread and not thread.is_alive():
		adding = thread.wait_to_finish()
		thread = null
		making.position = _home(making.number)
		add_child(making)
	if making and not thread:
		# Count graphics settings and visibility links against the same budget as insertion.
		var deadline := Time.get_ticks_usec() + ((4000 if gentle else 60000) if quick else 1500)
		while not adding.is_empty() and Time.get_ticks_usec() < deadline:
			var batch := adding.slice(maxi(0, adding.size() - 16))
			adding.resize(adding.size() - batch.size())
			Prefs.dress(batch, making)
			batch.reverse()
			for n in batch:
				if n.has_meta("by"): linking.append(n)
				if n is Label3D and n.shaded: signs.append(n)
				making.add_child(n)
		if adding.is_empty():
			while not linking.is_empty() and Time.get_ticks_usec() < deadline:
				var n := linking.pop_back() as GeometryInstance3D
				n.visibility_parent = n.get_path_to(n.get_meta("by"))
				n.remove_meta("by")
			if linking.is_empty():
				pieces[making.number] = making
				making.activate_skyline()
				Weather.greet(making, signs)
				signs.clear()
				making = null
				_start()
	if going.size():
		var t := Time.get_ticks_usec()
		while going.size() and Time.get_ticks_usec() - t < 300:
			var g: Node = going[0]
			if g.get_child_count(): g.get_child(-1).free()
			else:   # its lists (12 MB) go away on another thread
				var junk := [g.get("W"), g.get("P")]; g.set("W", {}); g.set("P", {}); going.pop_front(); g.queue_free(); WorkerThreadPool.add_task(_drop.bind(junk)); break
static func _drop(junk: Array) -> void: junk.clear()
var showcase:=false
var beat := 0
func _process(_d: float) -> void:
	if hold or rt.is_empty(): return
	_step(false); beat += 1
	if showcase or beat % 20: return
	# A hidden menu camera may still be at the origin, far from the actual start.
	if get_viewport().disable_3d and eyes.is_empty() and Npc.eyes.is_empty(): return
	wanted.clear(); var c := get_viewport().get_camera_3d(); var see: Array = eyes.duplicate()
	for p in Npc.eyes: see.append(p)
	if see.is_empty() and c: see.append(c.global_position)
	if see.is_empty(): return
	for p: Vector3 in see: _plan(_s_of(p))
	for k in pieces.keys():
		if not wanted.has(k):
			pieces[k].deactivate_skyline()
			going.append(pieces[k])
			pieces.erase(k)
	_start()
	if c: sand.position = Vector3(snappedf(c.global_position.x, 500.0), -0.03, snappedf(c.global_position.z, 500.0))
var guide: Lane
func _s_of(p: Vector3) -> float:
	var best := 1e12; var o := 0.0; var q := Vector2(p.x, p.z)
	for i in range(0, rt.size(), 24):
		var d := rt[i].distance_squared_to(q)
		if d < best: best = d; o = rs[i]
	return o
func _exit_tree() -> void:
	if thread and thread.is_started(): adding = thread.wait_to_finish()
	for n in adding: n.free()
	adding.clear()
	if making and not making.is_inside_tree(): making.free()
# ---------- crash shapes of the race road ----------
func _crash_shapes() -> void:
	var c := Colliders.new(); c.w = self; c.into = solid_; var L := lane(); var R := road()
	for q: Dictionary in [{"p": R.rt, "h": R.up, "y": 0.10, "e": 7.9}, {"p": R.streams[0].p, "h": R.streams[0].h, "y": 0.10, "e": 7.9}]:
		var p := PackedVector3Array(); var e: float = q.e
		for i in q.p.size(): p.append(Vector3(q.p[i][0] - shift.x, q.y + (q.h[i] if q.h.size() else 0.0), q.p[i][1] - shift.y))
		for a in range(0, p.size() - 1, 80): var f := PackedVector3Array(); c.ribbon(f, p.slice(a, a + 81), PackedVector2Array([Vector2(-e - 0.6, -0.15), Vector2(-e, 0), Vector2(e, 0), Vector2(e + 0.6, -0.15)])); c.mesh(f, 1.0, "road")
	c.rails(L)
