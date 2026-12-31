extends "res://world/stretch.gd"
# One piece of the real corridor, from data/w/p<number>.json (OpenStreetMap). Built away from the tree on a second thread, see world/whole.gd.
# Number 2 is the first stretch, Mall of Arabia to Hyper One (5.9 km), with its buildings made by eye. All places count from the start of the piece.
# x = east, z = south. `at(s, off)` turns "metres along the road, metres to the left" into a place.

var W: Dictionary
var rt := PackedVector2Array()
var rs := PackedFloat32Array()
var cast := Build.pbr("concrete_wall_008", 3.2, Color(0.90, 0.88, 0.84))   # sunlit viaduct concrete
var stone := Build.pbr("concrete_wall_009", 2.6, Color(0.76, 0.67, 0.56))  # Arkan / Crowne Plaza sandstone
var dark := Build.flat(Color(0.085, 0.090, 0.105), 0.55, 0.2)
var white := Build.flat(Color(0.74, 0.75, 0.76), 0.38, 0.1)
var glassy := Build.shader("res://shaders/glass.gdshader", {})
var views := {
	"sign": [588, 0, 1.6, 625, -0.5, 6.6, 60],
	"mall": [200, 70, 4, 300, 122, 7, 66], "flyover": [900, -2, 2.2, 1050, 3, 6, 62], "isle": [1330, 17, 4, 1420, 60, 5, 66],   # s, metres left, height, look s, look left, look height, fov
	"start": [130, 3.5, 3.2, 190, 8, 4, 60], "bend": [1180, -2, 7, 1330, 14, 3, 62], "station": [1425, -1.5, 2.2, 1520, 22, 11, 66],
	"drive": [3120, -1.8, 1.6, 3190, 1, 2.6, 62], "galleria": [3262, 84, 2.4, 3334, 160, 9, 62], "arkan": [3755, 88, 2.6, 3880, 150, 13, 66],
	"air": [4330, -34, 46, 3990, 60, 0, 60], "crowne": [4040, 300, 4, 3940, 345, 19, 66], "crowne2": [3700, 300, 30, 3880, 200, 12, 60], "hyper": [5742, 122, 3.2, 5796, 186, 9, 70], "zayed": [5385, -2, 2.4, 5470, 26, 11, 64],
}

func at(s: float, off := 0.0, y := 0.0) -> Vector3:
	var i := clampi(rs.bsearch(s) - 1, 0, rs.size() - 2)
	var p := rt[i].lerp(rt[i + 1], (s - rs[i]) / (rs[i + 1] - rs[i]))
	var t := (rt[mini(i + 2, rs.size() - 1)] - rt[maxi(i - 1, 0)]).normalized()
	return Vector3(p.x + t.y * off, y, p.y - t.x * off)
# x along the road, z towards the right hand side: things left of the road face it
func face(s: float, off: float, y := 0.0, turn := 0.0) -> Transform3D:
	var d := at(s + 2) - at(s - 2)
	return Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x) + turn), at(s, off, y))

var number := 2
var world: Node3D
var first := false          # the first stretch
var share_ := 0.0           # how much of it is built
var P: Dictionary           # shops and other places in this piece
var up := PackedFloat32Array()
func _ready() -> void: pass
func build() -> void:
	first = number == 2; var t0 := Time.get_ticks_msec(); rng.seed = 26 + number * 7
	W = JSON.parse_string(FileAccess.get_file_as_string("res://data/w/p%d.json" % number)); P = Places.data() if first else {"places": W.places, "own": [], "known": [], "cut": {}}
	for p: Array in W.route:
		rs.append(0.0 if rt.is_empty() else rs[-1] + rt[-1].distance_to(Vector2(p[0], p[1]))); rt.append(Vector2(p[0], p[1]))
	for x: float in W.up: up.append(x)
	if first: Homes.room(self)
	Places.room(self); var log_ := ""
	if first: preload("res://visual/mall.gd").room(self)
	for f in [["_ground", 0.06], ["_streets", 0.12], ["_line", 0.18], ["_furniture", 0.24], ["_rails", 0.28], ["_green", 0.33], ["_houses", 0.55], ["_town", 0.62], ["_landmarks", 0.68], ["_places", 0.72], ["_boards", 0.75]]:
		var t := Time.get_ticks_msec(); call(f[0]); share_ = f[1]; log_ += "%s %d  " % [f[0], Time.get_ticks_msec() - t]
	if first:
		preload("res://visual/avenue.gd").build(self)
		preload("res://visual/district.gd").new().make(self)
	SunShade.build(self)
	var t1 := Time.get_ticks_msec(); Merge.run(self); share_ = 0.95; log_ += "merge %d  " % (Time.get_ticks_msec() - t1); t1 = Time.get_ticks_msec(); Colliders.build(self); log_ += "colliders %d  " % (Time.get_ticks_msec() - t1); t1 = Time.get_ticks_msec(); Walkers.build(self); share_ = 1.0
	print("piece %d: %d ms, %d nodes   %s" % [number, Time.get_ticks_msec() - t0, get_child_count(), log_])
func hold_on(n: Node, by: Node) -> void: n.set_meta("by", by)   # shown only while `by` lets it; set once both are in the tree
# This piece is still entirely off-tree. Return ownership to the main thread on join.
func build_detached() -> Array:
	build()
	var nodes := get_children()
	for i in range(nodes.size() - 1, -1, -1): remove_child(nodes[i])
	return nodes
func lane_frame(s: float, off: float) -> Transform3D:
	var d := at(s + 1.5) - at(s - 1.5); return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), at(s, off))
func put_car(s: float, off: float) -> void:
	var c: Node3D = get_node("Car"); var d := at(s + 1.5, off) - at(s - 1.5, off)
	c.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z) + PI), at(s, off, 0.10))
	for p in find_children("*", "ReflectionProbe", true, false): p.position = c.position + Vector3(0, 1.6, 0)

func _view(n: String) -> void:
	var v: Array = views[n]
	if n == "drive": put_car(v[0] + 9.0, v[1])
	cam.position = at(v[0], v[1], v[2]); cam.look_at(at(v[3], v[4], v[5])); cam.fov = v[6]

# ---------- helpers ----------
func v3(p: Array, y := 0.0) -> Vector3: return Vector3(p[0], y, p[1])
func line(p: Array, y := 0.0) -> PackedVector3Array:
	var o := PackedVector3Array()
	for q: Array in p: o.append(v3(q, y))
	return o
# sweeps a cross-section along a path; profile x = metres to the right of the path. `lift` changes the profile per point.
func sweep(st: SurfaceTool, path: PackedVector3Array, prof: PackedVector2Array, a := 0, b := -1, lift := Callable()) -> void:
	if b < 0: b = path.size() - 1
	var prev := []; var dist := 0.0
	for i in range(a, b + 1):
		var t := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]; var r := Vector3(-t.z, 0, t.x).normalized()
		var row := []; var pr: PackedVector2Array = lift.call(i) if lift.is_valid() else prof
		for q in pr: row.append(path[i] + r * q.x + Vector3.UP * q.y)
		if i > a:
			var l := path[i].distance_to(path[i - 1]); var u := 0.0
			for k in pr.size() - 1:
				var w := pr[k].distance_to(pr[k + 1])
				Build.quad(st, prev[k], row[k], row[k + 1], prev[k + 1], Vector2(u, dist), Vector2(u, dist + l), Vector2(u + w, dist + l), Vector2(u + w, dist)); u += w
			dist += l
		prev = row
func start() -> SurfaceTool:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st
func done(st: SurfaceTool, mat: Material, far := 0.0, tangents := true) -> MeshInstance3D:
	if tangents: st.generate_tangents()
	var m := Build.add(self, null, mat); m.visibility_range_end = far; m.set_meta("arrays", st.commit_to_arrays()); return m   # the card gets it only once, after everything has been joined
func bx(st: SurfaceTool, t: Transform3D, c: Vector3, s: Vector3) -> void:
	var h := s * 0.5
	for f: Array in [[Vector3.BACK, Vector3.RIGHT, s.x, s.y, h.z, h.x, h.y], [Vector3.FORWARD, Vector3.LEFT, s.x, s.y, h.z, h.x, h.y], [Vector3.RIGHT, Vector3.FORWARD, s.z, s.y, h.x, h.z, h.y], [Vector3.LEFT, Vector3.BACK, s.z, s.y, h.x, h.z, h.y]]:
		var n: Vector3 = f[0] * f[4]; var r: Vector3 = f[1] * f[5]; var u: Vector3 = Vector3.UP * f[6]; var y0 := c.y - h.y
		Build.quad(st, t * (c + n - r - u), t * (c + n - r + u), t * (c + n + r + u), t * (c + n + r - u), Vector2(0, y0), Vector2(0, y0 + f[3]), Vector2(f[2], y0 + f[3]), Vector2(f[2], y0))
	for y in [1.0, -1.0]:
		var o := Vector3(0, h.y * y, 0); var a := Vector3(-h.x, 0, h.z * y); var b := Vector3(-h.x, 0, -h.z * y); var d := Vector3(h.x, 0, -h.z * y); var e := Vector3(h.x, 0, h.z * y)
		Build.quad(st, t * (c + o + a), t * (c + o + b), t * (c + o + d), t * (c + o + e), Vector2(0, 0), Vector2(0, s.z), Vector2(s.x, s.z), Vector2(s.x, 0))
func solid(t: Transform3D, c: Vector3, s: Vector3, mat: Material) -> void:
	var st := start(); bx(st, t, c, s); done(st, mat)
