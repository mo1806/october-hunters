class_name Cabin extends Node3D
# The inside of a car, after the real one: data/cabins.json says what each has (tools/cabin_conf.py), assets/cabin holds its drawn panels
# (tools/cabin_art.py). Dashboard, live dials, turning steering wheel, seats, doors, console, roof, pillars, mirror, built to the size of each car.
# Car space: nose to -z. S = hip point of the front seats (x is taken as half the distance between them).
var wheel: Node3D
var lever: Node3D
var hang: Node3D                # what swings under the mirror
var dials: SubViewport
var dial_mat: StandardMaterial3D
var gauge: Gauge
var sides: Array = []           # the two outside mirrors, only for the person inside
var glass: MeshInstance3D
var v := {}
const Dash := preload("res://vehicles/dash.gd")   # dashboards after photographs of the real cars
static var conf := {}
static var mirrors := true
static var mat := {}
static var soft_cache := {}
static var dyed := {}
static func about(id: String) -> Dictionary:
	if conf.is_empty(): conf = JSON.parse_string(FileAccess.get_file_as_string("res://data/cabins.json"))
	return conf.get(id, conf.cerato)
static func tone(a: Array) -> Color: return Color(a[0] / 255.0, a[1] / 255.0, a[2] / 255.0).srgb_to_linear()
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
static func tube(r0: float, r1: float, h: float, n := 20) -> CylinderMesh:
	var k := [r0, r1, h, n]
	if soft_cache.has(k): return soft_cache[k]
	var c := CylinderMesh.new(); c.top_radius = r0; c.bottom_radius = r1; c.height = h; c.radial_segments = n; c.rings = 1; soft_cache[k] = c; return c
static func ring(r: float, th: float, n := 40, m := 10) -> TorusMesh:
	var k := ["ring", r, th, n]
	if soft_cache.has(k): return soft_cache[k]
	var t := TorusMesh.new(); t.inner_radius = r - th; t.outer_radius = r + th; t.rings = n; t.ring_segments = m; soft_cache[k] = t; return t
# the mesh with its colour and its material number in the corners, so that the whole inside is one draw
static func dye(m: Mesh, kind: int, c: Color) -> Mesh:
	var k := [m, kind, c]
	if dyed.has(k): return dyed[k]
	var a: Array = m.get_mesh_arrays() if m is PrimitiveMesh else m.surface_get_arrays(0); var n: int = a[Mesh.ARRAY_VERTEX].size(); var o := []; o.resize(Mesh.ARRAY_MAX)
	for x in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]: o[x] = a[x]
	var cc := PackedColorArray(); cc.resize(n); cc.fill(c); var u := PackedVector2Array(); u.resize(n); u.fill(Vector2(kind, 0)); o[Mesh.ARRAY_COLOR] = cc; o[Mesh.ARRAY_TEX_UV2] = u
	var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); dyed[k] = r; return r
const AT := {"radio": Rect2(0, 0, 640, 360), "slot": Rect2(0, 56, 640, 236), "clim": Rect2(0, 360, 640, 240), "row": Rect2(0, 600, 640, 120), "door": Rect2(0, 720, 384, 280), "gate": Rect2(640, 0, 256, 384), "badge": Rect2(640, 384, 256, 256), "left": Rect2(640, 640, 128, 256), "right": Rect2(768, 640, 128, 256), "word": Rect2(384, 720, 256, 64), "air": Rect2(384, 800, 256, 128), "sign": Rect2(896, 0, 128, 128)}
static func sheet(what: String, w: float, glow: float) -> ArrayMesh:   # a piece of the drawn panels, w metres wide, facing +z
	var k := ["art", what, w, glow]
	if soft_cache.has(k): return soft_cache[k]
	var r: Rect2 = AT[what]; var h := w * r.size.y / r.size.x; var u := r.position / 1024.0; var e := r.end / 1024.0; var o := []; o.resize(Mesh.ARRAY_MAX); var c := Color(glow, 1.0 if what in ["badge", "sign"] else 0.0, 0)
	o[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-w, h, 0) * 0.5, Vector3(w, h, 0) * 0.5, Vector3(w, -h, 0) * 0.5, Vector3(-w, -h, 0) * 0.5]); o[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	o[Mesh.ARRAY_TEX_UV] = PackedVector2Array([u, Vector2(e.x, u.y), e, Vector2(u.x, e.y)]); o[Mesh.ARRAY_COLOR] = PackedColorArray([c, c, c, c]); o[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); soft_cache[k] = m; return m
static func tall(what: String, w: float) -> float: return w * AT[what].size.y / AT[what].size.x
var bag := {}                   # material -> SurfaceTool
var fine := false               # small parts, only drawn from close by
var hollow: Array = []          # where the car's own model must not show inside, for shaders/car_in.gdshader
var skin: ShaderMaterial        # the one material of everything inside
var hand: ShaderMaterial        # the same on parts that move
var art: ShaderMaterial
func put(m: Mesh, kind: int, c: Color, t: Transform3D) -> void:
	var k := [skin, fine]
	if not bag.has(k): bag[k] = SurfaceTool.new()
	(bag[k] as SurfaceTool).append_from(dye(m, kind, c), 0, t)
func box(c: Vector3, h: Vector3, r: float, kind: int, col: Color, turn_ := Vector3.ZERO, n := 5) -> void: put(soft(h, r, n), kind, col, Transform3D(Basis.from_euler(turn_), c))
func pic(what: String, w: float, c: Vector3, glow := 0.25, turn_ := Vector3.ZERO) -> void:
	var k := [art, true]
	if not bag.has(k): bag[k] = SurfaceTool.new()
	(bag[k] as SurfaceTool).append_from(sheet(what, w, glow), 0, Transform3D(Basis.from_euler(turn_), c))
func rod(a: Vector3, b: Vector3, r: float, kind: int, col: Color, n := 10) -> void:
	var y := (b - a).normalized(); var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); put(tube(r, r, 1.0, n), kind, col, Transform3D(Basis(x, (b - a), x.cross(y)), (a + b) * 0.5))
func beam(a: Vector3, b: Vector3, hw: float, hd: float, kind: int, col: Color) -> void:   # a soft bar from a to b
	var z := (b - a); var l := z.length(); put(soft(Vector3(hw, hd, l * 0.5 + 0.01), minf(hw, hd), 3), kind, col, Transform3D(Basis.looking_at(z / l), (a + b) * 0.5))
func own(node: Node3D, m: Mesh, kind: int, c: Color, t: Transform3D) -> void:   # a part of something that moves
	var i := MeshInstance3D.new(); i.mesh = dye(m, kind, c) if kind >= 0 and kind < 99 else m; i.material_override = hand if kind >= 0 else art; i.transform = t; i.visibility_range_end = 20.0; i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(i)
# where the windscreen stands, from the car's own glass: [bottom corner, top corner, top middle, slope, start]: z = start + slope * y in the middle
static var screens := {}
static func screen(n: Node3D, id: String, S: Vector3) -> Array:
	if screens.has(id): return screens[id]
	var fix: Array = about(id).get("glass", [])   # models whose glass is in odd pieces
	var pts := PackedVector3Array(); var lim := absf((n.get_meta("wheels") as Array)[0][0].x) + 0.05
	for m in n.get_children():
		if not (m is MeshInstance3D) or m.name in ["Far", "Shade"]: continue
		for i in m.mesh.get_surface_count():
			var a: Material = m.mesh.surface_get_material(i)
			if not a or a.get_meta("kind", "") != "glass": continue
			var arr: Array = m.mesh.surface_get_arrays(i); var V: PackedVector3Array = arr[0]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size() - 2, 3):
				var p: Vector3 = m.transform * V[ix[t]]; var q: Vector3 = m.transform * V[ix[t + 1]]; var r: Vector3 = m.transform * V[ix[t + 2]]; var g := (p + q + r) / 3.0; var nn := (q - p).cross(r - p)
				if nn.length() < 1e-9 or g.z > S.z + 0.05 or g.z < S.z - 1.45 or g.y < S.y + 0.25 or absf(nn.x) > nn.length() * 0.60: continue
				pts.append_array([p, q, r])
	var B := Vector3(0.68, S.y + 0.42, S.z - 0.95); var T := Vector3(0.54, S.y + 0.82, S.z - 0.38); var M := Vector3(0, S.y + 0.84, S.z - 0.40); var lo := INF; var hi := -INF
	for p in pts:
		if absf(p.x) < 0.30: lo = minf(lo, p.y); hi = maxf(hi, p.y)
	if hi - lo > 0.22:
		var za := 0.0; var na := 0; var zb := 0.0; var nb := 0
		for p in pts:
			if absf(p.x) > 0.30: continue
			if p.y > lerpf(lo, hi, 0.8): za += p.z; na += 1
			elif p.y < lerpf(lo, hi, 0.2): zb += p.z; nb += 1
		if na and nb:
			M = Vector3(0, hi, za / na); var k := (M.z - zb / nb) / (hi - lo) * 1.1; var st := M.z - k * (hi - 0.05); var xb := 0.0; var xt := 0.0
			for p in pts:
				var e := p.z - (st + k * p.y)
				if e < -0.10 or e > 0.34: continue
				var x := absf(p.x); var h := (p.y - lo) / (hi - lo)
				if h < 0.22 and x > xb and x < lim: xb = x; B = Vector3(x, p.y, p.z)
				elif h > 0.84 and x > xt and x < lim - 0.06: xt = x; T = Vector3(x, p.y, p.z)
	if fix.size() == 6: B = Vector3(fix[0], fix[1], fix[2]); T = Vector3(fix[3], fix[4], fix[5])
	var sl := (M.z - B.z + 0.12) / maxf(0.1, M.y - B.y); screens[id] = [B, T, M, sl, M.z - sl * M.y]; return screens[id]

func _hood(x: float, sx: float) -> float:   # how high the cover over the dials stands at x
	var d := absf(x + sx)
	match v.hood:
		"twin": var u := minf(absf(x + sx - 0.084), absf(x + sx + 0.084)) / 0.100; return 0.072 * pow(maxf(0.0, 1.0 - u * u), 0.45)
		"three": var u := d / 0.105; var q := (d - 0.128) / 0.078; return maxf(0.078 * pow(maxf(0.0, 1.0 - u * u), 0.42), 0.054 * pow(maxf(0.0, 1.0 - q * q), 0.42))
		"box": return 0.072 * (1.0 - smoothstep(0.188, 0.200, d))
		"wide": return 0.022 * smoothstep(-sx - 0.23, -sx - 0.19, x) * (1.0 - smoothstep(0.13, 0.18, x))
		"low": return (0.105 if v.has("high") else 0.050) * (1.0 - smoothstep(0.13, 0.22, d))
	return (0.062 + v.get("rise", 0.0)) * (1.0 - smoothstep(0.155, 0.215, d))
var foot := PackedVector3Array()   # the foot of the windscreen, left to right: the dashboard climbs to it
func _foot(x: float) -> Vector3:
	if foot.is_empty(): return Vector3(x, 0, 0)
	var u := clampf((x - foot[0].x) / (foot[-1].x - foot[0].x), 0.0, 1.0) * (foot.size() - 1); var i := mini(int(u), foot.size() - 2); return foot[i].lerp(foot[i + 1], u - i)
