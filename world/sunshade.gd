class_name SunShade
# The light level of the phone way of drawing has no sun shadows. What stands still throws a painted one: monorail, its piers, lamp posts, palms and trees.
# Flat pieces on the ground, joined with everything else, so they cost a few draw calls. Only right for the sun of the ordinary day, so only shown then.
const LONG := 2.85               # metres of shadow for each metre of height (the sun stands 19 degrees high)
static var mat: ShaderMaterial
static func used() -> bool: return RenderingServer.get_current_rendering_method() == "mobile"
static func show_() -> void: if mat: mat.set_shader_parameter("on", 1.0 if Prefs.d.quality == 0 and Weather.kind == 0 else 0.0)
static func away() -> Vector3: var a := deg_to_rad(128.0); return Vector3(sin(a), 0, cos(a))   # from the sun, see SUN_FROM_LEFT
static func build(w: Node3D) -> void:
	if not used(): return
	if not mat: mat = Build.shader("res://shaders/sunshade.gdshader", {"noise": w.noise})
	show_(); var st: SurfaceTool = w.start(); var d := away(); var r := Vector3(d.z, 0, -d.x); var y := Vector3.UP * 0.155
	st.set_normal(Vector3.UP)
	var strip := func(a: Vector3, b: Vector3, side: Vector3, kind: float) -> void:
		st.set_color(Color(kind, absf(fmod(a.x * 0.37 + a.z * 0.11, 1.0)), 0)); Build.quad(st, a - side, b - side, b + side, a + side, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0))
	var raised := Array(w.up).any(func(h): return h > 0.3)   # on the bridges the ground is somewhere else
	for q: Array in w.W.lamps: if q.size() < 5 or q[4] < 0.3: var o: Vector3 = w.v3(q) + y; strip.call(o, o + d * 12.0 * LONG, r * 0.16, 0.0)
	for g in [[w.W.palms, 5.6, 2.3, 0.22], [w.W.trees, 3.2, 1.9, 0.16], [w.W.ball, 1.9, 1.0, 0.1]]:
		for q: Array in g[0]:
			var o: Vector3 = w.v3(q) + y; var top: Vector3 = o + d * g[1] * LONG; var half: Vector3 = d * g[2] * 1.9
			strip.call(o, top, r * g[3], 0.0); strip.call(top - half, top + half, r * g[2], 1.0)
	if not raised:
		for q: Array in w.W.piers: var o := Vector3(q[0], 0, q[1]) + y; strip.call(o, o + d * q[4] * LONG, r * 1.1, 0.0)
		for b: Array in w.W.beams:
			for i in b.size() - 1:
				var p: Vector3 = Vector3(b[i][0], 0, b[i][2]) + y + d * (b[i][1] + 1.2) * LONG; var n: Vector3 = Vector3(b[i + 1][0], 0, b[i + 1][2]) + y + d * (b[i + 1][1] + 1.2) * LONG
				var t: Vector3 = (n - p).normalized(); var side: Vector3 = d * 2.1 * LONG * 0.5   # the beam is 2.1 m deep
				if absf(t.dot(d)) > 0.97: side = r * 0.5
				st.set_color(Color(0, 0, 0)); Build.quad(st, p - side, n - side, n + side, p + side, Vector2(0, 0.5), Vector2(0, 0.5), Vector2(1, 0.5), Vector2(1, 0.5))
	var m: MeshInstance3D = w.done(st, mat, 340.0, false); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