func text(s: String, size: float, t: Transform3D, p: Vector3, col: Color, far := 900.0, glow := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = s; l.font = font; l.font_size = 128; l.pixel_size = size / 128.0; l.modulate = col; l.outline_size = 0; l.line_spacing = -45; l.shaded = glow == 0.0; l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.transform = t * Transform3D(Basis.IDENTITY, p); l.visibility_range_end = minf(far, maxf(120.0, size * 420.0)); add_child(l); return l   # letters under two pixels are not drawn
# instances split into cells so what is behind the camera or far away costs nothing
func spread(mesh: Mesh, mat: Material, xf: Array[Transform3D], from := 0.0, far := 0.0, cell := 130.0, shadow := true, distant: Mesh = null, colors := PackedColorArray()) -> Dictionary:
	var g := {}; var kids := []
	var tints := {}
	for i in xf.size():
		var x := xf[i]
		var k := Vector2i(floori(x.origin.x / cell), floori(x.origin.z / cell))
		if not g.has(k): g[k] = [] as Array[Transform3D]
		g[k].append(x)
		if not colors.is_empty():
			if not tints.has(k): tints[k] = PackedColorArray()
			tints[k].append(colors[i])
	for k: Vector2i in g:
		var o := Vector3((k.x + 0.5) * cell, 0, (k.y + 0.5) * cell); var q: Array[Transform3D] = []
		for x: Transform3D in g[k]: q.append(Transform3D(x.basis, x.origin - o))
		var n := Build.many(self, mesh, mat, q, far, tints.get(k, PackedColorArray())); n.position = o; n.visibility_range_begin = from; g[k] = n
		if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far >= 800.0 and cell < 200.0: kids.append([k, n])
	if kids.is_empty(): return g
	# beyond 480 m nine cells become one: the big cell takes over from its small ones
	tints.clear()
	var big := cell * 3.0; var h := {}
	for i in xf.size():
		var x := xf[i]
		var k := Vector2i(floori(floorf(x.origin.x / cell) / 3.0), floori(floorf(x.origin.z / cell) / 3.0))
		if not h.has(k): h[k] = [] as Array[Transform3D]
		h[k].append(x)
		if not colors.is_empty():
			if not tints.has(k): tints[k] = PackedColorArray()
			tints[k].append(colors[i])
	for k: Vector2i in h:
		var o := Vector3((k.x + 0.5) * big, 0, (k.y + 0.5) * big); var q: Array[Transform3D] = []
		for x: Transform3D in h[k]: q.append(Transform3D(x.basis, x.origin - o))
		var n := Build.many(self, distant if distant else mesh, mat, q, far + cell, tints.get(k, PackedColorArray())); n.position = o; n.visibility_range_begin = 480.0; n.set_meta("big", 480.0); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h[k] = n
	for c in kids: hold_on(c[1], h[Vector2i(floori(c[0].x / 3.0), floori(c[0].y / 3.0))])
	return g
# the light cell decides when its four detailed ones show, so a plant is never drawn twice or not at all
func grove(near: Mesh, light: Mesh, xf: Array[Transform3D], swap: float, end: float, cell: float) -> void:   # plants set by hand: every leaf close by, the light version beyond
	spread(near, null, xf, 0, swap, cell); spread(light, null, xf, swap, end, cell, false)
func hand_over(near: Dictionary, light: Dictionary, swap: float) -> void:
	for k: Vector2i in light: light[k].set_meta("swap", swap)
	for k: Vector2i in near: near[k].set_meta("near", swap); near[k].visibility_range_end = swap + 150.0; hold_on(near[k], light[Vector2i(floori(k.x / 2.0), floori(k.y / 2.0))])
func spin(p: Array, y := 0.0, k := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * p[2] * k), v3(p, y))
func cyl(r0: float, r1: float, h: float, n := 20) -> CylinderMesh:
	var c := CylinderMesh.new(); c.bottom_radius = r0; c.top_radius = r1; c.height = h; c.radial_segments = n; c.rings = 1; return c

# ---------- ground and roads ----------
func _ground() -> void:
	var tri := func(v: Array, y: float, mat: Material) -> void:
		if v.is_empty(): return
		var st := start()
		for i in range(0, v.size(), 3):
			var t := [v[i], v[i + 1], v[i + 2]]
			if (t[1][0] - t[0][0]) * (t[2][1] - t[0][1]) - (t[1][1] - t[0][1]) * (t[2][0] - t[0][0]) < 0: t.reverse()
			for q: Array in t: st.set_normal(Vector3.UP); st.set_uv(Vector2(q[0], q[1])); st.add_vertex(v3(q, y))
		done(st, mat)
	var lawn := Build.shader("res://shaders/lawn.gdshader", {"noise": noise, "soil": Build.tex("dense_sand_diff"), "alb": Build.tex("grass_ground_diff"), "nor": Build.tex("grass_ground_nor")})
	tri.call(W.lawn, 0.06, lawn); tri.call(W.grass, 0.03, lawn)
	var lot := Build.shader("res://shaders/road.gdshader", {"alb": Build.tex("asphalt_pit_lane_diff"), "nor": Build.tex("asphalt_pit_lane_nor"), "arm": Build.tex("asphalt_pit_lane_arm"), "macro": Build.tex("aerial_asphalt_01_diff"), "noise": noise, "half_width": 90000.0, "lanes": 90000, "painted": 0.0})
	tri.call(W.lots, 0.035, lot); tri.call(W.fore, 0.045, Build.pbr("concrete_pavement", 2.0, Color(0.92, 0.86, 0.78)))
	_parked()
	if W.has("soil"): tri.call(W.soil, 0.015, _sand(Color(0.36, 0.33, 0.30)))   # ploughed fields
	if W.has("crop"): tri.call(W.crop, 0.03, Build.shader("res://shaders/field.gdshader", {"noise": noise, "alb": Build.tex("grass_ground_diff"), "nor": Build.tex("grass_ground_nor")}))   # green fields
	if W.has("water"):
		var wt := Build.shader("res://shaders/canal.gdshader", {"noise": noise}); tri.call(W.water, 0.02, wt)
	for g: Array in W.get("iron", []):   # railway: ballast, sleepers, two rails
		var p := line(g, 0.0); var st := start(); sweep(st, p, PackedVector2Array([Vector2(-2.4, -0.05), Vector2(-1.7, 0.28), Vector2(1.7, 0.28), Vector2(2.4, -0.05)])); done(st, Build.pbr("concrete_wall_008", 0.7, Color(0.42, 0.38, 0.34)))
		st = start()
		for x in [-0.72, 0.72]: sweep(st, p, PackedVector2Array([Vector2(x - 0.04, 0.28), Vector2(x - 0.04, 0.44), Vector2(x + 0.04, 0.44), Vector2(x + 0.04, 0.28)]))
		done(st, Build.flat(Color(0.30, 0.22, 0.17), 0.4, 0.7), 600.0, false)
	tri.call(W.paths, 0.04, Build.pbr("concrete_pavement", 1.6, Color(1.0, 0.90, 0.76)))
func _parked() -> void:
	var was := get_child_count()
	if first:
		var hyper:=face(5796,184).affine_inverse()
		var fuel:=face(866,-44,0,PI).affine_inverse()
		W.slots=W.slots.filter(func(q):
			var f=fuel*v3(q)
			var h=hyper*v3(q)
			return not ((absf(f.x)<22 and absf(f.z)<18) or (h.x>-54 and h.x<62 and h.z>-100 and h.z<13)))
	var paints := [Color(0.62, 0.63, 0.64), Color(0.30, 0.31, 0.33), Color(0.018, 0.018, 0.020), Color(0.70, 0.70, 0.68), Color(0.24, 0.015, 0.018), Color(0.03, 0.06, 0.15)]; var lines: Array[Transform3D] = []
	if W.slots.is_empty(): return
	var slots := {}
	for q: Array in W.slots:
		if q[3] < 0 or q[3] >= 6: continue  # an empty bay still has a stripe
		var key := int(q[4]) * 6 + int(q[3])
		if not slots.has(key): slots[key] = []
		slots[key].append(q)
	for kind in 2:
		var m := Build.filler_car(kind); var all: Array[Transform3D] = []; var g := StandardMaterial3D.new(); g.albedo_color = Color(0.015, 0.02, 0.024); g.roughness = 0.05; g.metallic_specular = 0.8; g.cull_mode = BaseMaterial3D.CULL_DISABLED
		var colors := PackedColorArray()
		# Keep the original kind/paint order so that every car gets the same scale.
		for c in 6:
			var paint: Color = paints[c] if kind == 0 else paints[3]
			for q: Array in slots.get(kind * 6 + c, []):
				all.append(Transform3D(Basis(Vector3.UP, q[2]).scaled(Vector3.ONE * rng.randf_range(0.96, 1.04)), v3(q, 0.04)))
				colors.append(paint.srgb_to_linear())
		var pm := Build.flat(Color.WHITE, 0.32, 0.25)
		pm.clearcoat_enabled = true
		pm.clearcoat_roughness = 0.05
		pm.cull_mode = BaseMaterial3D.CULL_DISABLED
		pm.vertex_color_use_as_albedo = true
		spread(m[0], pm, all, 0, 900, 130, true, null, colors)
		spread(m[1], g, all, 0, 900); spread(m[2], Build.flat(Color(0.02, 0.02, 0.02), 0.85), all, 0, 500); spread(m[3], Build.flat(Color(0.6, 0.6, 0.6), 0.25, 0.6), all, 0, 400)
	for q: Array in W.slots: lines.append(Transform3D(Basis(Vector3.UP, q[2]), v3(q, 0.045) + Basis(Vector3.UP, q[2]) * Vector3(1.375, 0, 0)))
	var lm := BoxMesh.new(); lm.size = Vector3(0.1, 0.01, 5.0); spread(lm, Build.flat(Color(0.55, 0.54, 0.50), 0.7), lines, 0, 350, 130, false)
	for i in range(was, get_child_count()): get_child(i).set_meta("parked", true)   # a meeting of friends takes them away
func _sand(c: Color) -> ShaderMaterial:
	return Build.shader("res://shaders/ground.gdshader", {"alb": Build.tex("dense_sand_diff"), "nor": Build.tex("dense_sand_nor"), "arm": Build.tex("dense_sand_arm"), "noise": noise, "tint": c})

func _street_materials() -> Dictionary:
	var joint := Build.flat(Color(0.075, 0.075, 0.08), 0.6); joint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats := {}
	for r: Dictionary in W.roads:
		var half: float = r.half; var key := "%s%s" % [r.half, r.k == "service"]
		if not mats.has(key):
			mats[key] = Build.shader("res://shaders/road.gdshader", {"alb": Build.tex("asphalt_pit_lane_diff"), "nor": Build.tex("asphalt_pit_lane_nor"), "arm": Build.tex("asphalt_pit_lane_arm"),
				"macro": Build.tex("aerial_asphalt_01_diff"), "noise": noise, "half_width": half, "lanes": int(r.lanes), "painted": 1.0 if r.lanes > 1 else 0.0})
	var kerb := Build.shader("res://shaders/kerb.gdshader", {"alb": Build.tex("concrete_wall_009_diff"), "nor": Build.tex("concrete_wall_009_nor"), "noise": noise})
	var pave := Build.pbr("concrete_pavement", 1.6, Color(0.84, 0.79, 0.71)); var sand := _sand(Color(1.22, 0.98, 0.74))
	mats.merge({"joint":joint, "cast":cast, "kerb":kerb, "pave":pave, "sand":sand})
	return mats