func _crest(x: float, t: float, sx: float, top: float, z0: float) -> Vector3:   # top of the dashboard: t 0 over the dials, 1 at the glass
	var f := _foot(x); var z := lerpf(-0.66, f.z - z0, t); var hh := _hood(x, sx) * smoothstep(-0.95, -0.66, z) * (1.0 - t * t)
	return Vector3(lerpf(x, f.x, smoothstep(0.0, 1.0, t)), lerpf(top + hh, f.y, pow(t, 1.35)), z0 + z)
func _on_dash(x: float, z: float, sx: float, top: float, z0: float) -> Vector2:   # height there, and how steep it climbs
	var f := _foot(x); var t := clampf((z - z0 + 0.66) / minf(-0.02, f.z - z0 + 0.66), 0.0, 1.0); var a := _crest(x, maxf(0.0, t - 0.1), sx, top, z0); var b := _crest(x, minf(1.0, t + 0.1), sx, top, z0)
	return Vector2(_crest(x, t, sx, top, z0).y, atan2(b.y - a.y, maxf(0.01, a.z - b.z)))
var own_in: MeshInstance3D       # the inside the model itself came with (tools/own_inside.gd): only its wheel and its mirror are ours to move
var rim: MeshInstance3D
var rim_at: Basis
func _own_build(n: Node3D, id: String) -> void:
	own_in = n.get_node("Inside"); rim = n.get_node_or_null("Steer"); var S := Car.seat_of(n, id)
	if rim: rim_at = rim.transform.basis
	for m in [own_in, rim]:
		if m: m.visibility_range_end = 30.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not n.has_meta("glass_at"): return
	var g: AABB = n.get_meta("glass_at"); var c := g.get_center(); var mq := QuadMesh.new(); mq.size = Vector2(g.size.x, g.size.y); var mir := stuff(Color(0.75, 0.78, 0.80), 0.03, 0.0, 1.0); mir.metallic = 1.0; var eye := S + Vector3(-2.0 * S.x, 0.62, -0.10)
	glass = MeshInstance3D.new(); glass.mesh = mq; glass.material_override = mir; glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; glass.visibility_range_end = 12.0; add_child(glass); glass.position = Vector3(c.x, c.y, g.end.z + 0.004)
	glass.rotation.y = -atan2(g.size.z, g.size.x) * (1.0 if eye.x > c.x else -1.0) * -1.0
