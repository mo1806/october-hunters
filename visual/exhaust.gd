extends RefCounted
# Tailpipes: where every car has them (data/exhaust.json), a pipe of ours where the model has none, the workshop's tips in the same places, and the mouths the flame comes out of (meta "exhaust_tips").
# data: "at" [[x, y, z]…] the mouths, z the end of the pipe; "r" their radius; "own" the model has them itself; "bore" its mouth is painted shut and gets a hollow one; "new": its own are broken, chrome ones of ours cover them; "in" half the height of a shaped opening in the bumper: new tips go into it; "out": how much further out new tips must stand to hide the old ones
const Rims := preload("res://visual/rims.gd")
static var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/exhaust.json"))
static var fit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fit.json"))
static var tubes := {}
static func edge(id: String, x: float) -> Vector2:   # the lower edge of the bumper there: [z, y]
	if not fit.has(id): return Vector2.ZERO
	var t := clampf(absf(x) * 16.0 / (0.84 * fit[id].width), 0.0, fit[id].rear.size() - 1.001); var a: Array = fit[id].rear[int(t)]; var b: Array = fit[id].rear[int(t) + 1]
	return Vector2(lerpf(a[0], b[0], t - int(t)), lerpf(a[1], b[1], t - int(t)))
static func data(n: Node3D, id: String) -> Dictionary:
	if table.has(id): return table[id]
	var x: float = n.get_meta("size").x * 0.24; var e := edge(id, x); var r := 0.026
	if e == Vector2.ZERO: e = Vector2(n.get_meta("size").z * 0.5 - 0.05, 0.30)
	return {"at": [[x, e.y - r * 0.55, e.x - 0.035]], "r": r}
static func stock(n: Node3D, id: String) -> void:
	_clear(n)
	if Garage.spec(id).get("kind", "") == "e": n.set_meta("exhaust_tips", []); return
	var d := data(n, id); var tips := []
	for a: Array in d.at:
		var p := Vector3(a[0], a[1], a[2]); tips.append(p)
		if d.get("bore", false): _pipe(n, "bore", p, d.r, Color(0.42, 0.42, 0.43))
		elif d.get("new", false): _pipe(n, "tip", p + Vector3(0, 0, d.r + d.get("out", 0.0)), d.r, Color(0.62, 0.63, 0.65))
		elif not d.get("own", false): _pipe(n, "plain", p, d.r, Color(0.16, 0.155, 0.15))
	n.set_meta("exhaust_tips", tips)
# 1 one, 2 one on each side, 3 two on each side, 4 two in the middle
static func tuned(n: Node3D, id: String, style: int, diffuser: bool) -> void:
	_clear(n); var d := data(n, id); var own: bool = d.get("own", false) or d.get("bore", false) or d.get("new", false); var c := Vector3.ZERO; var side := 1.0; var many := 0; var spread := 0.0
	for a: Array in d.at: if signf(a[0]) == signf(d.at[0][0]) or absf(a[0]) < 0.05: c += Vector3(absf(a[0]), a[1], a[2]); many += 1
	c /= maxf(many, 1.0); side = signf(d.at[0][0]); if side == 0.0: side = 1.0
	for a: Array in d.at: if signf(a[0]) == side: spread = maxf(spread, absf(absf(a[0]) - c.x))
	var r := maxf(0.046, d.r * 1.22); var gap := maxf(spread, r * 1.10); var xs := []
	if own and spread > 0.005 and style != 4: gap = spread * 1.18; r = gap   # right over the two it had
	var twin := many > 1 or style == 3   # the new tips cover the old ones, so two old ones take two new ones
	if style == 4: r = 0.046; xs = [-0.056, 0.056]
	else:
		for s in ([side] if style == 1 else [side, -side]): xs.append_array([s * (c.x - gap), s * (c.x + gap)] if twin else [s * c.x])
	if twin and not (own and spread > 0.005) and style != 4: r = minf(r, gap * 0.95)
	if d.has("in") and style != 4: r = d["in"]
	if d.has("in") and style != 4 and xs.size() > 2: xs = xs.map(func(x: float) -> float: return signf(x) * (c.x + (r * 1.04 if absf(x) > c.x else -r * 1.04)))
	var tips := []
	for x: float in xs:
		var p := Vector3(x, c.y, c.z + (r * 1.05 + d.get("out", 0.0) if own else 0.016))
		if (not own or style == 4) and fit.has(id): var e := edge(id, x); p = Vector3(x, e.y - r * (0.62 if diffuser else 0.40), e.x + 0.010)
		tips.append(p); _pipe(n, "tip", p, r, Color(0.80, 0.81, 0.83))
	if own and style == 4: for a: Array in d.at: tips.append(Vector3(a[0], a[1], a[2]))
	n.set_meta("exhaust_tips", tips)
static func _clear(n: Node3D) -> void:
	for q in n.get_children(): if q.has_meta("tailpipe"): n.remove_child(q); q.free()
static var coats := {}
static func _coat(c: Color, rough: float, metal: float) -> StandardMaterial3D:   # kept: a pipe may come and go within one picture, and its paint must outlive it
	var k := [c, rough, metal]
	if not coats.has(k): coats[k] = Build.flat(c, rough, metal)
	return coats[k]
static func _pipe(n: Node3D, kind: String, at: Vector3, r: float, c: Color) -> void:
	var fine: bool = Prefs.d.quality > 0; var key := kind + str(fine)
	if not tubes.has(key):
		var b = Rims.new(); var N := 28 if fine else 9
		match kind:
			"plain": b.lathe("polish" if fine else "dark", [[-13.0, 0.94], [-0.05, 1.0], [0.0, 0.97], [0.0, 0.90], [-0.05, 0.88]], N); b.lathe("dark", [[-0.05, 0.88], [-4.0, 0.86], [-4.0, 0.0]], N)
			"bore": b.lathe("polish", [[-0.6, 1.02], [0.22, 1.02], [0.30, 0.97], [0.30, 0.89], [0.22, 0.86]], N); b.lathe("dark", [[0.22, 0.86], [0.03, 0.84], [0.03, 0.0]], N)
			"tip": b.lathe("polish", [[-6.5, 0.62], [-3.4, 0.62], [-2.7, 0.94], [-2.5, 1.0], [-0.12, 1.0], [-0.03, 0.985], [0.0, 0.95], [-0.02, 0.90], [-0.12, 0.875], [-0.8, 0.865]], N); b.lathe("dark", [[-0.8, 0.865], [-1.0, 0.80], [-1.0, 0.0]], N)
		tubes[key] = b._mesh()
	var m := Build.add(n, tubes[key], null); m.set_meta("tailpipe", true); m.name = "Pipe%d" % n.get_child_count(); m.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * r), at)
	for k in m.mesh.get_surface_count(): var steel: bool = m.mesh.surface_get_name(k) == "polish"; m.set_surface_override_material(k, _coat(c if steel else Color(0.012, 0.011, 0.010), (0.42 if kind == "plain" else 0.19) if steel else 0.95, 0.85 if steel else 0.0))
	m.visibility_range_end = 40.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
static func mouths(body: Node3D, size: Vector3) -> Array: var a: Array = body.get_meta("exhaust_tips", []); return a if a.size() else [Vector3(size.x * 0.28, 0.32, size.z * 0.5)]