# Increment the revision when the sweep profiles or quad format change.
func street_key() -> int:
	return hash([1, W.roads, W.kerbs, W.strips])

func _street_geometry(mats: Dictionary) -> void:
	var joint: Material = mats.joint
	var kerb: Material = mats.kerb
	var pave: Material = mats.pave
	var sand: Material = mats.sand
	for r: Dictionary in W.roads:
		var half: float = r.half; var e: float = half + r.sh; var y: float = r.y; var key := "%s%s" % [r.half, r.k == "service"]
		var path := line(r.p, y)
		if r.bridge:
			for i in path.size(): path[i].y = y + r.h[i]
		var prof := PackedVector2Array([Vector2(-e - 0.6, -y - 0.05), Vector2(-e, 0), Vector2(0, 0.004), Vector2(e, 0), Vector2(e + 0.6, -y - 0.05)])
		if r.bridge: prof = PackedVector2Array([Vector2(-e, 0), Vector2(0, 0.004), Vector2(e, 0)])
		var a := 0
		while a < path.size() - 1:
			var b := mini(a + 60, path.size() - 1); var st := start()
			var d := 0.0
			# own loop: the shader needs UV.x measured from the middle of the road
			var prev := []
			for i in range(a, b + 1):
				var t := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]; var rr := Vector3(-t.z, 0, t.x).normalized(); var row := []
				for q in prof: row.append(path[i] + rr * q.x + Vector3.UP * q.y)
				if i > a:
					var l := path[i].distance_to(path[i - 1]); var s0 := a * 4.0 + d; d += l
					for k in prof.size() - 1: Build.quad(st, prev[k], row[k], row[k + 1], prev[k + 1], Vector2(prof[k].x, s0), Vector2(prof[k].x, s0 + l), Vector2(prof[k + 1].x, s0 + l), Vector2(prof[k + 1].x, s0))
				prev = row
			done(st, mats[key], 0.0 if e > 5 else 1500.0)
			if r.bridge:
				st = start()
				sweep(st, path, PackedVector2Array([Vector2(e, 0), Vector2(e, 0.85), Vector2(e + 0.28, 0.85), Vector2(e + 0.28, -1.0), Vector2(e - 1.5, -1.6), Vector2(-e + 1.5, -1.6), Vector2(-e - 0.28, -1.0), Vector2(-e - 0.28, 0.85), Vector2(-e, 0.85), Vector2(-e, 0)]), a, b)
				done(st, cast)
				if half > 5:   # steel joints between the spans
					st = start()
					for i in range(ceili(a / 7.0) * 7, b, 7):
						var t := path[i + 1] - path[i]; var rr := Vector3(-t.z, 0, t.x).normalized() * (e - 0.05); var f := t.normalized() * 0.17; var o := path[i] + Vector3.UP * 0.016
						Build.quad(st, o - rr - f, o - rr + f, o + rr + f, o + rr - f, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0))
					done(st, joint, 260.0, false)
				if range(a, b + 1).any(func(i): return path[i].y < 3.6):   # solid ramp until there is room for piers
					st = start(); var low := func(i: int) -> PackedVector2Array: var foot := -path[i].y - 0.1 if path[i].y < 3.6 else -1.05; return PackedVector2Array([Vector2(e + 0.24, -0.9), Vector2(e + 0.24, minf(foot, -0.95)), Vector2(-e - 0.24, minf(foot, -0.95)), Vector2(-e - 0.24, -0.9)])
					sweep(st, path, PackedVector2Array(), a, b, low); done(st, cast)
			a = b
	for k: Array in W.kerbs:
		var p := line(k, 0.03); var a := 0
		while a < p.size() - 1:
			var b := mini(a + 120, p.size() - 1); var st := start()
			sweep(st, p, PackedVector2Array([Vector2(-0.16, -0.1), Vector2(-0.16, 0.21), Vector2(-0.12, 0.25), Vector2(0.12, 0.25), Vector2(0.16, 0.21), Vector2(0.16, -0.1)]), a, b); done(st, kerb, 700.0); a = b
	# raised strips: tan paving between the main and service roads, orange sand under the monorail
	# The sand height needs continuous CPU samples even with a baked GPU texture.
	var heights := FastNoiseLite.new()
	heights.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	heights.frequency = 0.012
	heights.fractal_octaves = 5
	for q: Dictionary in W.strips:
		var st := start(); var n: int = q.a.size(); var wide: bool = q.w > 9; var prev := []
		for i in n:
			var a := v3(q.a[i], 0.20); var b := v3(q.b[i], 0.20); var row := []
			for k in 7:
				var f := k / 6.0; var p := a.lerp(b, f)
				if wide: p.y += 0.16 * sin(f * PI) + heights.get_noise_2d(p.x * 9.0, p.z * 9.0) * 0.16 * sin(f * PI)
				row.append(p)
			if i > 0:
				for k in 6:
					var u := Vector2(k, i)
					if (row[6] - row[0]).cross(row[0] - prev[0]).y > 0: Build.quad(st, prev[k], row[k], row[k + 1], prev[k + 1], u, u, u, u)
					else: Build.quad(st, prev[k + 1], row[k + 1], row[k], prev[k], u, u, u, u)
			prev = row
		done(st, sand if wide else pave, 0.0, false)

func _streets() -> void:
	var mats := _street_materials()
	var file := "res://world/baked/p%d.res" % number
	var cache: Resource
	if ResourceLoader.exists(file):
		cache = ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE)
	if cache and cache.get_meta("key", -1) == street_key() and cache.has_meta("chunks"):
		# Decode in small blocks to keep transient memory bounded on phones.
		for chunk: Array in cache.get_meta("chunks"):
			var bytes: PackedByteArray = chunk[1].decompress(chunk[0], FileAccess.COMPRESSION_ZSTD)
			for entry: Array in bytes_to_var(bytes):
				var m := Build.add(self, null, mats[entry[0]])
				m.visibility_range_end = entry[1]
				m.set_meta("arrays", entry[2])
	else:
		_street_geometry(mats)
	var fp: Array[Transform3D] = []
	for f: Array in W.fly: fp.append(Transform3D(Basis(Vector3.UP, f[2]).scaled(Vector3(1, f[3] - 1.2, 1)), Vector3(f[0], (f[3] - 1.2) * 0.5, f[1])))
	spread(cyl(0.9, 0.9, 1.0), cast, fp, 0, 0, 400)

# ---------- monorail ----------
func _line() -> void:
	var cast := Build.pbr("concrete_wall_008", 3.2, Color(0.80, 0.84, 0.90)); var steel := Build.flat(Color(0.20, 0.21, 0.22), 0.75); var rail := Build.flat(Color(0.035, 0.035, 0.04), 0.6)   # cooler than the bridges
	for b: Array in W.beams:
		var p := PackedVector3Array()
		for q: Array in b: p.append(Vector3(q[0], q[1] + 0.3, q[2]))
		var a := 0
		var prof := func(i: int) -> PackedVector2Array:
			var y := 0.34 * (1.0 - minf(1.0, b[i][3] / 0.88))   # one clean straight-sided beam, only a hand deeper where it rests on a pier
			return PackedVector2Array([Vector2(-0.34, y), Vector2(-0.40, y + 0.08), Vector2(-0.40, 2.04), Vector2(-0.34, 2.10), Vector2(0.34, 2.10), Vector2(0.40, 2.04), Vector2(0.40, y + 0.08), Vector2(0.34, y), Vector2(-0.34, y)])
		while a < p.size() - 1:
			var e := mini(a + 70, p.size() - 1); var st := start(); sweep(st, p, PackedVector2Array(), a, e, prof); done(st, cast)
			st = start()   # the power rail in its groove, both sides
			for z in [-1.0, 1.0]: sweep(st, p, PackedVector2Array([Vector2(0.39, 1.36), Vector2(0.44, 1.36), Vector2(0.44, 1.26), Vector2(0.39, 1.26)] if z > 0 else [Vector2(-0.39, 1.26), Vector2(-0.44, 1.26), Vector2(-0.44, 1.36), Vector2(-0.39, 1.36)]), a, e)
			done(st, rail, 420.0, false); a = e
	_catwalk(steel)
	# round column with the wide V head seen all along the corridor; some carry advertising wraps
	var by := {}; var col: Array[Transform3D] = []; var wrap := []; var seat: Array[Transform3D] = []
	for k in Ads.TALL: wrap.append([] as Array[Transform3D])
	var i := 0
	for q: Array in W.piers:
		i += 1
		var k := snappedf(q[3], 0.25); var h: float = q[4]; var o := Vector3(q[0], 0, q[1]); var b := Basis(Vector3.UP, q[2] - PI / 2)
		if not by.has(k): by[k] = [] as Array[Transform3D]
		for z in ([-1.0, 1.0] if q[3] > 0.5 else [0.0]): seat.append(Transform3D(b, o + b.x * z * q[3] + Vector3.UP * (h + 0.16)))
		by[k].append(Transform3D(b, o + Vector3.UP * h))
		col.append(Transform3D(b.scaled_local(Vector3(1, h - 2.4, 1)), o + Vector3.UP * (h - 2.4) * 0.5))
		if q[5] == 0 and (i / 9) % 3 == 1:
			wrap[(i / 9) % Ads.TALL].append(Transform3D(b, o + Vector3.UP * 3.4))
	spread(cyl(1.0, 1.0, 1.0, 36), cast, col, 0, 0, 300)
	for k in Ads.TALL:
		if wrap[k].size(): spread(cyl(1.015, 1.015, 5.2, 36), Ads.wrap[k], wrap[k], 0, 900, 300)
	var sm := BoxMesh.new(); sm.size = Vector3(0.9, 0.36, 1.3); spread(sm, cast, seat, 0, 700, 300)
	var jm := BoxMesh.new(); jm.size = Vector3(0.815, 2.11, 0.05); var gaps: Array[Transform3D] = []   # the joint between two beams
	for t in seat: gaps.append(t.translated(Vector3.UP * 1.20))
	spread(jm, rail, gaps, 0, 350, 300, false)
	for k: float in by:
		var w := k + 1.0; var st := start(); var d := 1.05
		var c := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, -0.75), Vector2(1.0, -2.45), Vector2(-1.0, -2.45), Vector2(-w, -0.75)])
		for s in [1.0, -1.0]:
			for j in range(1, 5):
				var t := [c[0], c[j], c[j + 1]]
				if s < 0: t.reverse()
				for v: Vector2 in t: st.set_normal(Vector3(0, 0, s)); st.set_uv(v); st.add_vertex(Vector3(v.x, v.y, d * s))
		for j in 6:
			var a := c[j]; var b := c[(j + 1) % 6]
			Build.quad(st, Vector3(a.x, a.y, d), Vector3(a.x, a.y, -d), Vector3(b.x, b.y, -d), Vector3(b.x, b.y, d), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		spread(st.commit(), cast, by[k], 0, 0, 300)

	var st := start()
	for q: Array in W.get("portals", []):   # where the line passes over the asphalt: a leg on each side and a beam between them
		var a := Vector3(q[0], 0, q[1]); var b := Vector3(q[2], 0, q[3]); var h: float = q[4]; var d := b - a; var t := Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), a)
		for x in [0.0, d.length()]: bx(st, t, Vector3(x, (h - 1.0) * 0.5, 0), Vector3(1.5, h - 1.0, 1.7))
		bx(st, t, Vector3(d.length() * 0.5, h - 1.0, 0), Vector3(d.length() + 2.4, 2.0, 2.0))
	if W.get("portals", []).size(): done(st, cast)