func build(n: Node3D, id: String) -> void:
	if n.has_node("Inside"): _own_build(n, id); return
	var real := Dash.has(id); var how := Dash.about(id); set_meta("id", id)
	v = about(id); var S := Car.seat_of(n, id); var W: Array = n.get_meta("wheels"); var w := minf(absf(W[0][0].x), absf(W[2][0].x)) - 0.03; var fl := 0.17; var sx := S.x; var top := S.y + 0.415; var z0 := S.z
	var up := tone(v.up); var low := tone(v.low); var ins := tone(v.ins) * (0.62 if v.insk == 8 else 1.0); var ik := int(v.insk); var seat := tone(v.seat); var seat2 := tone(v.seat2) * (0.62 if v.brand in ["mitsubishi", "mazda", "suzuki"] else 1.0); var sk := int(v.seatk); var roof := tone(v.roof); var lit := tone(v.lit)
	var black := Color(0.012, 0.012, 0.013); var dark := Color(0.022, 0.022, 0.024); var steel := Color(0.60, 0.60, 0.62); var rug := low.lerp(black, 0.6) * 0.8; var old: bool = v.thin == 1; var uk := 1 if not old and v.brand in ["bmw", "mercedes", "mazda", "peugeot"] else 0
	if not mat.has(id):
		if not mat.has("noise"): mat["noise"] = Build.noise()
		stuff(Color.BLACK, 0.5, 0.1, 1.0)
		var p := {"grain": mat["grain"], "noise": mat["noise"]}; var a := Build.shader("res://shaders/cabin.gdshader", p); a.set_shader_parameter("low", fl); a.set_shader_parameter("high", S.y + 0.12)
		mat[id] = [a, Build.shader("res://shaders/cabin.gdshader", p), Build.shader("res://shaders/cabin_art.gdshader", {"art": load("res://assets/cabin/%s.webp" % id)})]
	skin = mat[id][0]; hand = mat[id][1]; art = mat[id][2]
	# ---- dashboard: one skin swept from door to door, upper and lower colour, with the cover over the dials ----
	var prof := [Vector2(-1.16, 0.05), Vector2(-1.02, 0.02), Vector2(-0.86, 0.005), Vector2(-0.70, 0.0), Vector2(-0.625, -0.004), Vector2(-0.595, -0.016), Vector2(-0.580, -0.040), Vector2(-0.583, -0.075), Vector2(-0.585, -0.092), Vector2(-0.592, -0.12), Vector2(-0.602, -0.17), Vector2(-0.612, -0.215), Vector2(-0.625, -0.245), Vector2(-0.66, -0.265), Vector2(-0.80, -0.27)]
	var trim: ArrayMesh = load("res://assets/cabin/%s_trim.res" % id) if ResourceLoader.exists("res://assets/cabin/%s_trim.res" % id) else null
	foot = trim.get_meta("base").duplicate() if trim else PackedVector3Array([Vector3(-w, top + 0.06, z0 - 1.05), Vector3(w, top + 0.06, z0 - 1.05)])
	const RUN := [1.0, 0.88, 0.75, 0.62, 0.48, 0.35, 0.22, 0.10, 0.0]
	var N := 110; var K := prof.size(); var R := RUN.size(); var kh := R + 5; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for half in 2:   # above and below the line where the colour changes
		for i in N + 1:
			var x := lerpf(-w - 0.03, w + 0.03, float(i) / N); var hh := _hood(x, sx); var hd := clampf(hh / 0.05, 0.0, 1.0) if v.hood != "wide" else 0.0; var ctr := 1.0 - (smoothstep(0.125, 0.150, absf(x)) if not real else smoothstep(how.get("sw", 14.0) * 0.01, how.get("sw", 14.0) * 0.01 + 0.03, absf(x))); var scoop := smoothstep(0.16, 0.26, x) * (1.0 - smoothstep(w - 0.10, w, x)) if not real else 0.0
			if half == 0:
				for t: float in RUN: st.set_smooth_group(0); st.set_color(up); st.set_uv2(Vector2(uk, 0)); st.add_vertex(_crest(x, t, sx, top, z0))
			for k in (range(4, 9) if half == 0 else range(8, K)):
				var p: Vector2 = prof[k]; var rise := smoothstep(-0.95, -0.66, p.x) * (1.0 if k < 7 else 0.0); var y := p.y + hh * rise; var z := p.x + (hd * 0.045 if k in [4, 5, 6] else 0.0) - (hd * 0.030 if k in [7, 8, 9, 10] else 0.0) + ctr * 0.022 * (1.0 if k > 5 and k < 13 else 0.0) - scoop * 0.020 * (1.0 if k in [8, 9, 10] else 0.0)
				if hd > 0.35 and absf(x + sx) < 0.195:   # under the cover the skin goes back, behind the dials
					if k == 6: y = hh - 0.022; z = -0.632
					elif k == 7: y = -0.098; z = -0.630
					elif k == 8 and half == 0: y = -0.102; z = -0.600
				st.set_smooth_group(half); st.set_color(up if half == 0 else low); st.set_uv2(Vector2(uk if half == 0 else 0, 0)); st.add_vertex(Vector3(x, top + y, z0 + z))
		var kk := kh if half == 0 else K - 8; var base := 0 if half == 0 else (N + 1) * kh
		for i in N:
			for k in kk - 1: var a := base + i * kk + k; var b := a + kk; st.add_index(a); st.add_index(b); st.add_index(a + 1); st.add_index(b); st.add_index(b + 1); st.add_index(a + 1)
	st.generate_normals(); var dash := MeshInstance3D.new(); dash.mesh = st.commit(); dash.material_override = skin; dash.visibility_range_end = 30.0; dash.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dash)
	if foot[-1].z > z0 - 0.66:   # a glass that reaches far back at its ends: close the corner up to the side
		for e in [-1.0, 1.0]:
			var co := SurfaceTool.new(); co.begin(Mesh.PRIMITIVE_TRIANGLES)
			for t: float in RUN: var c := _crest(e * (w + 0.03), t, sx, top, z0); co.add_vertex(c); co.add_vertex(c + Vector3(e * 0.10, 0, 0))
			for i in (RUN.size() - 1) * 2: for q in ([i, i + 2, i + 1] if i % 2 == int(e < 0) else [i, i + 1, i + 2]): co.add_index(q)
			co.generate_normals(); var cm := co.commit(); put(cm, uk, up, Transform3D()); dyed.erase([cm, uk, up])
	# ---- dials ----
	var wide: bool = v.hood == "wide"; var lift := 0.040 if v.has("high") else (0.066 if wide else 0.0); dial_mat = StandardMaterial3D.new(); dial_mat.albedo_color = Color(0.01, 0.01, 0.012); dial_mat.roughness = 0.45; dial_mat.metallic_specular = 0.08; var q := QuadMesh.new(); q.size = Vector2(0.30, 0.1165) if wide else Vector2(0.33, 0.128); var qm := MeshInstance3D.new(); qm.mesh = q; qm.material_override = dial_mat; qm.position = Vector3(-sx, top - 0.032 + lift, z0 - 0.600); qm.rotation.x = -0.24; qm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; qm.visibility_range_end = 8.0; add_child(qm)
	if wide or v.has("high"): box(Vector3(-sx, top - 0.032 + lift, z0 - 0.612), Vector3(0.158, 0.066, 0.009), 0.008, 5, black, Vector3(-0.24, 0, 0))
	var f := z0 - 0.553; fine = true
	if not wide:
		for e in [-1.0, 1.0]: box(Vector3(-sx + e * 0.170, top - 0.030 + lift, z0 - 0.590), Vector3(0.006, 0.062, 0.014), 0.005, 5, black, Vector3(-0.24, 0, 0), 2)
	# ---- middle: vents, radio or screen, switches, climate ----
	var s3: bool = v.has("s3")   # JAC S3: drawn after photographs of the real one
	if not real: _face(top, f, z0, w, sx, ins, ik, low, steel, dark, black, s3, old)
	# ---- console, lever, handbrake ----
	fine = false; var con := maxf(0.385, S.y - 0.095); var ramp: bool = v.stack == "slope"
	box(Vector3(0, (fl + con) * 0.5 - 0.02, z0 - 0.05), Vector3(0.118, (con - fl) * 0.5, 0.60), 0.03, 0, low); box(Vector3(0, con - 0.006, z0 - 0.30), Vector3(0.098, 0.012, 0.24), 0.010, ik if ik != 0 else 0, ins if ik != 0 else low)
	if real: Dash.dress(self, id, S, w, top, con)
	if ramp: beam(Vector3(0, top - 0.295, f - 0.030), Vector3(0, con, z0 - 0.47), 0.112, 0.016, ik if ik in [5, 6, 7] else 0, ins if ik in [5, 6, 7] else low); box(Vector3(0, (con + top - 0.30) * 0.5 - 0.06, z0 - 0.62), Vector3(0.115, maxf(0.06, (top - 0.30 - con) * 0.5 + 0.06), 0.07), 0.03, 0, low)
	else: box(Vector3(0, (fl + top - 0.27) * 0.5, z0 - 0.66), Vector3(0.112, maxf(0.05, (top - 0.27 - fl) * 0.5), 0.05), 0.03, 0, low)
	fine = true; lever = Node3D.new(); lever.position = Vector3(0, con + 0.008, z0 - 0.36); add_child(lever)
	if v.gear == "man":
		for k in 4: put(ring(0.040 - k * 0.0075, 0.0065, 20, 6), 1, dark, Transform3D(Basis(), lever.position + Vector3(0, 0.008 + k * 0.013, 0)))
		put(tube(0.014, 0.040, 0.055, 16), 1, dark, Transform3D(Basis(), lever.position + Vector3(0, 0.026, 0))); own(lever, tube(0.006, 0.007, 0.13), 4, steel, Transform3D(Basis(), Vector3(0, 0.10, 0))); own(lever, soft(Vector3(0.022, 0.028, 0.022), 0.020), 1, dark, Transform3D(Basis(), Vector3(0, 0.175, 0))); own(lever, sheet("gate", 0.022, 0.1), -1, dark, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.2045, 0)))
	else:
		pic("gate", 0.088, lever.position + Vector3(0.018, 0.007, 0), 0.6, Vector3(-PI / 2, 0, 0))
		if s3:   # a leather boot and a drop shaped knob, black glass in a bright frame
			for k in 3: put(ring(0.023 - k * 0.0045, 0.0065, 20, 6), 1, dark, Transform3D(Basis(), lever.position + Vector3(0.032, 0.010 + k * 0.012, 0)))
			put(tube(0.012, 0.024, 0.042, 16), 1, dark, Transform3D(Basis(), lever.position + Vector3(0.032, 0.022, 0)))
			var kb := Basis(Vector3.RIGHT, -0.50); own(lever, tube(0.007, 0.009, 0.07), 0, dark, Transform3D(Basis(), Vector3(0.032, 0.055, 0))); own(lever, soft(Vector3(0.021, 0.034, 0.025), 0.019), 1, dark, Transform3D(kb, Vector3(0.032, 0.105, 0.004))); own(lever, soft(Vector3(0.0165, 0.027, 0.004), 0.004, 3), 8, steel, Transform3D(kb, Vector3(0.032, 0.117, 0.0220))); own(lever, soft(Vector3(0.0135, 0.0235, 0.004), 0.004, 3), 5, black, Transform3D(kb, Vector3(0.032, 0.118, 0.0238)))
		elif v.gear == "sport": own(lever, soft(Vector3(0.021, 0.036, 0.026), 0.018), 5, black, Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.012, 0.045, 0.01))); own(lever, soft(Vector3(0.022, 0.003, 0.027), 0.003, 2), 4, steel, Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.012, 0.020, 0.005)))
		else: own(lever, tube(0.007, 0.008, 0.10), 4, steel, Transform3D(Basis(), Vector3(0.012, 0.05, 0.0))); own(lever, soft(Vector3(0.019, 0.024, 0.034), 0.017), 1, dark, Transform3D(Basis(), Vector3(0.012, 0.115, 0.004))); own(lever, soft(Vector3(0.0195, 0.006, 0.006), 0.004, 2), 4, steel, Transform3D(Basis(), Vector3(-0.004, 0.118, 0.012)))
	for z in [-0.17, -0.085]: put(ring(0.038, 0.004, 24, 6), 4 if v.metal == 1 else 0, steel if v.metal == 1 else dark, Transform3D(Basis(), Vector3(-0.030 if v.hb == "lever" else 0.0, con + 0.008, z0 + z))); put(tube(0.036, 0.034, 0.002, 24), 11, black, Transform3D(Basis(), Vector3(-0.030 if v.hb == "lever" else 0.0, con + 0.0075, z0 + z)))
	if v.hb == "lever": rod(Vector3(0.062, con + 0.015, z0 + 0.10), Vector3(0.062, con + 0.062, z0 - 0.12), 0.013, 1, dark, 12); put(tube(0.007, 0.007, 0.014), 4, steel, Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.2), Vector3(0.062, con + 0.064, z0 - 0.130)))
	else: box(Vector3(0.055, con + 0.008, z0 - 0.21), Vector3(0.016, 0.006, 0.020), 0.005, 0, black, Vector3(0.2, 0, 0), 2)
	fine = false
	if v.arm == 1: box(Vector3(0, con + 0.055, z0 + 0.17), Vector3(0.080, 0.045, 0.17), 0.030, sk if sk != 10 else 1, seat); fine = true; box(Vector3(0, con + 0.050, z0 + 0.0), Vector3(0.020, 0.008, 0.006), 0.004, 0, dark, Vector3.ZERO, 2)
	if s3: pic("air", 0.074, Vector3(0, con + 0.1010, z0 + 0.075), 0.9, Vector3(-PI / 2, 0, 0))   # the air cleaner in the arm rest
	fine = false
	# ---- floor, foot room, pedals ----
	box(Vector3(0, fl - 0.020, z0 + 0.10), Vector3(w + 0.034, 0.008, 1.22), 0.004, 2, black, Vector3.ZERO, 1)   # seen from outside, under the sills: black, not the carpet
	for e in [-1.0, 1.0]: box(Vector3(e * (w + 0.030), fl + 0.06, z0 + 0.10), Vector3(0.004, 0.085, 1.22), 0.002, 2, black, Vector3.ZERO, 1)
	box(Vector3(0, fl - 0.005, z0 + 0.10), Vector3(w - 0.01, 0.005, 1.20), 0.004, 3, rug); box(Vector3(0, fl + 0.22, z0 - 1.06), Vector3(w - 0.06, 0.30, 0.02), 0.01, 3, rug, Vector3(-0.30, 0, 0))
	for e in [-1.0, 1.0]: beam(Vector3(e * (w - 0.10), (fl + top) * 0.5 - 0.06, z0 - 1.14), Vector3(e * (w + 0.01), (fl + top) * 0.5 - 0.06, z0 - 0.76), 0.018, (top - fl) * 0.5, 3, rug); box(Vector3(e * sx, fl + 0.006, z0 - 0.62), Vector3(0.21, 0.006, 0.26), 0.005, 11, black)
	if id == "fortuner":   # its file has no wheel wells: closed in black, or the red carpet shows behind the wheels
		var ws: Array = n.get_meta("wheels", [])
		for wq: Array in ws:
			var wc: Vector3 = wq[0]; var we := signf(wc.x); box(Vector3(wc.x - we * (wq[2] + 0.05), wc.y + 0.14, wc.z), Vector3(0.006, 0.34, wq[1] + 0.12), 0.004, 2, black, Vector3.ZERO, 1)
			box(Vector3(wc.x - we * 0.09, wc.y + wq[1] + 0.085, wc.z), Vector3(wq[2], 0.006, wq[1] * 0.55), 0.004, 2, black, Vector3.ZERO, 1)
		if ws.size() > 3: box(Vector3(0, ws[2][0].y + 0.10, ws[2][0].z + 0.30), Vector3(absf(ws[2][0].x) - 0.1, 0.008, 0.62), 0.004, 2, black, Vector3.ZERO, 1)
	if id == "amggt":   # wheel wells of the model leave slits beside the feet
		box(Vector3(0, fl + 0.22, z0 - 1.10), Vector3(w + 0.02, 0.32, 0.01), 0.005, 2, black, Vector3.ZERO, 1)
		for e in [-1.0, 1.0]: box(Vector3(e * (w + 0.025), fl + 0.22, z0 - 0.90), Vector3(0.008, 0.32, 0.22), 0.005, 2, black, Vector3.ZERO, 1)
	fine = true
	for p in [[-sx - 0.13, 0.036], [-sx - 0.01, 0.040], [-sx + 0.11, 0.022]]:
		if v.gear != "man" and p[0] < -sx - 0.1: continue
		box(Vector3(p[0], fl + 0.13, z0 - 0.84), Vector3(p[1], 0.036 if p[1] > 0.03 else 0.070, 0.008), 0.006, 8 if id in ["evo9", "lancermid", "x5m"] else 11, steel if id in ["evo9", "lancermid", "x5m"] else black, Vector3(-0.6, 0, 0), 2)
	fine = false; _seats(S, w, seat, seat2, sk, low, steel, old); _doors(S, w, fl, up, low, ins, ik, seat, seat2, sk, steel, dark, old)
	# ---- roof lining, pillars, visors, mirror ----
	var g := screen(n, id, S); var B: Vector3 = g[0]; var T: Vector3 = g[1]; var M: Vector3 = g[2]; var short := maxf(0.0, S.y + 0.885 - M.y); M.y += short; T.y += short; var back := z0 + 1.15; var ry := M.y - 0.012; var edge := minf(T.x, w - 0.02)
	if trim and roof.get_luminance() < 0.03: roof = roof.lerp(Color(0.05, 0.05, 0.053), 0.6)   # a black lining still shows its shape
	if trim:   # sides with an opening for every window, lining and rubber, cut to the glass of this very car (tools/cabin_trim.py)
		var te: Array = trim.get_meta("edge"); T = Vector3(te[0], te[1], te[2]); M = Vector3(0, te[3], te[4]); ry = _over(trim, M.z + 0.16) + 0.008; edge = te[0]
		for k in 3:
			var one := ArrayMesh.new(); one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trim.surface_get_arrays(k)); var kc: Color = [roof * 0.62 if not old else dark, roof, black][k]; put(one, 9 if k < 2 and not (old and k == 0) else 0, kc, Transform3D()); dyed.erase([one, 9 if k < 2 and not (old and k == 0) else 0, kc])
		var hol: Array = trim.get_meta("hol")   # under the glass our dashboard hides what the model has; in front of the glass stands its bonnet
		var gone: float = {"amggt": 0.24}.get(id, 0.0)   # ragged ends of the bonnet in front of the glass
		hollow = [Vector4(hol[0] - gone, hol[1], hol[2], hol[3]), Vector4(hol[4], hol[5], hol[6], hol[7]), Vector4(hol[8], hol[9] + 0.03, z0 - 1.45, z0 + 1.05)]
		if trim.get_surface_count() > 3:
			var pane := ArrayMesh.new(); pane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trim.surface_get_arrays(3)); var gi := MeshInstance3D.new(); gi.mesh = pane; gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gi.visibility_range_end = 60.0; add_child(gi)
			for m in n.get_children():
				if m is MeshInstance3D and m.mesh and not gi.material_override:
					for i in m.mesh.get_surface_count(): var a: Material = m.get_active_material(i); if a and a.get_meta("kind", "") == "glass": gi.material_override = a; break
		var vis := 0.075 if id == "carens" else 0.0   # its windscreen leans further back over the visors
		for e in [-1.0, 1.0]: rod(Vector3(e * (w - 0.02), S.y + 0.60, z0 + 0.32), Vector3(e * (w - 0.02), fl + 0.1, z0 + 0.36), 0.012, 2, black, 4); box(Vector3(e * sx, _over(trim, M.z + 0.125 + vis) - 0.012, M.z + 0.125 + vis), Vector3(0.150, 0.006, 0.066), 0.005, 9, roof, Vector3(0.05, 0, 0))
	else: _plain_roof(M, T, B, w, ry, edge, back, sx, z0, fl, S, roof, dark, black, old)
	fine = true; put(tube(0.018, 0.018, 0.012), 4, steel, Transform3D(Basis(), Vector3(0, ry - 0.030, M.z + 0.20))); box(Vector3(0, ry - 0.024, M.z + 0.22), Vector3(0.060, 0.008, 0.045), 0.007, 9, roof)
	var my := minf(S.y + 0.755, M.y - 0.075); var mz := lerpf(B.z, M.z, clampf((my - B.y) / maxf(0.05, M.y - B.y), 0.0, 1.0)) + 0.085; mz = clampf(mz, z0 - 0.66, z0 - 0.42); var mb := Basis.from_euler(Vector3(0.10, -0.22, 0))
	fine = false; put(soft(Vector3(0.115, 0.032, 0.012), 0.012, 4), 0, black, Transform3D(mb, Vector3(0, my, mz))); rod(Vector3(0, my + 0.02, mz - 0.01), Vector3(0, minf(ry, my + 0.065), mz - 0.035), 0.006, 0, black, 8)
	var mq := QuadMesh.new(); mq.size = Vector2(0.205, 0.045); var mir := stuff(Color(0.75, 0.78, 0.80), 0.03, 0.0, 1.0); mir.metallic = 1.0; glass = MeshInstance3D.new(); glass.mesh = mq; glass.material_override = mir; glass.transform = Transform3D(mb, Vector3(-0.0028, my, mz + 0.0135)); glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; glass.visibility_range_end = 12.0; add_child(glass)
	_toys(S, w, top, my, mz, low)
	for k in bag:
		var b := MeshInstance3D.new(); b.mesh = (bag[k] as SurfaceTool).commit(); b.material_override = k[0]; b.visibility_range_end = 5.0 if k[1] else 36.0; b.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b)
	bag.clear(); _wheel(Vector3(-sx, S.y + 0.30, z0 - 0.47), low, dark, black, steel, ins, ik, old)
