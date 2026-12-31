extends RefCounted
# Discs and calipers. A caliper sits in "Carrier", which does not turn with the wheel; what the model itself had there is "Stock" (tools/wheel_fix.gd), ours is "Pad".
# Cars with nothing behind the spokes get ours: how far out the disc stands, as a share of the tyre's half width (0 the middle, 1 the outer wall)
const DISC := {"aveo": 0.40, "carens": 0.40, "cerato": 0.40, "duster": 0.36, "elantra": 0.36, "evo9": 0.40, "fortuner": 0.40, "gclass": 0.40, "lc200": 0.44, "p3008": 0.10, "p930": 0.04, "punto": -0.04, "sentra": 0.40, "sportage": 0.44, "swift": 0.16, "sunny17": 0.32, "xlv": 0.36}
const OWN_PAD := ["fortuner", "sunny17"]                      # no disc in the model, but a caliper
const SPORT := {"evo9": Color("a01a12"), "p930": Color("a01a12"), "amggt": Color("b98a1c"), "octrs": Color("a01a12")}
const REACH := 26.0
static var discs := {}
static var pads := {}
static var steel: ShaderMaterial
static func fit(n: Node3D, id := "") -> void:
	if not DISC.has(id): return
	for i in 4:
		var w := n.get_node_or_null(["FL", "FR", "RL", "RR"][i]) as MeshInstance3D
		if not w: continue
		var s := shape(n, w, i); var x: float = (s[2] + s[3]) * 0.5 + (s[3] - s[2]) * 0.5 * DISC[id]
		put(w, i, minf(s[0] * s[4] - 0.030, s[0] * 0.62) * (1.0 if i < 2 else 0.92), x, not id in OWN_PAD, SPORT.get(id, Color(0.36, 0.365, 0.38)))
# [radius of the tyre, lip, inner wall, outer wall, edge of the rim as a share]
static func shape(n: Node3D, w: MeshInstance3D, i: int) -> Array:
	var r: float = n.get_meta("wheels")[i][1]
	if w.has_meta("rim"): var q: Vector4 = w.get_meta("rim"); return [r, q.y, q.z, q.w, q.x]
	var b := w.get_aabb(); var side := signf(w.position.x); var x := [b.position.x * side, b.end.x * side]; x.sort(); return [r, x[1] - 0.012, x[0], x[1], 0.72]
static func put(w: MeshInstance3D, i: int, r: float, x: float, pad: bool, colour: Color) -> void:
	var side := signf(w.position.x); var d := w.get_node_or_null("Rotor") as MeshInstance3D; var fine: bool = Prefs.d.quality > 0
	if not steel: steel = ShaderMaterial.new(); steel.shader = preload("res://visual/disc.gdshader")
	if not discs.has(fine): discs[fine] = _disc(40 if fine else 18)
	if not d: d = Build.add(w, discs[fine], steel); d.name = "Rotor"; d.visibility_range_end = REACH; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; d.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	d.position.x = side * x; d.scale = Vector3.ONE * r; d.rotation.y = 0.0 if side > 0 else PI
	if not pad: return
	var c := w.get_node_or_null("Carrier") as Node3D
	if not c: c = Node3D.new(); c.name = "Carrier"; w.add_child(c)
	var p := c.get_node_or_null("Pad") as MeshInstance3D
	if not p: p = Build.add(c, caliper(fine), null); p.name = "Pad"; p.visibility_range_end = REACH; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	p.position.x = side * x; p.scale = Vector3.ONE * r; p.rotation = Vector3(0, 0.0 if side > 0 else PI, 0)
	if (i < 2) != (side > 0): p.rotate_object_local(Vector3.RIGHT, PI)   # behind the axle in front, before it at the back
	p.rotate_object_local(Vector3.RIGHT, -0.22)
	p.set_surface_override_material(0, paint(colour))
static func paint(c: Color) -> StandardMaterial3D: return Build.flat(c, 0.34, 0.25)
static func _disc(steps: int) -> ArrayMesh:
	var b := preload("res://visual/rims.gd").new(); b.lathe("face", [[-0.045, 0.52], [-0.045, 1.0], [0.045, 1.0], [0.045, 0.54], [0.085, 0.50], [0.095, 0.47], [0.095, 0.0]], steps); return b._mesh()
# the caliper, for a disc of radius 1: a bridge over the edge of the disc with two pistons, a window and its bolts; the middle of it at +z
static func caliper(fine: bool) -> ArrayMesh:
	if pads.has(fine): return pads[fine]
	var b := preload("res://visual/rims.gd").new(); b.fine = fine; var steps := 12 if fine else 4; var H := 0.44
	var sec := func(u: float) -> Array:   # across: from the inner side over the top to the face
		var e := smoothstep(0.0, 0.16, minf(u, 1.0 - u)); var o := []; var a := lerpf(-H, H, u) + PI * 0.5
		for q in [[-0.20, 0.62], [-0.23, 0.70], [-0.23, 0.98], [-0.16, 1.10], [0.10, 1.10], [0.20, 1.03], [0.235, 0.92], [0.235, 0.74], [0.20, 0.64], [0.07, 0.62]]: o.append(b.pol(q[0] * lerpf(0.62, 1.0, e), lerpf(0.86, q[1], lerpf(0.66, 1.0, e)), a))
		return o
	for j in steps:
		var A: Array = sec.call(float(j) / steps); var B: Array = sec.call(float(j + 1) / steps); var mid := (A[0] + A[4] + A[7] + B[0] + B[4] + B[7]) / 6.0 as Vector3
		for k in A.size() - 1: var g: Vector3 = (A[k + 1] - A[k]).cross(B[k] - A[k]).normalized(); g = g if g.dot(A[k] - mid) > 0.0 else -g; b._quad("face", A[k], A[k + 1], B[k + 1], B[k], g, g, g, g)
	for u: float in [0.0, 1.0]:
		var A: Array = sec.call(u); var g: Vector3 = (b.pol(0, 0.86, PI * 0.5 + (H if u > 0.5 else -H) * 1.2) - b.pol(0, 0.86, PI * 0.5)).normalized()
		for k in range(1, A.size() - 1): b._tri("face", A[0], A[k], A[k + 1], g, g, g)
	for a: float in [-0.19, 0.19]:
		b.lathe("face", [[0.225, 0.125], [0.262, 0.115], [0.268, 0.100], [0.268, 0.0]], 18 if fine else 6, b.pol(0, 0.83, PI * 0.5 + a))
		if fine: b.lathe("dark", [[0.2695, 0.060], [0.2695, 0.0]], 12, b.pol(0, 0.83, PI * 0.5 + a))
	for a: float in ([-0.37, 0.37] if fine else []): b.lathe("polish", [[0.10, 0.040], [0.20, 0.040], [0.215, 0.028], [0.215, 0.0]], 6, b.pol(0, 0.80, PI * 0.5 + a))
	var m: ArrayMesh = b._mesh()
	for i in m.get_surface_count(): m.surface_set_material(i, {"face": paint(Color.WHITE), "polish": Build.flat(Color(0.6, 0.6, 0.62), 0.3, 0.8), "dark": Build.flat(Color(0.03, 0.03, 0.032), 0.5, 0.2)}[m.surface_get_name(i)])
	pads[fine] = m; return m