func _catwalk(steel: Material) -> void:   # the walkway for the workers between the two beams, with its railing
	if W.get("two", []).size() < 2: return
	var two := Mono.tracks(W); var mid := PackedVector3Array(); var j := 0; var runs := []; var post: Array[Transform3D] = []; var arm: Array[Transform3D] = []; var stop: Array[Vector3] = []
	for s: Dictionary in W.stations: stop.append(Vector3(s.p[0][0] + s.p[4][0], 0, s.p[0][1] + s.p[4][1]) * 0.5)
	for a in two[0].p:
		while j < two[1].p.size() - 1 and two[1].p[j + 1].distance_squared_to(a) < two[1].p[j].distance_squared_to(a): j += 1
		var b := two[1].p[j]; var gap := a.distance_to(b); var m := (a + b) * 0.5
		if gap < 3.7 or gap > 8.0 or stop.any(func(q): return Vector2(q.x - m.x, q.z - m.z).length() < 62.0):
			if mid.size() > 4: runs.append(mid)
			mid = PackedVector3Array(); continue
		if mid.is_empty() or mid[-1].distance_to(m) > 3.9:
			mid.append(m); var d := (a - b).normalized(); var t := Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), m)
			for z in [-0.40, 0.40]: post.append(t * Transform3D(Basis(), Vector3(z, 2.07, 0)))
			if mid.size() % 2: arm.append(t * Transform3D(Basis().scaled(Vector3(gap - 0.7, 1, 1)), Vector3(0, 1.37, 0)))
	if mid.size() > 4: runs.append(mid)
	for r: PackedVector3Array in runs:
		var a := 0
		while a < r.size() - 1:
			var e := mini(a + 40, r.size() - 1); var st := start(); sweep(st, r, PackedVector2Array([Vector2(-0.43, 1.45), Vector2(-0.43, 1.53), Vector2(0.43, 1.53), Vector2(0.43, 1.45), Vector2(-0.43, 1.45)]), a, e)
			for x in [-0.40, 0.40]:
				for y in [2.07, 2.61]: sweep(st, r, PackedVector2Array([Vector2(x - 0.03, y - 0.03), Vector2(x - 0.03, y + 0.03), Vector2(x + 0.03, y + 0.03), Vector2(x + 0.03, y - 0.03), Vector2(x - 0.03, y - 0.03)]), a, e)
			done(st, steel, 450.0, false); a = e
	var pm := BoxMesh.new(); pm.size = Vector3(0.05, 1.12, 0.05); spread(pm, steel, post, 0, 220, 300, false); var am := BoxMesh.new(); am.size = Vector3(1, 0.14, 0.12); spread(am, steel, arm, 0, 450, 300, false)

# ---------- poles, small ads, gantries ----------
func _furniture() -> void:
	var pole: Array[Transform3D] = []; var fixtures: Array[Transform3D] = []; var foot: Array[Transform3D] = []; var ad: Array[Transform3D] = []
	var i := 0
	for q: Array in W.lamps:
		var b := Basis(Vector3.UP, q[2]); var o := v3(q, q[4] if q.size() > 4 else 0.0); i += 1
		pole.append(Transform3D(Basis.IDENTITY, o + Vector3.UP * 6.1)); foot.append(Transform3D(b, o + Vector3.UP * 0.35))
		fixtures.append(Transform3D(b, o))
		if (i / 12) % 2 == 0 and q.size() < 5: ad.append(Transform3D(b, o + Vector3.UP * 4.4))
	var grey := Build.flat(Color(0.30, 0.34, 0.39), 0.45, 0.6)
	spread(cyl(0.13, 0.055, 12.0, 14), grey, pole, 0, 1400, 260)
	# Both arms and both lights share material and distance. Instance the assembly once.
	var fixture := start()
	var arm := cyl(0.045, 0.035, 2.0, 10)
	var hb := BoxMesh.new()
	hb.size = Vector3(0.62, 0.07, 0.26)
	for side: float in [-1.0, 1.0]:
		fixture.append_from(arm, 0, Transform3D(Basis(Vector3.BACK, -side * deg_to_rad(74)), Vector3(side * 0.95, 12.25, 0)))
		fixture.append_from(hb, 0, Transform3D(Basis(Vector3.BACK, side * deg_to_rad(10)), Vector3(side * 2.15, 12.56, 0)))
	spread(fixture.commit(), grey, fixtures, 0, 900, 260)
	var fb := BoxMesh.new(); fb.size = Vector3(0.55, 0.5, 0.55); spread(fb, cast, foot, 0, 500, 260)
	# portrait light boxes: on lamp posts in rows, and on short stands
	var box := BoxMesh.new(); box.size = Vector3(1.25, 2.1, 0.2); var stand: Array[Transform3D] = []
	for q: Array in W.mupi:
		var b := Basis(Vector3.UP, q[2]); stand.append(Transform3D(b, v3(q, 0.9))); ad.append(Transform3D(b, v3(q, 2.6)))
	var sb := BoxMesh.new(); sb.size = Vector3(0.14, 1.6, 0.14); spread(sb, dark, stand, 0, 500, 260); spread(box, dark, ad, 0, 900, 260)
	var face := _faces(Vector2(1.13, 1.98), 0.112)
	for k in Ads.TALL:   # a row of lamp posts carries one advert
		var xs: Array[Transform3D] = []
		for j in ad.size():
			if (j / 10 + number) % Ads.TALL == k: xs.append(ad[j])
		if xs.size(): spread(face, Ads.tall[k], xs, 0, 900, 260)
	for g: Array in W.get("gantries", []): _gantry(g[0], g[1])
	if not first: return
	_gantry(620, [["طريق وصلة دهشور", "Dahshur Link Rd.", 0], ["الشيخ زايد", "Sheikh Zayed", 1], ["محور ٢٦ يوليو", "26th of July Corridor", 1]])
	_gantry(2560, [["المدينة التعليمية", "Educational City", 0], ["الشيخ زايد", "Sheikh Zayed", 1], ["ميدان لبنان", "Lebanon Sq.", 1]])
	_gantry(3500, [["الشيخ زايد - مدخل ٢", "Sheikh Zayed Gate 2", 0], ["ميدان لبنان", "Lebanon Sq.", 1], ["القاهرة", "Cairo", 1]])
	_gantry(5180, [["الشيخ زايد - مدخل ١", "Sheikh Zayed Gate 1", 0], ["طريق إسكندرية الصحراوي", "Alexandria Desert Rd.", 1], ["القاهرة", "Cairo", 1]])

func lift(s: float) -> float: return 0.0 if up.is_empty() else up[clampi(rs.bsearch(s), 0, up.size() - 1)]
# concrete barriers along both edges of the race road, one light piece every three metres
const RAIL := 7.86              # metres from the middle of the road to the inner foot of the barrier
func _rails() -> void:
	var prof := [Vector2(0, 0), Vector2(0.03, 0.08), Vector2(0.17, 0.30), Vector2(0.22, 0.86), Vector2(0.38, 0.86), Vector2(0.43, 0.30), Vector2(0.57, 0.08), Vector2(0.60, 0)]; var st := start(); var z := 1.47; var v := 0.0
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]; var b: Vector2 = prof[i + 1]; var l := a.distance_to(b)
		Build.quad(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, -z), Vector2(0, v), Vector2(0, v + l), Vector2(z * 2, v + l), Vector2(z * 2, v)); v += l
	for k in [1.0, -1.0]:   # the ends
		for i in 3:
			var a: Vector2 = prof[i]; var b: Vector2 = prof[i + 1]; var c: Vector2 = prof[6 - i]; var d: Vector2 = prof[7 - i]
			if k > 0: Build.quad(st, Vector3(d.x, d.y, z), Vector3(c.x, c.y, z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z), d, c, b, a)
			else: Build.quad(st, Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(c.x, c.y, -z), Vector3(d.x, d.y, -z), a, b, c, d)
	st.generate_tangents(); var mesh := st.commit(); var plain: Array[Transform3D] = []; var mark: Array[Transform3D] = []; var doors := {}
	var rail_path := Array(rt)
	# Only the rendered strips include the interpolated end cuts between adjacent chunks.
	# Snap the barrier ends to them, without shifting any landmark's local chainage.
	for end in [0,-1]:
		var closest := 4.1
		for road in W.roads:
			if road.k not in ["trunk","motorway"] or road.p.is_empty(): continue
			var pt := Vector2(road.p[end][0],road.p[end][1])
			var gap := rt[end].distance_to(pt)
			if gap < closest:
				closest = gap
				rail_path[end] = pt
	var L := Lane.make(rail_path,4,0.0,up)
	var count := maxi(1,roundi(L.length/3.))
	for index in count:
		var s := (index+0.5)*L.length/count
		for side in [1.0, -1.0]:   # x of the piece points away from the road
			var f := L.frame(s, RAIL * side); f.basis = f.basis * Basis(Vector3.UP, PI if side > 0 else 0.0); f.basis = Basis(f.basis.x, Vector3.UP, f.basis.z); f.origin.y += 0.09
			if up.size() and absf(L.slope(s)) > 0.002: f.basis = Basis(f.basis.x, Vector3.UP, f.basis.z + Vector3.UP * L.slope(s) * (1.0 if side > 0 else -1.0))
			if side < 0 and Pit.gate(s+W.base):
				var site:=snappedf(s+W.base,1000.)
				if not doors.has(site): doors[site]=[[] as Array[Transform3D],s+W.base]
				doors[site][0].append(f)
				continue
			plain.append(f)
			if index % 4 == 0: mark.append(f * Transform3D(Basis.IDENTITY, Vector3(0.195, 0.66, 0)))
	var cm := Build.pbr("concrete_wall_008", 1.7, Color(1.0, 0.98, 0.94)); cm.emission_enabled = true; cm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; cm.emission_texture = cm.albedo_texture; cm.emission = Color(0.80, 0.78, 0.74); cm.emission_energy_multiplier = 0.16   # light thrown back by the road
	spread(mesh, cm, plain, 0, 760, 195)
	for k in doors:
		var g := spread(mesh, cm, doors[k][0], 0, 760, 195)
		for c in g: g[c].set_meta("s", doors[k][1]); g[c].add_to_group("pit_gate")
	var rb := BoxMesh.new(); rb.size = Vector3(0.03, 0.10, 0.16); var rm := Build.flat(Color(0.85, 0.42, 0.02), 0.25); rm.emission_enabled = true; rm.emission = Color(0.9, 0.38, 0.02); rm.emission_energy_multiplier = 0.5; spread(rb, rm, mark, 0, 170, 195, false)