func _face(top: float, f: float, z0: float, w: float, sx: float, ins: Color, ik: int, low: Color, steel: Color, dark: Color, black: Color, s3: bool, old: bool) -> void:   # the common dashboard
	var wide: bool = v.hood == "wide"
	fine = false; box(Vector3(0, top - 0.165, f - 0.018), Vector3(0.119, 0.140, 0.014), 0.012, ik if ik in [5, 6, 7, 8] else 0, ins if ik in [5, 6, 7, 8] else low); fine = true
	var y := top - 0.034; var tablet: bool = v.radio in ["tablet", "wide"]
	if s3: _s3_vents(y - 0.026, f, steel); y -= 0.056
	elif v.vent == "slim": box(Vector3(0, y - 0.014, f - 0.004), Vector3(0.106, 0.014, 0.006), 0.005, 0, black, Vector3.ZERO, 2); _slats(Vector3(0, y - 0.014, f + 0.003), 0.102, 0.012, 2, ins); y -= 0.034
	elif v.vent == "round":
		for x in [-0.060, 0.060]: _round(Vector3(x, y - 0.024, f), 0.040, ins)
		y -= 0.070
	else:
		for x in [-0.057, 0.057]: _vent(Vector3(x, y - 0.024, f), 0.050 if v.vent == "rect" else 0.044, 0.024, ins)
		y -= 0.054
	if not tablet:
		var what := "slot" if v.radio == "din1" else "radio"; var rh := tall(what, 0.192); pic(what, 0.192, Vector3(0, y - rh * 0.5, f + 0.001), 1.1 if v.radio == "nav" else 0.75); box(Vector3(0, y - rh * 0.5, f - 0.004), Vector3(0.100, rh * 0.5 + 0.004, 0.004), 0.003, 5, black, Vector3.ZERO, 2)
		if v.radio != "nav":
			for e in [-1.0, 1.0]: _knob(Vector3(e * 0.0786 if v.radio == "din2" else e * 0.0738, y - rh * (0.69 if v.radio == "din2" else 0.45), f + 0.006), 0.0095, dark, steel)
		y -= rh + 0.006
	elif wide:
		var c := Vector3(-0.052, top + 0.036, z0 - 0.606); box(c + Vector3(0, 0, -0.010), Vector3(0.160, 0.066, 0.008), 0.007, 5, black, Vector3(-0.24, -0.10, 0)); pic("radio", 0.216, c + Vector3(0.0, 0.0, 0.002), 1.3, Vector3(-0.24, -0.10, 0))
	else:
		var c := Vector3(0, top + 0.048, z0 - 0.632); fine = false; box(c + Vector3(0, 0, -0.008), Vector3(0.114, 0.065, 0.008), 0.007, 5, black, Vector3(-0.16, -0.10, 0)); if s3: box(c + Vector3(0, 0, -0.0125), Vector3(0.1185, 0.069, 0.008), 0.008, 8, steel, Vector3(-0.16, -0.10, 0))
		box(c + Vector3(0, -0.06, -0.03), Vector3(0.05, 0.03, 0.02), 0.01, 0, dark); fine = true; pic("radio", 0.212, c + Vector3(0, 0, 0.0025), 1.3, Vector3(-0.16, -0.10, 0))
	pic("row", 0.180, Vector3(0, y - 0.017, f + 0.001), 0.3); y -= 0.038; var ch := tall("clim", 0.192); pic("clim", 0.192, Vector3(0, y - ch * 0.5, f + 0.001), 0.35); var cy := y - ch * 112.0 / 240.0
	if v.clim == "knob3":
		for x in [-0.0624, 0.0, 0.0624]: _knob(Vector3(x, cy, f + 0.008), 0.0175, dark, steel)
	elif s3:
		for x in [-0.0702, 0.0702]: _knob(Vector3(x, y - ch * 0.46, f + 0.006), 0.0150, dark, steel)
		_s3_trim(y, y - ch, f, top, w, sx, steel, black)
	elif v.clim == "digital":
		for x in [-0.0702, 0.0702]: _knob(Vector3(x, y - ch * 0.30, f + 0.006), 0.0120, dark, steel)
	y -= ch
	# ---- both ends and the passenger side ----
	for e in [-1.0, 1.0]:
		var p := Vector3(e * (w - 0.085), top - 0.070, f - 0.030)
		if v.vent == "round": _round(p, 0.040, ins)
		elif v.vent == "slim": box(p, Vector3(0.062, 0.015, 0.006), 0.005, 0, black, Vector3.ZERO, 2); _slats(p + Vector3(0, 0, 0.007), 0.058, 0.012, 2, ins)
		else: _vent(p, 0.048, 0.024, ins)
		if s3:
			for o: float in [-1.0, 1.0]: box(p + Vector3(0, o * 0.029, 0.004), Vector3(0.056, 0.0018, 0.004), 0.0015, 4, steel, Vector3.ZERO, 1); box(p + Vector3(o * 0.055, 0, 0.004), Vector3(0.0018, 0.029, 0.004), 0.0015, 4, steel, Vector3.ZERO, 1)
	fine = false; var xa := 0.135; var xb := w - 0.150
	if s3: pass
	elif not old or v.insk == 6: box(Vector3((xa + xb) * 0.5, top - 0.088, f - 0.034), Vector3((xb - xa) * 0.5, 0.013, 0.006), 0.005, ik, ins); box(Vector3(-w + 0.068, top - 0.114, f - 0.034), Vector3(0.060, 0.010, 0.005), 0.004, ik, ins)
	fine = true; box(Vector3(sx, top - (0.172 if not s3 else 0.215), f - 0.047), Vector3(0.175, 0.052 if not s3 else 0.034, 0.008), 0.008, 0, low); if not s3: box(Vector3(sx, top - 0.130, f - 0.036), Vector3(0.030, 0.007, 0.004), 0.003, 4 if v.metal == 1 else 0, steel if v.metal == 1 else dark, Vector3.ZERO, 2); pic("word", 0.055, Vector3(sx + 0.10, top - 0.100 + (0.045 if v.insk != 0 else 0.0), f - 0.0265), 0.05)
	if old: box(Vector3(sx, top - 0.055, f - 0.034), Vector3(0.20, 0.0025, 0.003), 0.002, 4, steel, Vector3.ZERO, 1)
	box(Vector3(-sx + 0.205, top - 0.150, f - 0.040), Vector3(0.016, 0.016, 0.006), 0.006, 4, steel, Vector3.ZERO, 2)   # key or start button
	box(Vector3(-sx - 0.21, top - 0.165, f - 0.045), Vector3(0.050, 0.022, 0.005), 0.004, 0, dark, Vector3.ZERO, 2); put(tube(0.014, 0.016, 0.014), 0, dark, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-sx - 0.225, top - 0.165, f - 0.036)))   # light switch
func _over(m: ArrayMesh, z: float) -> float:   # height of the lining above the middle of the car
	var y := 9.0
	for p in m.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]: if absf(p.x) < 0.14 and absf(p.z - z) < 0.06: y = minf(y, p.y)
	return y
func _plain_roof(M: Vector3, T: Vector3, B: Vector3, w: float, ry: float, edge: float, back: float, sx: float, z0: float, fl: float, S: Vector3, roof: Color, dark: Color, black: Color, old: bool) -> void:
	var lin := SurfaceTool.new(); lin.begin(Mesh.PRIMITIVE_TRIANGLES)   # the lining: a shallow arch from the windscreen to the back
	for i in 13:
		for k in 5:
			var a := lerpf(-1.0, 1.0, i / 12.0); var t := k / 4.0; lin.set_normal(Vector3(a * 0.3, -1, 0).normalized()); lin.add_vertex(Vector3(a * edge, ry - a * a * 0.045 + sin(t * PI) * 0.018 - t * t * 0.03, lerpf(M.z + 0.02 + a * a * (T.z - M.z), back, t)))
	for i in 12:
		for k in 4: var a := i * 5 + k; lin.add_index(a); lin.add_index(a + 1); lin.add_index(a + 5); lin.add_index(a + 1); lin.add_index(a + 6); lin.add_index(a + 5)
	var lm := lin.commit(); put(lm, 9, roof, Transform3D()); dyed.erase([lm, 9, roof])
	box(Vector3(0, ry - 0.008, M.z + 0.03), Vector3(edge - 0.10, 0.012, 0.028), 0.011, 9, roof)
	for e in [-1.0, 1.0]:
		var pb := Vector3(e * (B.x - 0.022), B.y - 0.03, B.z + 0.045); var pt := Vector3(e * (T.x - 0.012), T.y - 0.012, T.z + 0.045); beam(pb, pt, v.get("pillar", 0.026), 0.016, 9 if not old else 0, roof * 0.55 if not old else dark)
		beam(pt, Vector3(e * (T.x + 0.01), T.y - 0.02, back), 0.014, 0.018, 9, roof * 0.55)   # along the doors
		rod(Vector3(e * (w - 0.02), S.y + 0.60, z0 + 0.32), Vector3(e * (w - 0.02), fl + 0.1, z0 + 0.36), 0.012, 2, black, 4)   # belt
		box(Vector3(e * sx, ry - 0.022, M.z + 0.125), Vector3(0.150, 0.006, 0.066), 0.005, 9, roof, Vector3(0.05, 0, 0))
func _s3_vents(y: float, f: float, steel: Color) -> void:   # two vents in one bright frame, the red hazard switch between them
	for x in [-0.066, 0.066]: _vent(Vector3(x, y, f), 0.046, 0.021, steel)
	for e in [-1.0, 1.0]: box(Vector3(0, y + e * 0.0285, f + 0.001), Vector3(0.118, 0.0020, 0.007), 0.0015, 4, steel, Vector3.ZERO, 1); beam(Vector3(e * 0.118, y + 0.029, f + 0.001), Vector3(e * 0.112, y - 0.029, f + 0.001), 0.0020, 0.006, 4, steel)
	box(Vector3(0, y, f + 0.004), Vector3(0.0125, 0.017, 0.007), 0.004, 0, Color(0.30, 0.006, 0.008), Vector3.ZERO, 3)
	for q in [[Vector3(-0.007, -0.006, 0), Vector3(0.007, -0.006, 0)], [Vector3(0.007, -0.006, 0), Vector3(0, 0.007, 0)], [Vector3(0, 0.007, 0), Vector3(-0.007, -0.006, 0)]]: rod(Vector3(0, y, f + 0.0112) + q[0], Vector3(0, y, f + 0.0112) + q[1], 0.0007, 0, Color(0.75, 0.75, 0.75), 6)