func _gantry(s: float, panels: Array) -> void:
	# arched lattice truss on ladder legs, as on the real road; it faces drivers coming along the route
	var t := face(s, 0, 0, -PI / 2); t.origin.y += lift(s); var st := start(); var L := 8.9
	var y := func(x: float) -> float: return 7.2 + 0.9 * (1.0 - pow(x / L, 2))
	var bar := func(a: Vector3, b: Vector3, r: float) -> void:
		var d := b - a; var ax := Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
		bx(st, t * Transform3D(ax, (a + b) * 0.5), Vector3.ZERO, Vector3(r, r, d.length()))
	for sx in [-1.0, 1.0]:
		for z in [-0.45, 0.45]: bar.call(Vector3(sx * L, 0, z), Vector3(sx * L, 7.3 + 1.1, z), 0.2)
		for k in 9: bar.call(Vector3(sx * L, 0.6 + k * 0.85, -0.45), Vector3(sx * L, 0.6 + k * 0.85, 0.45), 0.09)
	for k in 14:
		var a := -L + k * L / 7.0; var b := a + L / 7.0
		for z in [-0.45, 0.45]:
			for h in [0.0, 1.15]: bar.call(Vector3(a, y.call(a) + h, z), Vector3(b, y.call(b) + h, z), 0.12)
			bar.call(Vector3(a, y.call(a), z), Vector3(b, y.call(b) + 1.15, z), 0.07); bar.call(Vector3(b, y.call(b), z), Vector3(b, y.call(b) + 1.15, z), 0.07)
	done(st, Build.flat(Color(0.12, 0.17, 0.26), 0.45, 0.5), 1500.0)
	var navy := Build.flat(Color(0.010, 0.030, 0.085), 0.9); var green := Build.flat(Color(0.008, 0.11, 0.060), 0.9); navy.metallic_specular = 0.12; green.metallic_specular = 0.12; var rim := Build.flat(Color(0.8, 0.8, 0.8), 0.4)
	for k in panels.size():
		var x := (k - 1) * 5.2; var p: Array = panels[panels.size() - 1 - k] ; var o := Vector3(x, 8.55, 0.62)
		solid(t, o, Vector3(5.0, 2.7, 0.08), rim); solid(t, o + Vector3(0, 0, 0.02), Vector3(4.86, 2.56, 0.08), navy); solid(t, o + Vector3(0, 0.72, 0.035), Vector3(4.86, 1.12, 0.08), green)
		text(p[0], 0.62 if (p[0] as String).length() < 15 else 0.50, t, o + Vector3(0, 0.72, 0.09), Color(0.95, 0.95, 0.95)); text(p[1], 0.44, t, o + Vector3(0, -0.22, 0.09), Color(0.95, 0.85, 0.35))
		text("↑" if p[2] == 1 else "↗", 0.6, t, o + Vector3(0, -0.86, 0.09), Color(0.95, 0.95, 0.95))

# ---------- planting ----------
# trunk and leaves as one piece: half as many things to go through for every picture
func whole(p: Array, wood: Material, leaf: Material) -> ArrayMesh:
	var o := ArrayMesh.new()
	for i in 2: o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (p[i] as ArrayMesh).surface_get_arrays(0)); o.surface_set_material(i, [wood, leaf][i])
	return o
func _green() -> void:
	var bark := Build.shader("res://shaders/bark.gdshader", {"noise": noise}); var wood := Build.shader("res://shaders/bark.gdshader", {"noise": noise, "rings": 0.0}); var palm := Build.shader("res://shaders/leaf.gdshader", {})
	var leaf := Build.shader("res://shaders/leaf.gdshader", {"young": Color(0.085, 0.125, 0.036), "tip": Color(0.150, 0.200, 0.065)})
	var clip := Build.shader("res://shaders/leaf.gdshader", {"young": Color(0.040, 0.085, 0.018), "tip": Color(0.085, 0.150, 0.030)})
	var dry := Build.shader("res://shaders/leaf.gdshader", {"young": Color(0.115, 0.120, 0.060), "tip": Color(0.225, 0.215, 0.120)})
	# every plant has a detailed version for close by and a light one for far away
	var kind := func(src: Array, variants: int, near: Callable, far_: Callable, m: Material, swap: float, end: float, y: float, last := Callable()) -> void:
		for v in variants:
			var xf: Array[Transform3D] = []
			for i in range(v, src.size(), variants): xf.append(spin(src[i], y))
			var trunk: Material = bark if m == palm else wood; var a := spread(whole(near.call(v), trunk, m), null, xf, 0, swap, 70)
			if far_.is_valid():
				var b := whole(far_.call(v), trunk, m)   # the shadow comes from the light version: same shape on the ground, a tenth of the leaves
				for n in a.values(): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for n in spread(b, null, xf, 0, 280.0, 140).values(): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; n.set_meta("shade", true)
				hand_over(a, spread(b, null, xf, swap, end, 140, false, whole(last.call(v), trunk, m) if last.is_valid() else null), swap)
	kind.call(W.palms, 3, func(v): return Build.palm(v + 3, 5.4 + v * 0.9), func(v): return Build.palm(v + 3, 5.4 + v * 0.9, 3), palm, 190.0, 1000.0, -0.05, func(v): return Build.palm(v + 3, 5.4 + v * 0.9, 7))
	kind.call(W.trees, 3, func(v): return Build.tree(40 + v, 2.2 + v * 0.3, Vector3(1.9, 1.6, 1.9), 13, 4200, 0.17), func(v): return Build.tree(40 + v, 2.2 + v * 0.3, Vector3(1.9, 1.6, 1.9), 13, 420, 0.52), leaf, 175.0, 900.0, -0.05, func(v): return Build.tree(40 + v, 2.2 + v * 0.3, Vector3(1.9, 1.6, 1.9), 7, 110, 1.0))
	kind.call(W.ball, 2, func(v): return Build.tree(60 + v, 1.5, Vector3(1.0, 0.95, 1.0), 16, 3600, 0.10), func(v): return Build.tree(60 + v, 1.5, Vector3(1.0, 0.95, 1.0), 16, 420, 0.30), clip, 155.0, 600.0, 0.0)
	kind.call(W.bush, 3, func(v): return Build.tree(70 + v, 0.05, Vector3(0.6, 0.4, 0.6), 7, 800, 0.09), func(v): return Build.tree(70 + v, 0.05, Vector3(0.6, 0.4, 0.6), 7, 170, 0.20), dry, 120.0, 230.0, 0.24)

# ---------- ordinary buildings ----------
func wall(st: SurfaceTool, p: Array, h: float, c: Color, y0 := -0.3) -> void:
	var u := 0.0
	for i in p.size():
		var a := v3(p[i]); var b := v3(p[(i + 1) % p.size()]); var l := a.distance_to(b); var n := maxf(1.0, roundf(l / 3.4)) * 3.4
		st.set_color(c)
		Build.quad(st, b + Vector3.UP * y0, b + Vector3.UP * h, a + Vector3.UP * h, a + Vector3.UP * y0, Vector2(u, 0), Vector2(u, h), Vector2(u + n, h), Vector2(u + n, 0)); u += n
func ccw(p: Array) -> Array:   # so that wall() faces outwards
	var a := 0.0
	for i in p.size():
		var q: Array = p[i]; var r: Array = p[(i + 1) % p.size()]
		a += q[0] * r[1] - r[0] * q[1]
	if a < 0: p = p.duplicate(); p.reverse()
	return p
func cap(st: SurfaceTool, p: Array, y: float) -> void:
	var v := PackedVector2Array()
	for q: Array in p: v.append(Vector2(q[0], q[1]))
	var t := Geometry2D.triangulate_polygon(v)
	for i in range(0, t.size(), 3):
		var k := [v[t[i]], v[t[i + 1]], v[t[i + 2]]]
		if (k[1] - k[0]).cross(k[2] - k[0]) < 0: k.reverse()
		for q: Vector2 in k: st.set_normal(Vector3.UP); st.set_uv(q); st.add_vertex(Vector3(q.x, y, q.y))
func plaster(win: Vector2, fh := 3.2) -> ShaderMaterial:
	return Build.shader("res://shaders/facade.gdshader", {"wall": Build.tex("concrete_wall_009_diff"), "wall_n": Build.tex("concrete_wall_009_nor"), "noise": noise, "tint": Color(1, 1, 1), "floor_h": fh, "win": win})

func _houses() -> void:
	Homes.build(self)
	# mapped buildings without a model of their own
	var own := ["جالريا 40", "أركان بلازا مول", "Crown Plaza Hotel - West Cairo", "هايبر وان Hyper One", "Nile University", "Sheikh Zayed", "موبيل 1", "هيئة المجتمعات العمرانية الجديدة"]
	for b: Dictionary in W.buildings:
		if first and b.id == 1559853880.0:
			preload("res://visual/isle.gd").new().build(self,b)
			continue
		if b.name in own or b.name in P.own or b.id == 1319214387.0 or b.id == 1319212822.0: continue
		var p: Array = ccw(b.p); var mall: bool = b.name != "" or b.id in [1470403447.0, 1470398449.0, 1470398458.0]; var small := _area(p) < 260
		if b.name == "": _shell(p, 0, 3 if not small else 2, 3.8, 5.0, {}) if mall else _plain(p, 10.0 if not small else 6.4) if not b.has("floors") else _plain(p, b.floors * 3.2 + 0.8, Color(0.62, 0.36, 0.25) if W.get("brick", false) and int(b.id) % 2 else Color(0.9, 0.84, 0.74))
		elif small: _plain(p, 5.2)
		else: _shell(p, 0, mini(int(b.get("floors", 4)), 12) if b.name != "The ISLE" else 3, 4.2, 6.0, {"stone": [stone, white, cast][int(b.id) % 3], "pier": 0.7, "band": 1.1})
		if b.name != "" and not small: _name(b.name if b.en == "" or b.name.contains("Isle") else b.name + "\n" + b.en, p, 17.0 if b.name != "The ISLE" else 11.5)
		elif b.name != "": _name(b.name, p, 4.4, 0.8)
# One static occluder per piece. Crossed panels lie strictly inside solid
# skyline blocks. No shopfronts, bridges, balconies or transparent surfaces.
var skyline: ArrayOccluder3D
var near_panels := {}
var active_panels := {}
const BLOCK_SIZE := 96.0

# Only convex, closed, opaque buildings. An inset panel is wholly inside
# the solid footprint, even when approaching the wall at a grazing angle.
func _plain_panels(p: Array, height: float) -> void:
	if height < 9.0 or p.size() < 3: return
	var polygon := PackedVector2Array()
	for point in p: polygon.append(Vector2(point[0], point[1]))
	for i in polygon.size():
		if (polygon[i] - polygon[i-1]).cross(polygon[(i+1) % polygon.size()] - polygon[i]) < 0.0: return
	for i in polygon.size():
		var a := polygon[i-1]
		var b := polygon[i]
		if a.distance_squared_to(b) < 900.0: continue
		var d := a.direction_to(b)
		var inside := Vector2(-d.y, d.x) * 1.5
		a += inside + 2.0 * d
		b += inside - 2.0 * d
		if not Geometry2D.is_point_in_polygon(a, polygon) or not Geometry2D.is_point_in_polygon(b, polygon): continue
		var cell := Vector2i(((a + b) * 0.5 / BLOCK_SIZE).floor())
		var pair: Array = near_panels.get_or_add(cell, [PackedVector3Array(), PackedInt32Array()])
		var u := Vector3(a.x, 1.0, a.y)
		var v := Vector3(b.x, 1.0, b.y)
		var up_ := Vector3.UP * (height - 2.5)
		var j: int = pair[0].size()
		pair[0].append_array([u, u + up_, v + up_, v])
		pair[1].append_array([j,j+1,j+2,j,j+2,j+3])

func update_panels(eye: Vector3) -> bool:
	var local := eye - global_position
	var cell := Vector2i(floori(local.x / BLOCK_SIZE), floori(local.z / BLOCK_SIZE))
	for key: Vector2i in active_panels.keys():
		if (key - cell).length_squared() > 5:
			active_panels[key].free()
			active_panels.erase(key)
	for x in range(cell.x-1, cell.x+2):
		for z in range(cell.y-1, cell.y+2):
			var key := Vector2i(x, z)
			if active_panels.has(key) or not near_panels.has(key): continue
			var pair: Array = near_panels[key]
			var mesh := ArrayOccluder3D.new()
			mesh.set_arrays(pair[0], pair[1])
			var instance := OccluderInstance3D.new()
			instance.occluder = mesh
			add_child(instance)
			active_panels[key] = instance
	return not active_panels.is_empty()

var blocker: OccluderInstance3D
func _skyline_occluder(blocks: Array) -> void:
	var v := PackedVector3Array()
	var ids := PackedInt32Array()
	for block: Array in blocks:
		# Merge limits visibility for groups spanning 40 m or less. Require
		# widely separated centers so the occluder cannot outlive its wall.
		var center := v3(block[0])
		var wide := false
		for item: Array in block:
			var delta := v3(item) - center
			if maxf(absf(delta.x), absf(delta.z)) > 45.0:
				wide = true
				break
		if not wide: continue
		for b: Array in block:
			var height: float = b[5] * 3.2
			if minf(b[3], b[4]) < 8.0 or height < 9.0 or height * maxf(b[3], b[4]) < 600.0: continue
			var t := Transform3D(Basis(Vector3.UP, b[2]), v3(b))
			for edge in [Vector3.RIGHT * (b[3] * 0.5 - 1.5), Vector3.BACK * (b[4] * 0.5 - 1.5)]:
				var a: Vector3 = t * edge
				var z: Vector3 = t * (-edge)
				var top := Vector3.UP * (height - 1.5)
				var j := v.size()
				v.append_array([a + Vector3.UP, a + top, z + top, z + Vector3.UP])
				ids.append_array([j, j+1, j+2, j, j+2, j+3])
	if not ids.is_empty():
		skyline = ArrayOccluder3D.new()
		skyline.set_arrays(v, ids)

func activate_skyline() -> void:
	if skyline and not blocker:
		blocker = OccluderInstance3D.new()
		blocker.occluder = skyline
		add_child(blocker)

func clear_panels() -> void:
	for instance in active_panels.values(): instance.free()
	active_panels.clear()

func deactivate_skyline() -> void:
	clear_panels()
	if blocker:
		blocker.free()
		blocker = null

func _town() -> void:
	# the town beyond the front rows: plain blocks, only ever seen from far away
	var g := {}; var m := plaster(Vector2(0.44, 0.48)); var tints := [Color(0.90, 0.78, 0.62), Color(0.84, 0.70, 0.54), Color(0.93, 0.88, 0.78), Color(0.78, 0.66, 0.54)] if not W.get("brick", false) else [Color(0.58, 0.31, 0.21), Color(0.64, 0.38, 0.27), Color(0.80, 0.70, 0.58), Color(0.54, 0.30, 0.22)]
	for b: Array in W.far:
		var k := Vector2i(floori(b[0] / 1100), floori(b[1] / 1100))
		if not g.has(k): g[k] = []
		g[k].append(b)
	# Keep the original random sequence and draw order independent of scheduling.
	var blocks := g.values()
	_skyline_occluder(blocks)
	var colors := []
	for block: Array in blocks:
		var palette := PackedColorArray()
		palette.resize(block.size())
		for i in block.size(): palette[i] = tints[rng.randi() % 4]
		colors.append(palette)
	var surfaces := []
	surfaces.resize(blocks.size())
	var bake := _bake_block.bind(blocks, colors, surfaces)
	if world and world.hold and OS.get_processor_count() >= 6 and blocks.size() > 1:
		var job := WorkerThreadPool.add_group_task(bake, blocks.size(), 2, false, "Distant buildings")
		WorkerThreadPool.wait_for_group_task_completion(job)
	else:
		for i in blocks.size(): bake.call(i)
	for pair: Array in surfaces:
		for i in 2:
			var n := Build.add(self, null, m if i == 0 else concrete2)
			n.set_meta("arrays", pair[i])
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED

# Only local geometry here. Materials and scene nodes stay on the piece thread.
func _bake_block(index: int, blocks: Array, colors: Array, surfaces: Array) -> void:
	var st := start()
	var rf := start()
	var block: Array = blocks[index]
	var palette: PackedColorArray = colors[index]
	for i in block.size():
		var b: Array = block[i]
		var t := Transform3D(Basis(Vector3.UP, b[2]), v3(b))
		var p := ccw(rect(t, -b[3] / 2, b[3] / 2, -b[4] / 2, b[4] / 2))
		var h: float = b[5] * 3.2
		wall(st, p, h + 0.8, palette[i])
		cap(rf, p, h)
		bx(rf, t, Vector3(b[3] * 0.2, h + 1.3, 0), Vector3(3.6, 2.7, 4.2))
	st.generate_tangents()
	surfaces[index] = [st.commit_to_arrays(), rf.commit_to_arrays()]

func _area(p: Array) -> float:
	var a := 0.0
	for i in p.size(): a += p[i][0] * p[(i + 1) % p.size()][1] - p[(i + 1) % p.size()][0] * p[i][1]
	return absf(a) * 0.5
func _plain(p: Array, h: float, col := Color(0.9, 0.84, 0.74)) -> void:
	_plain_panels(p, h)
	var st := start(); wall(st, p, h, col); done(st, plaster(Vector2(0.6, 0.5))); st = start(); cap(st, p, h - 0.5); done(st, cast, 0, false)
# sign on the long wall that faces the corridor
func _name(s: String, p: Array, y: float, size := 2.6) -> void:
	var c := Vector3.ZERO
	for q: Array in p: c += v3(q) / p.size()
	var near := 1e9; var road := Vector3.ZERO
	for q in rt:
		var d := c.distance_to(Vector3(q.x, 0, q.y))
		if d < near: near = d; road = Vector3(q.x, 0, q.y)
	var best := -1e9; var t := Transform3D()
	for i in p.size():
		var a := v3(p[i]); var b := v3(p[(i + 1) % p.size()]); var e := b - a; var n := Vector3(-e.z, 0, e.x).normalized()
		if (a + b - 2 * c).dot(n) < 0: n = -n
		var sc := e.length() * n.dot((road - c).normalized())
		if sc > best: best = sc; t = Transform3D(Basis(n.cross(Vector3.UP) * -1.0, Vector3.UP, n), (a + b) * 0.5)
	text(s, size, t, Vector3(0, y, 0.75), Color(0.95, 0.95, 0.95), 1200)