func _s3_trim(yt: float, yb: float, f: float, top: float, w: float, sx: float, steel: Color, black: Color) -> void:   # the bright bowl round the climate panel, running out to the passenger door
	var b := yb - 0.004; var line := [Vector3(-0.172, yt - 0.002, f - 0.036), Vector3(-0.128, yt - 0.020, f - 0.012), Vector3(-0.092, b, f + 0.001), Vector3(0.092, b, f + 0.001), Vector3(0.128, yt - 0.020, f - 0.012), Vector3(0.172, yt - 0.002, f - 0.036), Vector3(0.36, yt + 0.010, f - 0.040), Vector3(w - 0.05, yt + 0.022, f - 0.036)]
	fine = false; var cv := Curve3D.new()
	for i in line.size():
		var t: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) * 0.16 if i not in [2, 3] else Vector3(0.022, 0, 0)
		cv.add_point(line[i], -t, t)
	var last: Vector3 = line[0]
	for i in line.size() - 1:
		for k in 5: var pt := cv.sample(i, (k + 1) / 5.0); beam(last, pt, 0.007, 0.0062 if i < 5 else 0.0030, 8, steel); last = pt
	for i in [5, 6]: beam(line[i] + Vector3(0, -0.016, -0.002), line[i + 1] + Vector3(0, -0.016, -0.002), 0.006, 0.013, 7, Color(0.045, 0.045, 0.050))
	fine = true; var red := Color(0.22, 0.010, 0.012)
	for q in 2:   # the double seam along the padded band
		for i in 34: var x := lerpf(0.150, w - 0.06, (i + 0.5) / 34); box(Vector3(x, yt + 0.030 + q * 0.007 + (x - 0.150) * 0.03, f - 0.0295), Vector3((w - 0.21) / 34 * 0.33, 0.0007, 0.0007), 0.0005, 2, red, Vector3.ZERO, 1)
func _slats(p: Vector3, hw: float, hh: float, n: int, c: Color) -> void:
	for k in n: box(p + Vector3(0, lerpf(-hh, hh, (k + 0.5) / n), 0), Vector3(hw, 0.0018, 0.005), 0.0015, 0, Color(0.05, 0.05, 0.052), Vector3(0.5, 0, 0), 1)
	box(p + Vector3(0, 0, 0.004), Vector3(0.004, hh * 0.9, 0.003), 0.002, 0, c, Vector3.ZERO, 1)
func _vent(p: Vector3, hw: float, hh: float, c: Color) -> void:
	box(p, Vector3(hw + 0.004, hh + 0.004, 0.006), 0.005, 0, Color(0.03, 0.03, 0.032), Vector3.ZERO, 2); box(p + Vector3(0, 0, 0.004), Vector3(hw, hh, 0.003), 0.002, 0, Color(0.004, 0.004, 0.004), Vector3.ZERO, 1); _slats(p + Vector3(0, 0, 0.007), hw, hh, 5, c)
func _round(p: Vector3, r: float, c: Color) -> void:
	put(ring(r, 0.005, 32, 8), 4 if v.metal == 1 else 0, c.lerp(Color(0.6, 0.6, 0.6), 0.4 if v.metal == 1 else 0.0), Transform3D(Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, 0, 0.004))); put(tube(r, r, 0.006, 28), 0, Color(0.004, 0.004, 0.004), Transform3D(Basis(Vector3.RIGHT, PI / 2), p))
	for k in 5: var y := lerpf(-r, r, (k + 0.5) / 5); box(p + Vector3(0, y, 0.006), Vector3(sqrt(r * r - y * y), 0.0018, 0.005), 0.0015, 0, Color(0.05, 0.05, 0.052), Vector3(0.5, 0, 0), 1)
func _knob(p: Vector3, r: float, c: Color, s: Color) -> void:
	var b := Basis(Vector3.RIGHT, PI / 2); put(tube(r * 0.92, r, 0.018, 20), 11, c, Transform3D(b, p)); put(ring(r * 0.95, 0.0011, 24, 6), 4, s, Transform3D(b, p + Vector3(0, 0, 0.009))); box(p + Vector3(0, r * 0.55, 0.0095), Vector3(0.0009, r * 0.36, 0.0008), 0.0006, 0, Color(0.8, 0.8, 0.8), Vector3.ZERO, 1)
func _seats(S: Vector3, w: float, c: Color, c2: Color, k: int, low: Color, steel: Color, old: bool) -> void:
	var sx := S.x; var z0 := S.z; var race: bool = v.bucket == 1; var plain := 1 if k == 10 else k; var bol := 0.060 if race else (0.030 if old else 0.045)
	for x in [-sx, sx]:
		box(Vector3(x, S.y - 0.135, z0 - 0.10), Vector3(0.235, 0.075, 0.27), 0.06, plain, c, Vector3(0.10, 0, 0)); box(Vector3(x, S.y - 0.128, z0 - 0.09), Vector3(0.150, 0.075, 0.25), 0.03, k, c2, Vector3(0.10, 0, 0))
		box(Vector3(x, S.y + 0.215, z0 + 0.250), Vector3(0.21, 0.30, 0.060), 0.055, plain, c, Vector3(0.30, 0, 0)); box(Vector3(x, S.y + 0.215, z0 + 0.243), Vector3(0.140, 0.27, 0.060), 0.03, k, c2, Vector3(0.30, 0, 0))
		for e in [-1.0, 1.0]:
			box(Vector3(x + e * 0.205, S.y - 0.095, z0 - 0.11), Vector3(bol, 0.065, 0.25), 0.042, plain, c, Vector3(0.10, 0, 0)); box(Vector3(x + e * 0.205, S.y + 0.20, z0 + 0.205), Vector3(bol, 0.26, 0.080 if not race else 0.115), 0.042, plain, c, Vector3(0.30, 0, 0))
			if race: box(Vector3(x + e * 0.170, S.y + 0.455, z0 + 0.300), Vector3(0.055, 0.085, 0.075), 0.045, plain, c, Vector3(0.30, 0, e * 0.35))
		if v.has("s3"): pic("sign", 0.075, Vector3(x, S.y + 0.400, z0 + 0.232), 0.0, Vector3(-0.30, PI, 0))
		if race: box(Vector3(x, S.y + 0.640, z0 + 0.375), Vector3(0.130, 0.120, 0.050), 0.045, plain, c, Vector3(0.24, 0, 0))
		else:
			box(Vector3(x, S.y + 0.645, z0 + 0.365), Vector3(0.125, 0.085 if not old else 0.065, 0.045 if not old else 0.030), 0.04, plain, c, Vector3(0.22, 0, 0)); fine = true
			for e in [-0.05, 0.05]: put(tube(0.006, 0.006, 0.12, 8), 4, steel, Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(x + e, S.y + 0.545, z0 + 0.35)))
			fine = false
		box(Vector3(x, S.y - 0.235, z0 - 0.08), Vector3(0.20, 0.035, 0.25), 0.02, 0, low); fine = true; var e := signf(x); box(Vector3(x - e * 0.245, S.y - 0.055, z0 + 0.10), Vector3(0.012, 0.035, 0.016), 0.006, 0, Color(0.012, 0.012, 0.013), Vector3.ZERO, 2); box(Vector3(x - e * 0.245, S.y - 0.018, z0 + 0.10), Vector3(0.009, 0.006, 0.012), 0.003, 0, Color(0.35, 0.01, 0.01), Vector3.ZERO, 2)
		box(Vector3(x + e * 0.250, S.y - 0.200, z0 - 0.05), Vector3(0.012, 0.030, 0.17), 0.010, 0, low); fine = false
	box(Vector3(0, S.y - 0.12, z0 + 0.86), Vector3(w - 0.06, 0.09, 0.26), 0.07, plain, c); box(Vector3(0, S.y + 0.17, z0 + 1.13), Vector3(w - 0.06, 0.28, 0.07), 0.06, plain, c, Vector3(0.30, 0, 0))
	for e in [-1.0, 1.0]: box(Vector3(e * w * 0.5, S.y - 0.112, z0 + 0.86), Vector3(w * 0.36, 0.088, 0.24), 0.05, k, c2); box(Vector3(e * w * 0.5, S.y + 0.17, z0 + 1.120), Vector3(w * 0.36, 0.25, 0.07), 0.05, k, c2, Vector3(0.30, 0, 0)); box(Vector3(e * w * 0.5, S.y + 0.50, z0 + 1.225), Vector3(0.120, 0.065, 0.040), 0.035, plain, c, Vector3(0.25, 0, 0))
func _doors(S: Vector3, w: float, fl: float, up: Color, low: Color, ins: Color, ik: int, c: Color, c2: Color, k: int, steel: Color, dark: Color, old: bool) -> void:
	var z0 := S.z; var plain := 1 if k == 10 else k; var yb := S.y + (0.385 if not v.has("s3") else 0.455); var ym := maxf(S.y - 0.08, fl + 0.125)
	for e in [-1.0, 1.0]:
		var x: float = e * (w + 0.010); fine = false
		box(Vector3(x, (fl + yb) * 0.5, z0 + 0.10), Vector3(0.022, (yb - fl) * 0.5, 1.02), 0.018, 0, low); box(Vector3(x - e * 0.014, yb - 0.035, z0 + 0.10), Vector3(0.022, 0.040, 1.00), 0.020, 1 if not old else 0, up)
		box(Vector3(x - e * 0.022, S.y + 0.150, z0 - 0.10), Vector3(0.012, 0.085, 0.42), 0.012, plain, c2); box(Vector3(x - e * 0.024, S.y + 0.265, z0 - 0.12), Vector3(0.011, 0.012 if not old else 0.004, 0.44), 0.008, ik if not old else 4, ins if not old else steel)
		box(Vector3(x - e * 0.045, S.y + 0.045, z0 - 0.08), Vector3(0.036, 0.026, 0.24), 0.022, plain, c); box(Vector3(x - e * 0.040, S.y + 0.010, z0 - 0.08), Vector3(0.032, 0.026, 0.25), 0.016, 0, low)
		box(Vector3(x - e * 0.030, ym - 0.12, z0 - 0.12), Vector3(0.020, 0.055, 0.34), 0.014, 0, low); fine = true
		put(tube(0.072, 0.076, 0.010, 32), 0, dark, Transform3D(Basis(Vector3.BACK, PI / 2 * e), Vector3(x - e * 0.024, ym - 0.03, z0 - 0.58))); put(ring(0.076, 0.004, 32, 6), 8 if v.metal == 1 else 0, steel if v.metal == 1 else dark, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - e * 0.030, ym - 0.03, z0 - 0.58)))
		for q in 4: put(ring(0.014 + q * 0.015, 0.0016, 24, 5), 0, Color(0.006, 0.006, 0.006), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - e * 0.030, ym - 0.03, z0 - 0.58)))
		box(Vector3(x - e * 0.032, S.y + 0.215, z0 - 0.34), Vector3(0.006, 0.020, 0.050), 0.006, 0, dark, Vector3.ZERO, 2); box(Vector3(x - e * 0.040, S.y + 0.215, z0 - 0.33), Vector3(0.005, 0.009, 0.036), 0.004, 4 if v.metal == 1 or old else 0, steel if v.metal == 1 or old else dark, Vector3.ZERO, 2)
		if v.crank == 1: put(tube(0.017, 0.019, 0.020, 16), 0, dark, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - e * 0.034, S.y + 0.110, z0 - 0.40))); rod(Vector3(x - e * 0.045, S.y + 0.110, z0 - 0.40), Vector3(x - e * 0.050, S.y + 0.035, z0 - 0.36), 0.0065, 4 if old else 0, steel if old else dark, 8); put(tube(0.010, 0.010, 0.030, 12), 0, dark, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - e * 0.062, S.y + 0.035, z0 - 0.36)))
		elif e < 0: pic("door", 0.062, Vector3(x + 0.050, S.y + 0.0725, z0 - 0.24), 0.3, Vector3(-PI / 2, 0, 0))
		else: box(Vector3(x - 0.050, S.y + 0.073, z0 - 0.24), Vector3(0.014, 0.004, 0.022), 0.003, 5, dark, Vector3.ZERO, 2)
		if old or v.crank == 1: put(tube(0.004, 0.005, 0.03, 8), 4 if old else 0, steel if old else dark, Transform3D(Basis(), Vector3(x - e * 0.012, yb + 0.018, z0 + 0.20)))
	fine = false