# Building with real depth: glass set back behind stone piers and floor bands.
func _shell(p: Array, y0: float, floors: int, fh: float, bay: float, o: Dictionary) -> void:
	p = ccw(p)
	var sm: Material = o.get("stone", stone); var pw: float = o.get("pier", 1.0); var bh: float = o.get("band", 0.9); var dep: float = o.get("depth", 0.55); var open_top: bool = o.get("open", false)
	var top := y0 + floors * fh; var st := start(); var gl := start(); var H := top + (fh if open_top else 0.0)
	for i in p.size():
		var a := v3(p[i]); var b := v3(p[(i + 1) % p.size()]); var l := a.distance_to(b)
		if l < 0.3: continue
		var x := (a - b) / l; var t := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), b)   # x along the wall, z outwards
		Build.quad(gl, t * Vector3(0, y0, -dep), t * Vector3(0, top, -dep), t * Vector3(l, top, -dep), t * Vector3(l, y0, -dep), Vector2(0, 0), Vector2(0, floors * fh), Vector2(l, floors * fh), Vector2(l, 0))
		var n := maxi(1, roundi(l / bay)); var solid_wall: bool = (l < bay * 1.2 and bay < 20) or (o.get("fins", false) and l < 30)
		if solid_wall: bx(st, t, Vector3(l / 2, (y0 + H) / 2 + 0.6, -0.4), Vector3(l + 0.02, H - y0 + 1.2, 0.8)); continue
		for k in n + 1:
			var w := pw if k > 0 and k < n else pw * 1.6
			bx(st, t, Vector3(clampf(k * l / n, w / 2, l - w / 2), (y0 + H) / 2, -dep / 2), Vector3(w, H - y0, dep))
		for f in floors + 1: bx(st, t, Vector3(l / 2, y0 + f * fh + (bh * 0.1 if f < floors else 0.2), -dep / 2 - 0.08), Vector3(l, bh, dep - 0.12))
		bx(st, t, Vector3(l / 2, H + 0.3, -dep / 2), Vector3(l, 0.7, dep + 0.1))
	cap(st, p, top - 0.1); done(st, sm, 0, false); done(gl, o.get("glass", glassy))
func rect(t: Transform3D, x0: float, x1: float, z0: float, z1: float) -> Array:
	var o := []
	for q: Vector3 in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]:
		var g := t * q
		o.append([g.x, g.z])
	return o
func _foot(n: String) -> Dictionary:
	for b: Dictionary in W.buildings:
		if b.name == n: return b
	return {}

# ---------- landmarks, modelled by eye from photos; footprints from the map ----------
func _landmarks() -> void:
	for s: Dictionary in W.stations: _station(s)
	if not first: return
	_galleria(); _crowne(); _authority(); _mobil()   # Mall of Arabia, Arkan and Hyper One: visual/district.gd
	for f: Array in [[1590.0, -30.0, 46.0], [5400.0, -27.0, 62.0]]: _footbridge(f[0], f[1], f[2])

func _galleria() -> void:
	var t := face(3327, 146)   # origin on the front line; the plot runs back from it (z < 0)
	var clad := Build.shader("res://shaders/panels.gdshader", {"a": Color(0.80, 0.74, 0.64), "b": Color(0.74, 0.67, 0.56), "tile": Vector2(1.5, 0.95), "share": 0.3, "noise": noise})
	var blue := Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.7, 1.35), "body": Color(0.16, 0.24, 0.30), "blinds": 0.05})
	for w: Array in [[-36.0, -10.0, -58.0, 0.0], [10.0, 36.0, -58.0, 0.0], [-36.0, 36.0, -88.0, -66.0]]:
		var g := rect(t, w[0], w[1], w[2], w[3]); var out := rect(t, w[0] - 1.1, w[1] + 1.1, w[2] - 1.1, w[3] + 1.1)
		_shell(g, 0, 1, 4.6, 6.5, {"stone": dark, "pier": 0.5, "band": 0.5})
		for y: float in [4.8, 12.6]:   # stone floors with groups of tall narrow windows
			var st := start(); var gl := start(); var p := ccw(g)
			wall(st, p, y + 3.7, Color.WHITE, y); done(st, clad)
			for i in 4:
				var a := v3(p[i]); var b := v3(p[(i + 1) % 4]); var l := a.distance_to(b); var x := (a - b) / l; var f := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), b); var u := 1.6; var k := 0
				while u < l - 1.6:
					if k % 6 != 5: bx(gl, f, Vector3(u, y + 1.85, 0.02), Vector3(0.62, 2.7, 0.10))
					u += 1.02 + (0.7 if k % 6 == 4 else 0.0); k += 1
			done(gl, Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(9, 1.6), "blinds": 0.1}))
		_shell(out, 8.5, 1, 4.1, 60.0, {"stone": white, "pier": 0.2, "band": 0.35, "glass": blue, "depth": 0.3})
		_shell(g, 16.3, 1, 3.0, 60.0, {"stone": white, "pier": 0.2, "band": 0.35, "glass": blue, "depth": 1.5})
		var rf := start(); cap(rf, ccw(g), 8.5); bx(rf, t, Vector3((w[0] + w[1]) / 2, 20.4, (w[2] + w[3]) / 2), Vector3(12, 2.4, 9)); done(rf, cast, 0, false)
	# the green sign wall on the frontage road
	var s := face(3327, 124)
	var pw := Build.shader("res://shaders/panels.gdshader", {"a": Color(0.86, 0.85, 0.82), "b": Color(0.42, 0.41, 0.39), "tile": Vector2(1.5, 1.35), "share": 0.38, "noise": noise})
	solid(s, Vector3(0, 2.7, 0), Vector3(27, 5.4, 0.8), pw); text("GALLERIA⁴⁰", 1.9, s, Vector3(5, 4.1, 0.46), Color(0.10, 0.22, 0.29), 700)
	var ivy := Build.tree(90, 0.02, Vector3(1.6, 1.0, 0.5), 9, 2600, 0.13); var iv: Array[Transform3D] = []
	for i in 13: iv.append(s * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3(-12 + i * 2.0, rng.randf_range(-0.5, 1.3) if i < 6 else -0.6, 0.55)))
	Build.many(self, ivy[1], Build.shader("res://shaders/leaf.gdshader", {"young": Color(0.05, 0.11, 0.015), "tip": Color(0.14, 0.24, 0.03)}), iv, 400)

func _crowne() -> void:
	# the slab stands along the Zayed entrance road, so it faces east along the corridor
	var b := _foot("Crown Plaza Hotel - West Cairo"); var c := Vector3.ZERO
	for q: Array in b.p: c += v3(q) / b.p.size()
	var t := face(3934, 0, 0, PI / 2); t.origin = c
	var g := Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(1.55, 3.7), "blinds": 0.7, "body": Color(0.14, 0.17, 0.20)})
	_shell(rect(t, -40, 40, -10, 10), 8.6, 8, 3.75, 4.7, {"pier": 0.95, "band": 1.35, "depth": 0.7, "glass": g})
	_shell(rect(t, -41, 41, -11, 11), 0, 2, 4.2, 5.2, {"pier": 1.1, "band": 0.8, "depth": 0.6})
	solid(t, Vector3(-38, 20.5, 0), Vector3(5, 43, 21.6), stone)
	# dark frame with the hotel name
	for x in [17.0, 33.0]: solid(t, Vector3(x, 26, 10.4), Vector3(2.6, 27.5, 1.4), dark)
	for y in [13.4, 38.4]: solid(t, Vector3(25, y, 10.4), Vector3(18.6, 3.4, 1.4), dark)
	var gold := Build.flat(Color(0.33, 0.20, 0.08), 0.35, 0.8)
	for i in 11: solid(t, Vector3(-32 + i * 4.7, 10.2, 10.9), Vector3(3.5, 2.6, 0.25), gold)
	text("CROWNE PLAZA", 1.9, t, Vector3(26, 38.4, 11.15), Color.WHITE, 1500, 1.0)
	for x in [-1.0, 1.0]: text("CROWNE\nPLAZA", 2.6, t * Transform3D(Basis(Vector3.UP, x * PI / 2), Vector3(x * 40.6, 34, 0)), Vector3(0, 0, 0.3), Color.WHITE, 1500, 1.0)

func _authority() -> void:
	var p: Array = _foot("هيئة المجتمعات العمرانية الجديدة").p; var tan_ := Build.pbr("concrete_wall_009", 2.6, Color(1.0, 0.80, 0.56))
	_shell(p, 0, 5, 3.8, 4.4, {"stone": tan_, "pier": 2.0, "band": 1.9, "depth": 0.45})
	var t := face(4132, 131); var st := start()   # tall colonnade towards the road
	for i in 7: bx(st, t, Vector3(-15 + i * 5.0, 8.2, 1.5), Vector3(1.5, 16.4, 1.5))
	bx(st, t, Vector3(0, 18, 0.6), Vector3(34, 3.4, 4.4)); done(st, tan_, 0, false)
	text("هيئة المجتمعات العمرانية الجديدة", 1.5, t, Vector3(0, 18, 2.9), Color(0.16, 0.12, 0.08), 900)

func _mobil() -> void:
	var t := face(866, -44, 0, PI); var red := Build.flat(Color(0.55, 0.015, 0.02), 0.35)
	solid(t, Vector3(0, 0.05, 0), Vector3(58, 0.12, 40), Build.pbr("concrete_pavement", 2.2, Color(0.9, 0.86, 0.8)))
	solid(t, Vector3(0, 5.7, 4), Vector3(34, 0.9, 15), white); solid(t, Vector3(0, 5.7, 11.56), Vector3(34, 0.25, 0.1), red)
	for x in [-12.0, 0.0, 12.0]:
		solid(t, Vector3(x, 2.7, 4), Vector3(0.6, 5.2, 0.6), white)
		for z in [1.0, 7.0]: solid(t, Vector3(x, 1.0, z), Vector3(1.1, 1.9, 0.7), red)
	_shell(rect(t, -14, 14, -18, -9), 0, 1, 4.4, 4.6, {"stone": white, "pier": 0.3, "band": 0.7}); text("Mobil", 1.1, t, Vector3(-11, 5.75, 11.7), Color(0.03, 0.09, 0.42), 700)
	solid(t, Vector3(24, 4.5, 6), Vector3(2.6, 9, 0.5), white); text("Mobil", 1.0, t, Vector3(24, 7.6, 6.3), Color(0.03, 0.09, 0.42), 700)

func _station(s: Dictionary) -> void:
	# long white vaulted shell over the median with two raised roof caps and a dark glass arc in the side
	var c := Vector3.ZERO; var n: int = s.p.size() - 1; var ax := Vector3.ZERO
	for i in n:
		c += v3(s.p[i]) / n; var e := v3(s.p[i + 1]) - v3(s.p[i])
		if e.length() > ax.length(): ax = e
	if ax.x < 0: ax = -ax
	var hi: float = s.get("h", 0.0); var t := Transform3D(Basis(Vector3.UP, atan2(-ax.z, ax.x)), c + Vector3.UP * hi); var L := 52.0; var w := 11.0; var y0 := 7.6
	var panel := Build.shader("res://shaders/panels.gdshader", {"a": Color(0.40, 0.43, 0.49), "b": Color(0.36, 0.39, 0.45), "tile": Vector2(1.2, 0.6), "share": 0.5, "metal": 0.55, "rough": 0.38, "vary": 0.04, "noise": noise})
	var vault := func(st: SurfaceTool, x0: float, x1: float, prof: PackedVector2Array) -> void:
		for i in prof.size() - 1:
			var a := prof[i]; var b := prof[i + 1]
			Build.quad(st, t * Vector3(x0, a.y, a.x), t * Vector3(x0, b.y, b.x), t * Vector3(x1, b.y, b.x), t * Vector3(x1, a.y, a.x), Vector2(x0, a.y), Vector2(x0, b.y), Vector2(x1, b.y), Vector2(x1, a.y))
	for z in [1.0, -1.0]:
		var st := start(); var gl := start(); var K := 52
		for k in K:   # the wall leans in slightly; below the arc line it is glass
			var x0 := -L + 2 * L * k / K; var x1 := x0 + 2 * L / K; var h := y0 + 1.0; var top := y0 + 8.2
			var arc := func(x: float) -> float: return maxf(h, h + 6.2 * (1.0 - pow(x / 19.0, 2))) if absf(x) < 19 else maxf(h, h + 5.4 * (1.0 - pow((x - L) / 13.0, 2))) if x > L - 13 else h
			var g0: float = arc.call(x0); var g1: float = arc.call(x1); var zz := func(y: float) -> float: return z * (w - 0.10 * (y - y0))
			var q := [Vector3(x0, g0, zz.call(g0)), Vector3(x0, top, zz.call(top)), Vector3(x1, top, zz.call(top)), Vector3(x1, g1, zz.call(g1))]; var r := [Vector3(x0, h, zz.call(h) - z * 0.05), Vector3(x0, g0, zz.call(g0) - z * 0.05), Vector3(x1, g1, zz.call(g1) - z * 0.05), Vector3(x1, h, zz.call(h) - z * 0.05)]
			for d: Array in [[st, q], [gl, r]]:
				var v: Array = d[1]
				if z < 0: v.reverse()
				Build.quad(d[0], t * v[0], t * v[1], t * v[2], t * v[3], Vector2(v[0].x, v[0].y), Vector2(v[1].x, v[1].y), Vector2(v[2].x, v[2].y), Vector2(v[3].x, v[3].y))
		done(st, panel); done(gl, Build.shader("res://shaders/glass.gdshader", {"pane": Vector2(2.0, 1.55), "body": Color(0.05, 0.09, 0.14), "blinds": 0.0}))
	var roof := start(); var pr := PackedVector2Array(); var cp := PackedVector2Array()
	for i in 25:
		var a := PI * i / 24.0; pr.append(Vector2(cos(a) * (w + 0.5), y0 + 7.4 + pow(sin(a), 0.72) * 5.0)); cp.append(Vector2(cos(a) * 7.6, y0 + 11.6 + pow(sin(a), 0.7) * 2.5))
	vault.call(roof, -L - 1.5, L + 1.5, pr); vault.call(roof, -L + 1, -7.0, cp); vault.call(roof, 7.0, L - 1, cp)
	var rm: StandardMaterial3D = white.duplicate(); rm.cull_mode = BaseMaterial3D.CULL_DISABLED; done(roof, rm, 0, false)
	var sky := start()
	for x in range(-44, 46, 5):
		for z in [-1.0, 1.0]:
			if absi(x) > 9: bx(sky, t * Transform3D(Basis(Vector3.RIGHT, z * 0.30), Vector3(x, y0 + 13.88, z * 3.4)), Vector3.ZERO, Vector3(2.6, 0.12, 0.9))
	done(sky, dark, 0, false)
	var base := start(); bx(base, t, Vector3(0, y0 + 0.45, 0), Vector3(2 * L + 2, 1.1, 2 * w + 0.8)); done(base, white, 0, false)
	base = start(); bx(base, t, Vector3(0, y0 - 0.7, 0), Vector3(2 * L, 1.3, 2 * w - 1))
	for k in 4:
		var x: float = [-42.0, -14.0, 14.0, 42.0][k]; var legs: Array = s.get("legs", [0, 0, 0, 0])
		if legs[k] == null: continue
		var z: float = legs[k]; var z0 := minf(-8.5, z - 2.75); var z1 := maxf(8.5, z + 2.75)
		bx(base, t, Vector3(x, (y0 - 1.3 - hi) / 2, z), Vector3(2.4, y0 - 1.3 + hi, 5.5)); bx(base, t, Vector3(x, y0 - 1.9, (z0 + z1) / 2), Vector3(2.6, 1.2, z1 - z0))
	done(base, cast, 0, false)
	for x in [-1.0, 1.0]: # louvred gables, open where the trains pass
		var g := start()
		for z in [-9.3, 0.0, 9.3]: bx(g, t, Vector3(x * L, y0 + 4.5, z), Vector3(0.5, 8.4, 0.9 if z == 0.0 else 2.6))   # room for the trains
		bx(g, t, Vector3(x * L, y0 + 9.7, 0), Vector3(0.5, 2.0, 21)); done(g, dark, 0, false)
	var names: Array = {"Nile University": ["جامعة النيل", "Nile University"], "Sheikh Zayed": ["الشيخ زايد", "Sheikh Zayed"], "Alexandria Desert Road": ["طريق إسكندرية الصحراوي", "Alexandria Desert Road"], "Mansouriya": ["المنصورية", "Mansouriya"], "Mariouteya": ["المريوطية", "Mariouteya"], "Bashteel": ["بشتيل", "Bashteel"], "بشتيل": ["بشتيل", "Bashteel"], "MISR University of Science and Technology": ["جامعة مصر", "MUST University"]}.get(s.name, ["محطة الدائري", "Ring Road"]); var ar: String = names[0]; var en: String = names[1]
	for z in [0.0, PI]: text(ar + "   " + en, 1.5, t * Transform3D(Basis(Vector3.UP, z), Vector3.ZERO), Vector3(-30, y0 + 6.6, w + 0.1), Color(0.05, 0.08, 0.16), 700)

func _footbridge(s: float, right: float, left_: float) -> void:
	# white steel truss across both carriageways with stairs along the road at each end
	var t := face(s, 0); var st := start(); var y := 5.9; var span := left_ - right
	var bar := func(a: Vector3, b: Vector3, r: float) -> void:
		var d := (b - a).normalized(); bx(st, t * Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT), (a + b) * 0.5), Vector3.ZERO, Vector3(r, r, a.distance_to(b)))
	bx(st, t, Vector3(0, y, -(left_ + right) / 2), Vector3(3.2, 0.35, span))
	var n := int(span / 2.6)
	for x in [-1.6, 1.6]:
		for h in [1.2, 2.9]: bar.call(Vector3(x, y + h, -right), Vector3(x, y + h, -left_), 0.14)
		for i in n:
			var a := -right - span * i / n; var b := -right - span * (i + 1) / n
			bar.call(Vector3(x, y, a), Vector3(x, y + 2.9, a), 0.10); bar.call(Vector3(x, y, a) if i % 2 else Vector3(x, y + 2.9, a), Vector3(x, y + 2.9, b) if i % 2 else Vector3(x, y, b), 0.08)
	for i in n: bar.call(Vector3(-1.6, y + 2.9, -right - span * i / n), Vector3(1.6, y + 2.9, -right - span * i / n), 0.08)
	for z in [-right, -left_]:
		bx(st, t, Vector3(0, y / 2, z), Vector3(1.0, y, 1.0))
		for k in 30: bx(st, t, Vector3(1.6 + k * 0.42, y - 0.1 - k * 0.196, z), Vector3(0.5, 0.2, 2.6))
		for q in [-1.3, 1.3]: bar.call(Vector3(1.6, y + 1.0, z + q), Vector3(14.0, 1.1, z + q), 0.08); bar.call(Vector3(1.6, y - 0.2, z + q), Vector3(14.0, 0.0, z + q), 0.22)
	done(st, Build.flat(Color(0.58, 0.60, 0.62), 0.45, 0.3), 0, false)

func _places() -> void: Places.build(self)

# ---------- billboards: real things, new ones every race (world/ads.gd) ----------
func _faces(s: Vector2, z: float) -> ArrayMesh:   # the same picture on both sides, readable from both
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [1.0, -1.0]:
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: t.set_normal(Vector3(0, 0, d)); t.set_uv(q); t.add_vertex(Vector3((q.x - 0.5) * s.x * d, (0.5 - q.y) * s.y, z * d))
	return t.commit()
func _boards() -> void:
	var big := _faces(Vector2(14.6, 6.8), 0.40); var n := number * 5
	for b: Array in W.boards:
		var o := v3(b); n += 1
		# turned a little towards oncoming traffic: left side faces the other carriageway, right side faces us
		var d := Vector3(cos(b[2]), 0, -sin(b[2])); var yaw := atan2(d.x, d.z) + (0.0 if b[4] > 0 else PI)
		var pic := preload("res://visual/board.gd").new(); pic.mesh = big; pic.index = n % Ads.WIDE; pic.timer = 5.0 + n % 7; pic.material_override = Ads.wide[pic.index]; pic.transform = Transform3D(Basis(Vector3.UP, yaw), o + Vector3.UP * 13.2); pic.visibility_range_end = 1300.0; pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(pic)
		var t := Transform3D(Basis(Vector3.UP, yaw), o)
		solid(t, Vector3(0, 13.2, 0), Vector3(15, 7.2, 0.7), dark); solid(t, Vector3(0, 9.5, 0), Vector3(12, 0.5, 1.8), dark)
		var leg := MeshInstance3D.new(); leg.mesh = cyl(0.62, 0.55, 9.8, 24); leg.material_override = dark; leg.position = o + Vector3.UP * 4.9; add_child(leg)