func _wheel(at: Vector3, low: Color, dark: Color, black: Color, steel: Color, ins: Color, ik: int, old: bool) -> void:
	wheel = Node3D.new(); wheel.position = at; wheel.rotation.x = -0.36; add_child(wheel); var ws := Node3D.new(); ws.name = "Spin"; wheel.add_child(ws); var r: float = v.r; var th := 0.0165 if not old else 0.0105; var flat := Basis(Vector3.RIGHT, PI / 2); var pad := dark if not old else low.lerp(black, 0.5); var sp := int(v.spokes); var lift := 0.010
	if v.has("high"): wheel.position.y -= 0.045
	if Dash.about(str(get_meta("id", ""))).has("wheel"): Dash.wheel(self, get_meta("id"), ws); _stalks(ws, dark, steel, flat); return
	own(ws, ring(r, th, 56, 14), 1 if not old else 11, dark if not old else pad, Transform3D(flat, Vector3.ZERO))
	if v.metal == 1 and not old:
		for a in [0.45, PI - 0.45]: own(ws, soft(Vector3(0.020, 0.030, 0.019), 0.017), 1, dark, Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * (r - 0.001), sin(a) * (r - 0.001), 0.001)))   # thumb rests
	var vee: bool = v.has("s3")
	if vee: own(ws, ring(r - 0.0150, 0.0010, 48, 5), 2, Color(0.20, 0.008, 0.010), Transform3D(flat, Vector3(0, 0, 0.0065)))
	match v.hub:
		"shield":
			for q in [[0.078, 0.046, 0.002], [0.064, 0.034, -0.044], [0.044, 0.022, -0.082]]: own(ws, soft(Vector3(q[0], q[1], 0.022), 0.020), 1, dark, Transform3D(Basis(), Vector3(0, q[2], -0.008)))
			lift = 0.0155
		"round": own(ws, tube(0.052, 0.060, 0.030, 32), 1, dark, Transform3D(flat, Vector3(0, 0, -0.004))); own(ws, ring(0.053, 0.0025, 36, 6), 8, steel, Transform3D(flat, Vector3(0, 0, 0.011))); lift = 0.0125
		"bar": own(ws, soft(Vector3(0.105, 0.034, 0.016), 0.012), 0, pad, Transform3D(Basis(), Vector3(0, -0.006, -0.004))); lift = 0.0135
		"pad": own(ws, soft(Vector3(0.088, 0.066, 0.022), 0.018), 1, pad, Transform3D(Basis(), Vector3(0, -0.008, -0.006))); lift = 0.0175
		_: own(ws, soft(Vector3(0.068, 0.054, 0.022), 0.020), 1, dark, Transform3D(Basis(), Vector3(0, -0.006, -0.008))); own(ws, soft(Vector3(0.050, 0.030, 0.012), 0.012), 1, dark, Transform3D(Basis(), Vector3(0, -0.050, -0.006))); lift = 0.0155
	var angs: Array = {2: [PI + 0.10, -0.10], 3: [0.10, PI - 0.10, -PI / 2], 4: [0.16, PI - 0.16, -0.95, PI + 0.95]}[sp]
	if vee: angs = [0.06, PI - 0.06]
	for a: float in angs:
		var side := absf(cos(a)) > 0.7; var l := (r - 0.045) * 0.5; var m := 0.045 + l; var b := Basis(Vector3.BACK, a); var hw := (0.026 if old else 0.022) if side else (0.018 if sp == 3 else 0.013)
		if side and v.btn == 1: hw = 0.027
		own(ws, soft(Vector3(l, hw, 0.008), 0.007, 3), 0 if not old or v.hub == "bar" else 1, pad, Transform3D(b, Vector3(cos(a) * m, sin(a) * m, -0.012)))
		if v.metal == 1 and not vee and not (side and v.btn == 1 and v.brand == "mazda"): own(ws, soft(Vector3(l * 0.62, hw * (0.30 if side else 0.62), 0.004), 0.003, 2), 8, steel if ik != 5 else ins.lerp(steel, 0.6), Transform3D(b, Vector3(cos(a) * (m + 0.018), sin(a) * (m + 0.018) - (0.018 if side and v.btn == 1 else 0.0), -0.003)))
		elif old and v.hub == "bar": own(ws, soft(Vector3(l, 0.004, 0.003), 0.002, 1), 4, steel, Transform3D(b, Vector3(cos(a) * m, sin(a) * m, -0.003)))
	if vee:   # the bright V below the horn pad
		for e in [-1.0, 1.0]:
			var pt := [Vector3(e * 0.166, -0.014, -0.004), Vector3(e * 0.112, -0.030, -0.002), Vector3(e * 0.066, -0.078, -0.003), Vector3(e * 0.034, -0.166, -0.004)]
			for q in 3: var a: Vector3 = pt[q]; var b: Vector3 = pt[q + 1]; var d := b - a; own(ws, soft(Vector3(d.length() * 0.5 + 0.008, [0.010, 0.013, 0.013][q], 0.007), 0.006, 4), 8, steel, Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), (a + b) * 0.5))
			own(ws, soft(Vector3(0.036, 0.0195, 0.004), 0.004, 3), 4, steel, Transform3D(Basis(), Vector3(e * 0.108, 0.010, -0.0050))); own(ws, sheet("left" if e < 0 else "right", 0.034, 0.4), -1, dark, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(e * 0.108, 0.010, -0.0004)))
		own(ws, soft(Vector3(0.046, 0.012, 0.007), 0.006, 4), 8, steel, Transform3D(Basis(), Vector3(0, -0.163, -0.004)))
	elif v.btn == 1:
		own(ws, sheet("left", 0.026, 0.4), -1, dark, Transform3D(Basis(), Vector3(-0.089, 0.012, -0.0022))); own(ws, sheet("right", 0.026, 0.4), -1, dark, Transform3D(Basis(), Vector3(0.089, 0.012, -0.0022)))
	var bw := (0.052 if v.hub != "bar" else 0.034) if not vee else 0.070; own(ws, sheet("badge", bw, 0.05), -1, dark, Transform3D(Basis(), Vector3(0, -0.004, lift)))
	if v.hub == "bag": own(ws, sheet("word", 0.034, 0.02), -1, dark, Transform3D(Basis(), Vector3(0, -0.044, lift - 0.001)))
	_stalks(ws, dark, steel, flat)
func _stalks(ws: Node3D, dark: Color, steel: Color, flat: Basis) -> void:   # the column behind the wheel
	own(wheel, tube(0.034, 0.046, 0.20), 0, dark, Transform3D(flat, Vector3(0, 0, -0.125)))
	for e in [-1.0, 1.0]:   # stalks, and the paddles of the fast ones
		var b := Basis(Vector3.BACK, PI / 2 + e * 0.12) * Basis(Vector3.RIGHT, 0.18 * e); own(wheel, tube(0.0055, 0.0075, 0.105, 10), 0, dark, Transform3D(b, Vector3(e * 0.092, 0.018, -0.062))); own(wheel, soft(Vector3(0.018, 0.0095, 0.0085), 0.008, 2), 0, dark, Transform3D(Basis(Vector3.BACK, e * 0.12), Vector3(e * 0.148, 0.025, -0.055)))
		if v.gear == "sport": own(ws, soft(Vector3(0.016, 0.050, 0.004), 0.004, 2), 8, steel, Transform3D(Basis(Vector3.BACK, -e * 0.15), Vector3(e * 0.125, 0.045, -0.040)))
func _toys(S: Vector3, w: float, top: float, my: float, mz: float, low: Color) -> void:   # what people really keep in the car
	var toys: Array = v.toy; var sx := S.x; var z0 := S.z
	if toys.has("tissue"):
		var od := _on_dash(sx * 0.80, z0 - 0.760, sx, top, z0); var c := Vector3(sx * 0.80, od.x + 0.034 + sin(od.y) * 0.05, z0 - 0.760); box(c, Vector3(0.112, 0.032, 0.058), 0.006, 0, Color(0.05, 0.16, 0.36) if v.brand != "toyota" else Color(0.32, 0.06, 0.10), Vector3(0, -0.12, 0), 2); fine = true; box(c + Vector3(0, 0, 0.0585), Vector3(0.080, 0.014, 0.001), 0.001, 0, Color(0.75, 0.72, 0.62), Vector3(0, -0.12, 0), 1)
		for a in [-0.35, 0.3]: put(tube(0.004, 0.030, 0.052, 6), 2, Color(0.82, 0.82, 0.82), Transform3D(Basis(Vector3.BACK, a), c + Vector3(-a * 0.05, 0.052, 0)))
		fine = false
	if toys.has("fur"):
		var fu := SurfaceTool.new(); fu.begin(Mesh.PRIMITIVE_TRIANGLES); var a := w - 0.07; var tt := [0.04, 0.10, 0.25, 0.40, 0.55, 0.70, 0.78]   # lies on the dashboard, whatever its shape
		for i in 41:
			for q in 7: var c := _crest(lerpf(-a, a, i / 40.0), tt[q], sx, top, z0); fu.add_vertex(c + Vector3(0, 0.014 if q > 0 and q < 6 and i > 0 and i < 40 else -0.004, 0))
		for i in 40:
			for q in 6: var k := i * 7 + q; for e in [k, k + 1, k + 7, k + 7, k + 1, k + 8]: fu.add_index(e)
		fu.generate_normals(); var fm := fu.commit(); var fc := Color(0.13, 0.020, 0.018); put(fm, 3, fc, Transform3D()); dyed.erase([fm, 3, fc])
	if toys.has("grab"): rod(Vector3(sx - 0.13, top - 0.055, z0 - 0.545), Vector3(sx + 0.13, top - 0.055, z0 - 0.545), 0.012, 1, Color(0.022, 0.022, 0.024), 12); for e in [-0.13, 0.13]: rod(Vector3(sx + e, top - 0.055, z0 - 0.545), Vector3(sx + e, top - 0.060, z0 - 0.600), 0.014, 8, Color(0.5, 0.5, 0.52), 10)
	hang = Node3D.new(); hang.position = Vector3(0.0, my - 0.028, mz - 0.004); add_child(hang)
	if toys.has("beads"):
		var ball := SphereMesh.new(); ball.radius = 0.0058; ball.height = 0.0116; ball.radial_segments = 10; ball.rings = 5; var col: Color = [Color(0.25, 0.09, 0.03), Color(0.02, 0.16, 0.10), Color(0.45, 0.22, 0.02)][v.brand.length() % 3]; var bs := SurfaceTool.new()
		for i in 27: var a := TAU * i / 27.0; bs.append_from(dye(ball, 5, col), 0, Transform3D(Basis(), Vector3(sin(a) * 0.023, -0.060 + cos(a) * 0.052, sin(a * 2.0) * 0.004)))
		for i in 3: bs.append_from(dye(ball, 4, Color(0.6, 0.6, 0.6)), 0, Transform3D(Basis(), Vector3(0, -0.118 - i * 0.009, 0)))
		bs.append_from(dye(tube(0.001, 0.008, 0.030, 8), 2, col), 0, Transform3D(Basis(), Vector3(0, -0.155, 0))); own(hang, bs.commit(), 99, col, Transform3D())
	if toys.has("fresh"):
		own(hang, tube(0.0006, 0.0006, 0.05, 4), 2, Color(0.8, 0.8, 0.8), Transform3D(Basis(), Vector3(0, -0.025, 0)))
		for i in 3: own(hang, tube(0.003, 0.026 - i * 0.004, 0.036, 3), 2, Color(0.01, 0.20, 0.06), Transform3D(Basis().scaled(Vector3(1, 1, 0.12)), Vector3(0, -0.095 + i * 0.020, 0)))
func swing(g: Vector2, d: float) -> void:   # what hangs under the mirror goes the other way than the car
	if hang and hang.get_child_count(): hang.rotation.z = lerpf(hang.rotation.z, clampf(-g.x * 0.7, -0.9, 0.9), 1.0 - exp(-d * 4.0)); hang.rotation.x = lerpf(hang.rotation.x, clampf(g.y * 0.6, -0.8, 0.8), 1.0 - exp(-d * 4.0))
func _hide(on: bool, car: Car) -> void:   # this one car leaves out what its model has behind our linings
	if hollow.is_empty(): return
	var a: Shader = load("res://shaders/car.gdshader"); var b: Shader = load("res://shaders/car_in.gdshader")
	for m in car.mats:
		if m.shader == (a if on else b): m.shader = b if on else a
		if on and m.shader == b: m.set_shader_parameter("hol_a", hollow[0]); m.set_shader_parameter("hol_b", hollow[1]); m.set_shader_parameter("hol_c", hollow[2]); m.set_shader_parameter("hol_more", 0.17 if car.id == "carens" else 0.06)
var seen_now := false
func live(on: bool, car: Car) -> void:   # the dials are drawn only for the person looking at them
	if on == seen_now: return
	seen_now = on; _hide(on, car)
	if not on:
		if dials: dials.queue_free(); dials = null; gauge = null; dial_mat.emission_enabled = false
		if glass: glass.material_override = plain
		for q in sides: q.queue_free()
		sides.clear(); return
	if glass: plain = glass.material_override
	if true:   # the live picture of the road behind, or a still one (phones, split screen, weak level)
		if glass: glass.material_override = _show(-1.0, 1.0, car)
		for z in [-1.0, 1.0]:   # each shows its own side of the road behind, on the mirror the car already has
			var g := door_mirror(car.body, car.id, car.size, z)
			if not g: continue
			var f := MeshInstance3D.new(); f.mesh = g; f.position.z = 0.004; f.material_override = _show(-0.42, 1.0 if z < 0 else 0.42, car); add_child(f); sides.append(f)
			var rk := "%s%d" % [car.id, int(z)]
			if rim_of.has(rk): var ri := MeshInstance3D.new(); ri.mesh = rim_of[rk]; var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.03, 0.03, 0.032); rm.roughness = 0.45; rm.cull_mode = BaseMaterial3D.CULL_DISABLED; ri.material_override = rm; add_child(ri); sides.append(ri)
	if Weather.night > 0.5:   # what the dials and the street give at night: without it the cabin is a black hole
		var seat := Car.seat_of(car.body, car.id)
		for q in [[Vector3(-seat.x * 0.5, seat.y + 0.40, seat.z - 0.42), (Cabin.tone(v.lit) if v else Color(0.8, 0.9, 1.0)).lerp(Color.WHITE, 0.45), 0.10], [Vector3(0, seat.y + 0.72, seat.z - 0.10), Color(1.0, 0.86, 0.70), 0.085]]:
			var o := OmniLight3D.new(); o.position = q[0]; o.light_color = q[1]; o.light_energy = q[2]; o.omni_range = 1.9; o.omni_attenuation = 0.7; o.light_specular = 0.2; o.light_cull_mask = Weather.IN; add_child(o); sides.append(o)
	if own_in: return
	dials = SubViewport.new(); dials.size = Vector2i(1024, 398); dials.disable_3d = true; dials.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(dials); gauge = Gauge.new(); gauge.car = car; gauge.v = v; gauge.lit = Cabin.tone(v.lit).linear_to_srgb(); gauge.hand = Cabin.tone(v.needle).linear_to_srgb(); gauge.size = Vector2(1024, 398); dials.add_child(gauge)
	dial_mat.emission_enabled = true; dial_mat.emission_texture = dials.get_texture(); dial_mat.emission_energy_multiplier = 2.6; dial_mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD; dial_mat.emission = Color.BLACK
var plain: Material
static var found := {}
static var glass_of := {}
static var rim_of := {}
const TORN := ["carens", "cerato"]
const NO_GLASS := {"jact5": [Vector3(0.925, 1.172, -0.440), Vector2(0.092, 0.066)], "swift": [Vector3(0.895, 0.988, -0.462), Vector2(0.098, 0.060)]}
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
	if id in TORN and best.size():   # a scanned mirror with torn edges: a clean plate and glass just in front of it
		var bb := AABB(best[0], Vector3.ZERO)
		for p in best: bb = bb.expand(p)
		var mid := bb.get_center(); mid.z = bb.end.z + 0.012; var hx := bb.size.x * 0.5; var hy := bb.size.y * 0.5 * (0.80 if id == "carens" else 0.92); var rs := SurfaceTool.new(); rs.begin(Mesh.PRIMITIVE_TRIANGLES); best = PackedVector3Array()
		var at := func(q: int, w: float, h: float, off: float, z: float) -> Vector3: var c := cos(TAU * q / 40); var n := sin(TAU * q / 40); return mid + Vector3(signf(c) * pow(absf(c), 0.62) * w - side * off, signf(n) * pow(absf(n), 0.62) * h, z)
		for q in 40:
			best.append_array([mid + Vector3(-side * 0.022, 0, 0.004), at.call(q, hx + 0.020, hy + 0.006, 0.022, 0.004), at.call(q + 1, hx + 0.020, hy + 0.006, 0.022, 0.004)])
			var a1: Vector3 = at.call(q, hx + 0.050, hy + 0.026, 0.034, 0.0); var a2: Vector3 = at.call(q + 1, hx + 0.050, hy + 0.026, 0.034, 0.0); var deep := Vector3(0, 0, -0.05)
			for p in [mid, a1, a2]: rs.set_normal(Vector3(0, 0, 1)); rs.add_vertex(p)
			for p in [a1, a1 + deep, a2, a2, a1 + deep, a2 + deep]: rs.set_normal(((p - mid) * Vector3(1, 1, 0)).normalized()); rs.add_vertex(p)
		rim_of[key] = rs.commit()
	var b := AABB()
	if best.size():
		b = AABB(best[0], Vector3.ZERO)
		for p in best: b = b.expand(p)
	glass_of[key] = b.size
	if best.is_empty(): return null   # no flat glass on this model: leave its body alone
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in best: st.set_uv(Vector2((p.x - b.position.x) / b.size.x, 1.0 - (p.y - b.position.y) / b.size.y)); st.add_vertex(p)
	found[key] = st.commit(); return found[key]
func _still() -> Texture2D:   # sky, haze and road, blurred
	var g := Gradient.new(); var n := Weather.night > 0.5; var c := [Color(0.42, 0.52, 0.62), Color(0.66, 0.68, 0.67), Color(0.36, 0.34, 0.31), Color(0.17, 0.17, 0.175)]
	g.offsets = PackedFloat32Array([0.0, 0.46, 0.56, 1.0]); g.colors = PackedColorArray(c.map(func(x): return x.darkened(0.88) if n else x))
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 4; t.height = 64; t.fill_to = Vector2(0, 1); return t
func _show(k: float, o: float, car: Car) -> StandardMaterial3D:
	var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.albedo_color = Color(0.80, 0.82, 0.84); mm.albedo_texture = Rear.now.get_texture() if Rear.now and Rear.now.car == car else _still(); mm.uv1_scale.x = k; mm.uv1_offset.x = o; mm.cull_mode = BaseMaterial3D.CULL_DISABLED; return mm
func turn(a: float) -> void:
	if wheel: wheel.get_child(0).rotation.z = a
	elif rim: rim.transform.basis = rim_at * Basis(Vector3.BACK, a)
class Gauge extends Control:   # the dials, drawn the way each car has them
	var car: Car
	var v := {}
	var font: Font = load("res://assets/fonts/Cairo.ttf")
	var lit := Color(0.5, 0.8, 1.0)
	var hand := Color(1.0, 0.22, 0.06)
	const WHITE := Color(0.90, 0.92, 0.95)
	func _process(_d: float) -> void: queue_redraw()
	func say(p: Vector2, t: String, n: int, c := WHITE) -> void: draw_string(font, p - Vector2(100, -n * 0.36), t, HORIZONTAL_ALIGNMENT_CENTER, 200, n, c)
	func dial(o: Vector2, R: float, x: float, marks: int, step: int, red: float, name_: String, from := 140.0, to := 400.0, inside := true) -> void:
		var a0 := deg_to_rad(from); var a1 := deg_to_rad(to); draw_circle(o, R, Color(0.012, 0.013, 0.016)); draw_circle(o, R * 0.62, Color(lit.r, lit.g, lit.b, 0.035)); draw_arc(o, R, 0, TAU, 72, Color(0.42, 0.43, 0.45), 5, true); draw_arc(o, R * 0.965, 0, TAU, 72, Color(lit.r, lit.g, lit.b, 0.35), 2.5, true)
		if red < 1: draw_arc(o, R * 0.90, lerpf(a0, a1, red), a1, 16, Color(0.8, 0.05, 0.03), 9, true)
		for i in marks * 4 + 1:
			var a := lerpf(a0, a1, i / (marks * 4.0)); var d := Vector2.from_angle(a); var big := i % 4 == 0; draw_line(o + d * R * 0.94, o + d * R * (0.81 if big else (0.86 if i % 2 == 0 else 0.90)), WHITE, R * (0.026 if big else 0.012), true)
			if big and inside: say(o + d * R * 0.66, str(i / 4 * step), int(R * 0.155), WHITE)
		say(o + Vector2(0, R * 0.44), name_, int(R * 0.12), Color(0.6, 0.62, 0.66)); needle(o, R, lerpf(a0, a1, clampf(x, 0, 1.02)))
	func needle(o: Vector2, R: float, a: float) -> void:
		var n := Vector2.from_angle(a); var q := n.orthogonal(); draw_colored_polygon(PackedVector2Array([o - n * R * 0.18 + q * R * 0.028, o + n * R * 0.86 + q * R * 0.007, o + n * R * 0.86 - q * R * 0.007, o - n * R * 0.18 - q * R * 0.028]), hand); draw_circle(o, R * 0.11, Color(0.03, 0.03, 0.034)); draw_arc(o, R * 0.11, 0, TAU, 24, Color(0.25, 0.25, 0.27), 2, true)
	func small(o: Vector2, R: float, x: float, a: String, b: String, mark: String) -> void:   # fuel, water
		draw_circle(o, R, Color(0.012, 0.013, 0.016)); draw_arc(o, R, 0, TAU, 40, Color(0.40, 0.41, 0.43), 4, true)
		for i in 5: var d := Vector2.from_angle(deg_to_rad(200 + i * 35.0)); draw_line(o + d * R * 0.92, o + d * R * 0.74, WHITE if i > 0 or mark != "F" else Color(0.9, 0.1, 0.05), 4, true)
		say(o + Vector2(-R * 0.52, R * 0.22), a, int(R * 0.30)); say(o + Vector2(R * 0.52, R * 0.22), b, int(R * 0.30)); say(o + Vector2(0, R * 0.52), mark, int(R * 0.26), Color(0.7, 0.72, 0.75)); needle(o, R, deg_to_rad(lerpf(200, 340, x)))
	func bar(p: Vector2, w: float) -> void:   # nitro
		draw_rect(Rect2(p.x - w * 0.5, p.y, w, 12), Color(0.12, 0.12, 0.13)); draw_rect(Rect2(p.x - w * 0.5, p.y, w * clampf(car.nitro, 0, 1), 12), Color(0.2, 0.65, 1.0))
	func gear() -> String: return car.gear_name() if car.electric() or car.gear < 0 else (str(car.gear) if v.gear == "man" else "D%d" % car.gear)
	func lamps(p: Vector2, n: float) -> void:   # the signs that are on
		if car.health < 0.55: draw_circle(p, n, Color(1, 0.45, 0.05)); say(p, "!", int(n * 1.7), Color.BLACK)
		if car.handbrake: draw_arc(p + Vector2(n * 2.6, 0), n, 0, TAU, 20, Color(0.9, 0.08, 0.04), 3, true); say(p + Vector2(n * 2.6, 0), "P", int(n * 1.3), Color(0.9, 0.08, 0.04))
		if not v.dial in ["tft", "wide"]: arrow(p + Vector2(n * (-2.4 if car.lit() == 1 else 5.0), 0), n)
	func arrow(o: Vector2, n: float) -> void:   # the indicator that shines now
		var l := car.lit(); var e := -1.0 if l == 1 else 1.0
		if l: draw_colored_polygon(PackedVector2Array([o + Vector2(e * n * 1.2, 0), o + Vector2(-e * n * 0.8, -n), o + Vector2(-e * n * 0.8, n)]), Color(0.10, 0.95, 0.22))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.004, 0.004, 0.005)); var c := car; var full := 18000.0 if c.electric() else 9000.0; var rp := c.rpm / full; var red: float = c.spec.redline / full; var kmh := absf(c.speed) * 3.6; var k := kmh / 260.0; var warm := 0.52
		match v.dial:
			"three":   # a big one in front of two smaller ones
				small(Vector2(178, 236), 122, 0.62, "E", "F", "F"); dial(Vector2(844, 214), 152, k if v.brand != "mitsubishi" else k, 13, 20, 2.0, "km/h"); draw_circle(Vector2(512, 199), 200, Color(0.004, 0.004, 0.005)); dial(Vector2(512, 199), 190, rp, 9, 1, red, "x1000 r/min"); draw_rect(Rect2(452, 292, 120, 58), Color(lit.r, lit.g, lit.b, 0.16)); say(Vector2(512, 321), gear(), 50, lit); bar(Vector2(178, 372), 120); lamps(Vector2(330, 60), 15)
			"e36": small(Vector2(92, 250), 82, 0.6, "0", "1", "F"); dial(Vector2(346, 204), 178, k, 13, 20, 2.0, "km/h"); dial(Vector2(722, 204), 178, rp, 9, 1, red, "1/min x1000"); small(Vector2(946, 250), 76, warm, "C", "H", "°C"); say(Vector2(534, 330), gear(), 46, lit); bar(Vector2(534, 366), 90); lamps(Vector2(512, 60), 14)
			"w124": dial(Vector2(512, 199), 192, k, 13, 20, 2.0, "km/h"); draw_circle(Vector2(180, 199), 168, Color(0.012, 0.013, 0.016)); draw_arc(Vector2(180, 199), 168, 0, TAU, 64, Color(0.4, 0.4, 0.42), 5, true); small(Vector2(180, 122), 66, 0.6, "R", "1", "F"); small(Vector2(108, 246), 60, warm, "40", "120", "°C"); small(Vector2(252, 246), 60, clampf(rp * 2.0, 0.1, 1.0), "0", "3", "OIL"); dial(Vector2(844, 199), 168, rp, 7, 1, red, "x1000"); say(Vector2(512, 322), gear(), 44, lit); bar(Vector2(844, 372), 110); lamps(Vector2(330, 366), 14)
			"lada": dial(Vector2(256, 199), 176, rp, 8, 1, red, "x100"); dial(Vector2(768, 199), 176, k, 13, 20, 2.0, "km/h"); small(Vector2(512, 82), 66, clampf(rp * 2.0, 0.1, 1.0), "0", "8", "OIL"); small(Vector2(512, 216), 62, 0.55, "0", "1", "F"); small(Vector2(512, 342), 56, warm, "50", "130", "°C"); say(Vector2(60, 350), gear(), 44, lit); bar(Vector2(950, 366), 100); lamps(Vector2(60, 60), 14)
			"box":   # one square panel with a long scale
				draw_rect(Rect2(24, 18, 976, 362), Color(0.016, 0.016, 0.018)); draw_rect(Rect2(24, 18, 976, 362), Color(0.35, 0.35, 0.36), false, 5); dial(Vector2(400, 226), 186, k, 9, 20 if false else 20, 2.0, "km/h", 160, 380); dial(Vector2(790, 212), 158, rp, 8, 1, red, "x1000"); small(Vector2(124, 128), 78, 0.6, "E", "F", "F"); small(Vector2(124, 288), 78, warm, "C", "H", "°C"); say(Vector2(596, 330), gear(), 48, lit); bar(Vector2(596, 362), 100); lamps(Vector2(590, 60), 14)
			"big":   # one round dial with the speed as a number, a wing on each side
				dial(Vector2(512, 199), 192, rp, 9, 1, red, "x1000 r/min", 140, 400); draw_rect(Rect2(420, 282, 184, 66), Color(0.004, 0.004, 0.005)); say(Vector2(500, 314), str(int(kmh)), 62, WHITE); say(Vector2(596, 334), "km/h", 18, lit)
				for e in [-1.0, 1.0]: draw_colored_polygon(PackedVector2Array([Vector2(512 + e * 206, 120), Vector2(512 + e * 470, 150), Vector2(512 + e * 440, 330), Vector2(512 + e * 200, 300)]), Color(0.014, 0.015, 0.018)); draw_line(Vector2(512 + e * 206, 120), Vector2(512 + e * 470, 150), lit, 3, true)
				say(Vector2(178, 220), gear(), 78, lit); say(Vector2(846, 190), "FUEL", 22, Color(0.6, 0.62, 0.66))
				for i in 8: draw_rect(Rect2(760 + i * 22, 212, 16, 26), WHITE if i < 5 else Color(0.14, 0.14, 0.15))
				bar(Vector2(846, 268), 170); lamps(Vector2(170, 292), 14)
			"tft": _tft(c, rp, red, kmh, false)
			"wide": _tft(c, rp, red, kmh, true)
			_: dial(Vector2(250, 200), 182, rp, 9, 1, red, "x1000"); dial(Vector2(774, 200), 182, k, 13, 20, 2.0, "km/h"); draw_rect(Rect2(446, 96, 132, 214), Color(lit.r, lit.g, lit.b, 0.10)); say(Vector2(512, 196), gear(), 76, lit); bar(Vector2(512, 262), 104); say(Vector2(512, 128), "%d km" % int(12840 + c.id.length() * 977), 20, lit); small(Vector2(250, 352), 40, 0.6, "E", "F", "F"); lamps(Vector2(490, 60), 14)
	func _tft(c: Car, rp: float, red: float, kmh: float, bent: bool) -> void:
		draw_rect(Rect2(0, 0, 1024, 398), Color(0.006, 0.008, 0.013)); draw_rect(Rect2(0, 0, 1024, 38), Color(0.016, 0.02, 0.03)); say(Vector2(90, 20), "12:47", 22); say(Vector2(934, 20), "31°C", 22); say(Vector2(512, 20), "SPORT" if c.nitro_on else "NORMAL", 22, lit)
		for e in [-1.0, 1.0]:
			var x: float = clampf(kmh / 260.0 if e < 0 else rp, 0, 1); var o := Vector2(512 + e * 300, 222); var n := 13 if e < 0 else 9
			if bent:   # two open brackets that fill up
				var P := func(t: float) -> Vector2: return Vector2(512 + e * (150 + 290 * minf(1.0, t * 1.45)), 356 - 300 * maxf(0.0, (t - 0.42) / 0.58) - 20 * minf(1.0, t * 2.4))
				for i in 40: draw_line(P.call(i / 40.0), P.call((i + 1) / 40.0), (lit if e < 0 or i / 40.0 < red else Color(0.9, 0.08, 0.05)) if i / 40.0 < x else Color(0.09, 0.10, 0.12), 15, true)
				for i in n + 1: say(P.call(i / float(n)) + Vector2(-e * 36, -18), str(i * (20 if e < 0 else 2 if c.electric() else 1)), 20, Color(0.75, 0.78, 0.82))
			else:
				draw_arc(o, 142, deg_to_rad(130), deg_to_rad(410), 72, Color(0.09, 0.10, 0.12), 17, true); draw_arc(o, 142, deg_to_rad(130), deg_to_rad(130 + 280 * x), 72, lit if e < 0 or x < red else Color(0.9, 0.08, 0.05), 17, true)
				for i in n + 1: say(o + Vector2.from_angle(deg_to_rad(130 + 280.0 * i / n)) * 108, str(i * (20 if e < 0 else 2 if c.electric() else 1)), 19, Color(0.75, 0.78, 0.82))
				say(o, str(int(kmh)) if e < 0 else "%.1f" % (c.rpm / 1000.0), 66); say(o + Vector2(0, 48), "km/h" if e < 0 else "x1000", 19, Color(0.6, 0.62, 0.66))
		if bent: say(Vector2(512, 150), str(int(kmh)), 104); say(Vector2(512, 216), "km/h", 22, Color(0.6, 0.62, 0.66)); say(Vector2(512, 282), gear(), 62, lit)
		else: say(Vector2(512, 170), gear(), 92, lit)
		bar(Vector2(512, 346), 150); lamps(Vector2(488, 74), 13); arrow(Vector2(512 + (-100 if car.lit() == 1 else 100), 282 if bent else 170), 24)
