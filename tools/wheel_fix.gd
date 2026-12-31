extends Node
# Makes the wheels of the finished cars again, nothing else in the file is touched: the rim of the model stays, everything outside its edge goes (old tyre, bits of the arch that
# turned with it), a round tyre of ours comes round it, and calipers, springs and arms move into "Carrier", which does not turn (vehicles/car.gd). Also the light wheels of the lowest level.
# headless: SRC=<folder with the cars as they were> dev/gd.sh 300 LOG --headless res://tools/wheel_fix.tscn -- ids…
# id: [edge of the rim as a share of the tyre, {}]; "teeth": torn edges of the inner wing behind are cut off too; "plate": the flat sheet behind the spokes stays; "keep": nothing is taken for standing still; "twin": the right rear rim is broken in the model, the left one goes there too; "tub": the wheel tub in the colour of the car goes, a circle [higher than the axle, radius] in wheels; "silver": the rim is black in the model and silver in life
const CARS := {
	"evo9": [0.735, {"silver": 0.45, "teeth": 1}], "lancermid": [0.80], "e36": [0.79], "w124": [0.72], "x5m": [0.79], "gclass": [0.74, {"silver": 0.6}], "corolla22": [0.765], "carens": [0.715], "cerato": [0.70], "mazda3": [0.80], "p3008": [0.765],
	"sentra": [0.725], "tucson": [0.76], "sportage": [0.728], "fortuner": [0.738], "duster": [0.70], "swift": [0.73], "aveo": [0.80, {"teeth": 1}], "logan": [0.695], "corolla80": [0.72, {"silver": 0.7}], "lada2107b": [0.66], "vaz2104": [0.684],
	"punto": [0.745], "golf4": [0.80], "astra": [0.79, {"twin": 1}], "p930": [0.72], "w212": [0.79], "lc200": [0.732], "trackhawk": [0.76], "amggt": [0.80], "sunny16": [0.71], "sunny13": [0.69, {"silver": 1.0}], "elantra10": [0.725, {"silver": 1.0}], "fiesta": [0.74, {"silver": 1.0}],
	"corolla20": [0.72], "sunny17": [0.722], "lanosh": [0.70], "lacetti": [0.738], "accent": [0.676], "k4": [0.767, {"silver": 0.45}], "tiggo8": [0.695], "id6": [0.80], "p508gt": [0.78], "p508": [0.80], "octrs": [0.79], "octpro": [0.71],
	"oct24": [0.79], "formentor": [0.765], "leon": [0.79], "w204": [0.755], "f30": [0.782], "f80": [0.785], "elantra": [0.83], "jact5": [0.703], "jacs3": [0.72, {"silver": 0.8}], "xlv": [0.79], "hiace": [0.66, {"tub": [0.29, 1.235]}]}
const C := preload("res://dev/wheel_check.gd")
const T := preload("res://visual/tyres.gd")
const Rims := preload("res://visual/rims.gd")
const RIM := preload("res://shaders/car_rim.gdshader")
const KEYS := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]
var rubber: ShaderMaterial
func _ready() -> void:
	var src := OS.get_environment("SRC"); var ids := Array(OS.get_cmdline_user_args())
	if ids.is_empty(): ids = CARS.keys()
	rubber = T.rubber()
	for id: String in ids:
		var n: Node3D = (ResourceLoader.load("%s/%s.scn" % [src, id], "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate(); var W: Array = n.get_meta("wheels"); var made := {}
		if CARS[id].size() > 1 and CARS[id][1].has("twin"): (n.get_node("RR") as MeshInstance3D).mesh = turned((n.get_node("RL") as MeshInstance3D).mesh, absf(W[2][0].x) - absf(W[3][0].x))
		for i in 4:
			var k: String = ["FL", "FR", "RL", "RR"][i]; var m := n.get_node_or_null(k) as MeshInstance3D
			if not m: continue
			silver = float(CARS[id][1].get("silver", 0.0)) if CARS[id].size() > 1 else 0.0; wheel(id, n, m, W[i][1], signf(W[i][0].x), float(CARS[id][0]), CARS[id][1] if CARS[id].size() > 1 else {}, made)
		var body := n.get_node("Body") as MeshInstance3D; body.mesh = clean(id, body.mesh, W, n); var lb := src + "/../light/%s_body.res" % id
		if FileAccess.file_exists(lb): ResourceSaver.save(clean(id, ResourceLoader.load(lb, "", ResourceLoader.CACHE_MODE_IGNORE), W, n), "res://assets/light/%s_body.res" % id, ResourceSaver.FLAG_COMPRESS)
		var ps := PackedScene.new(); ps.pack(n); print("SAVED ", id, " ", ResourceSaver.save(ps, "res://assets/cars/%s.scn" % id, ResourceSaver.FLAG_COMPRESS)); n.free()
	get_tree().quit()
func turned(m: Mesh, out: float) -> ArrayMesh:   # half a turn round the upright, `out` further out
	var o := ArrayMesh.new(); var k := Vector3(-1, 1, -1)
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]
		for i in v.size(): v[i] = v[i] * k + Vector3(out, 0, 0); n[i] *= k
		a[0] = v; a[1] = n
		if a[Mesh.ARRAY_TANGENT]:
			var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			for i in range(0, t.size(), 4): t[i] = -t[i]; t[i + 2] = -t[i + 2]
			a[Mesh.ARRAY_TANGENT] = t
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); o.surface_set_material(s, m.surface_get_material(s))
	return o
var silver := 0.0
func metal(m: Material, made: Dictionary) -> Material:
	if not m is ShaderMaterial or not (m as ShaderMaterial).shader.resource_path.ends_with("car_wheel.gdshader"): return m
	if not made.has(m):
		var s := ShaderMaterial.new(); s.shader = RIM; s.resource_name = m.resource_name; made[m] = s
		for p in RIM.get_shader_uniform_list(): var v: Variant = m.get_shader_parameter(p.name); if v != null: s.set_shader_parameter(p.name, v)
		for q in m.get_meta_list(): s.set_meta(q, m.get_meta(q))
		s.set_shader_parameter("silver", silver)
	return made[m]
# what is left of the old tyres in the body, inside the place where the wheel turns. The triangles stay in the list, folded to nothing: other files count them (visual/kia.gd)
func clean(id: String, mesh: ArrayMesh, W: Array, n: Node3D) -> ArrayMesh:
	var all: Array = mesh.get("_surfaces"); var gone := 0; var box := []
	for i in 4: var q: Vector4 = n.get_node(["FL", "FR", "RL", "RR"][i]).get_meta("rim") if n.has_node(["FL", "FR", "RL", "RR"][i]) else Vector4(0.72, 0.1, -0.1, 0.1); box.append([W[i][0], W[i][1], signf(W[i][0].x), q.z - 0.05, q.w + (0.09 if i == 3 and CARS[id].size() > 1 and CARS[id][1].has("twin") else 0.03)])
	for s in all.size():
		var v: PackedVector3Array = mesh.surface_get_arrays(s)[0]; var inside := PackedByteArray(); inside.resize(v.size()); torn = CARS[id].size() > 1 and CARS[id][1].has("teeth"); var tub: Array = CARS[id][1].get("tub", []) if CARS[id].size() > 1 else []
		for k in v.size():
			for b in box:
				var x: float = (v[k].x - b[0].x) * b[2]; var y: float = v[k].y - b[0].y; var rho: float = Vector2(y, v[k].z - b[0].z).length() / b[1]
				if x > b[3] and x < b[4] and (rho < (1.09 if b[4] - b[3] > 0.38 else 1.035) or (rho < 1.13 and y < -0.30 * b[1])): inside[k] = 1; break
				if tub.size() and x > b[3] and x < b[4] + 0.06 and Vector2(y - tub[0] * b[1], v[k].z - b[0].z).length() < tub[1] * b[1]: inside[k] = 1; break
				if torn and b[0].z > 0.0 and y > -0.2 * b[1] and rho < 1.40 and x > b[3] - 0.1 and x < b[4] - 0.03: inside[k] = 2 if x < b[4] - 0.06 else 3; break
		var sets := [all[s]] if all[s].has("index_data") else []
		for z in sets: z.index_data = fold(z.index_data, inside, v.size()); gone += folded
		if all[s].has("lods"):
			var l: Array = all[s].lods
			for h in l.size():
				if l[h] is PackedByteArray: l[h] = fold(l[h], inside, v.size())
				elif l[h] is Dictionary: l[h].index_data = fold(l[h].index_data, inside, v.size())
	print("  %s body: %d old bits" % [id, gone]); var o := ArrayMesh.new(); o.set("_surfaces", all); for q in mesh.get_meta_list(): o.set_meta(q, mesh.get_meta(q))
	return o
var folded := 0; var torn := false
func fold(d: PackedByteArray, inside: PackedByteArray, count: int) -> PackedByteArray:
	var w := 2 if count <= 65536 else 4; folded = 0
	for t in range(0, d.size() - w * 3 + 1, w * 3):
		var i := []; for h in 3: i.append(d.decode_u16(t + h * w) if w == 2 else d.decode_u32(t + h * w))
		if i[0] == i[1] or not (inside[i[0]] and inside[i[1]] and inside[i[2]]) or inside[i[0]] == 3 and inside[i[1]] == 3 and inside[i[2]] == 3: continue
		folded += 1
		for h in [1, 2]:
			if w == 2: d.encode_u16(t + h * w, i[0])
			else: d.encode_u32(t + h * w, i[0])
	return d
func wheel(id: String, n: Node3D, m: MeshInstance3D, R: float, side: float, edge: float, o: Dictionary, made: Dictionary) -> void:
	var mesh: Mesh = m.mesh; var ps: Array = C.pieces(mesh); var arr := []; for s in mesh.get_surface_count(): arr.append(mesh.surface_get_arrays(s))
	for p in ps: C.measure(p)
	# the middle of the rim: its own round pieces know better than the tyre, which may be flat below
	var mid := Vector2.ZERO; var best := 0.0
	for p in ps:
		if p.arc > 350.0 and p.hi < R * 0.90 and p.hi > R * 0.60 and p.tri.size() > best:
			var c: Vector3 = p.box.get_center(); var z: Vector3 = p.box.size
			if absf(z.y - z.z) < 0.004: best = p.tri.size(); mid = Vector2(c.y, c.z)
	if mid.length() > 0.016 or mid.length() < 0.0008: mid = Vector2.ZERO
	var xs := PackedFloat32Array(); var turn := {}; var stay := {}; var ns := 0; var nd := 0
	for i in ps.size():
		var p: Dictionary = ps[i]
		if Rims.STOCK.has(id): o = {"new": Rims.STOCK[id]}
		for q: Vector3 in p.v: var l := Vector2(q.y, q.z).length(); if l > R * 0.80 and l < R * 1.02 and p.arc > 200.0: xs.append(q.x * side)
		var to := turn
		if o.has("new"): nd += 1; continue
		if not o.has("keep") and C.stands(ps, i, R): to = stay; ns += 1
		if to == stay and (p.lo > R * edge * 0.93): nd += 1; continue     # a scrap of the arch
		if not o.has("plate") and p.arc > 340.0 and p.box.size.x < 0.010 and p.lo < R * 0.10 and p.hi > R * 0.62 and p.box.get_center().x * side < 0.02: nd += 1; continue
		if to == turn and p.arc < 170.0 and p.lo > R * edge * 0.90 and p.hi < R * 0.90 and p.box.get_center().x * side < 0.0: nd += 1; continue
		if to == turn and p.arc < 340.0 and p.box.size.x < 0.012 and p.box.get_center().x * side < 0.0 and p.hi > R * 0.45 and maxf(p.box.size.y, p.box.size.z) > R * 0.55 and p.box.size.x < 0.006: nd += 1; continue     # half a sheet, or a fan of them, behind the wheel     # a sheet that closes the wheel from behind
		for t in p.tri: to.get_or_add(t[0], []).append(t[1])
	xs.sort(); var x0 := xs[int(xs.size() * 0.03)] if xs.size() else -0.10; var x1 := xs[int(xs.size() * 0.97)] if xs.size() else 0.10
	var im := ImporterMesh.new(); var cut := R * edge; var lip := -1.0; var tris := 0
	for s in mesh.get_surface_count():
		if not turn.has(s): continue
		var a := clip(arr[s], turn[s], cut, mid)
		if a.is_empty(): continue
		for q: Vector3 in a[0]: if Vector2(q.y, q.z).length() > cut * 0.93: lip = maxf(lip, q.x * side)
		tris += a[Mesh.ARRAY_INDEX].size() / 3; im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, metal(mesh.surface_get_material(s), made), "rim%d" % s)
	if o.has("new"):
		lip = x1 - 0.006; var nm := Rims.make(o.new, true)
		for s in nm.get_surface_count():
			var k := nm.surface_get_name(s)
			if not made.has(k): var q := ShaderMaterial.new(); q.shader = RIM; q.set_shader_parameter("col", {"dark": Color(0.018, 0.018, 0.02), "polish": Color(0.62, 0.63, 0.65)}.get(k, Color(0.66, 0.67, 0.69))); q.set_shader_parameter("satin", 0.0 if k == "polish" else 0.6); q.set_shader_parameter("radius", R); made[k] = q
			var a := place(nm.surface_get_arrays(s), cut, lip, side); tris += a[Mesh.ARRAY_INDEX].size() / 3; im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, made[k], "rim%d" % s)
	if lip < 0.0: lip = x1 - 0.01
	x1 = maxf(x1, lip + 0.004); var ty := T.tyre(R, cut, x0, x1, lip, side, 64); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, ty, [], {}, rubber, "tyre")
	im.generate_lods(60, 25, []); m.mesh = im.get_mesh()
	if stay.size():
		var c := Node3D.new(); c.name = "Carrier"; m.add_child(c); c.owner = n; var b := MeshInstance3D.new(); b.name = "Stock"; c.add_child(b); b.owner = n; var am := ArrayMesh.new()
		for s in stay:
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, clip(arr[s], stay[s], 9.0, mid)); am.surface_set_material(am.get_surface_count() - 1, metal(mesh.surface_get_material(s), made))
		b.mesh = am; b.visibility_range_end = 25.0; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("rim", Vector4(edge, lip, x0, x1))   # what new rims, brakes and tyres are fitted by
	light(id, String(m.name), im, o.get("new", 0), R, cut, x0, x1, lip, side)
	print("  %s %s R %.3f mid %.1f %.1f x %.3f..%.3f lip %.3f rim %d + tyre %d, still %d, dropped %d" % [id, m.name, R, mid.x * 1000, mid.y * 1000, x0, x1, lip, tris, ty[Mesh.ARRAY_INDEX].size() / 3, ns, nd])
# fewer triangles where the pieces are too many for the engine's own steps: points in one small cell become one
static func join(a: Array, ix: PackedInt32Array, want: float) -> PackedInt32Array:
	var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]; var cell := 0.004; var best := ix
	while best.size() / 3.0 > want * 1.25 and cell < 0.034:
		var to := {}; var o := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var q := []
			for h in 3: var i := ix[t + h]; var k := [Vector3i((v[i] / cell).round()), Vector3i((n[i] * 0.9).round())]; q.append(to.get_or_add(k, i))
			if q[0] != q[1] and q[1] != q[2] and q[0] != q[2]: o.append_array(q)
		best = o; cell *= 1.25
	return best
static func place(a: Array, size: float, lip: float, side: float) -> Array:   # one of our rims at its size on the left or the right
	var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var k := Vector3(side, 1, side)   # turned round, not mirrored: the writing stays readable
	for i in v.size(): v[i] = Vector3((v[i].x * size + lip) * side, v[i].y * size, v[i].z * size * side); n[i] *= k
	a[0] = v; a[1] = n; a[Mesh.ARRAY_INDEX] = ix; return a
# the triangles from `list` inside the cylinder, those across it cut; moved so that `mid` is the axle
func clip(a: Array, list: Array, cut: float, mid: Vector2) -> Array:
	var out := []; out.resize(Mesh.ARRAY_MAX); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var to := {}; var I := PackedInt32Array(); var V := []; var src := []   # src: [i, j, t]
	var v: PackedVector3Array = a[0]; var far := func(i: int) -> float: return Vector2(v[i].y - mid.x, v[i].z - mid.y).length()
	var put := func(i: int, j: int, t: float) -> int:
		var k := Vector3i(i, j, 0) if t > 0.0 else Vector3i(i, i, 0)
		if not to.has(k): to[k] = src.size(); src.append([i, j, t])
		return to[k]
	for t: int in list:
		var q := [ix[t], ix[t + 1], ix[t + 2]]; var poly := PackedInt32Array()
		for h in 3:
			var i: int = q[h]; var j: int = q[(h + 1) % 3]; var fi: float = far.call(i); var fj: float = far.call(j)
			if fi <= cut: poly.append(put.call(i, i, 0.0))
			if (fi <= cut) != (fj <= cut):
				var lo := 0.0; var hi := 1.0
				for z in 12:
					var c := (lo + hi) * 0.5; var w := v[i].lerp(v[j], c); if (Vector2(w.y - mid.x, w.z - mid.y).length() <= cut) == (fi <= cut): lo = c
					else: hi = c
				poly.append(put.call(i, j, clampf(lo, 0.0001, 0.9999)))
		for h in range(1, poly.size() - 1): I.append_array([poly[0], poly[h], poly[h + 1]])
	if I.is_empty(): return []
	for key in KEYS:
		if a[key] == null: continue
		var f: Variant = a[key]; var g: Variant = f.duplicate(); var w := 4 if key == Mesh.ARRAY_TANGENT else 1; g.resize(src.size() * w)
		for k in src.size():
			var s: Array = src[k]
			for h in w: g[k * w + h] = f[s[0] * w + h] if s[2] <= 0.0 else lerp(f[s[0] * w + h], f[s[1] * w + h], s[2])
			if key == 0: g[k] -= Vector3(0, mid.x, mid.y)
			if key == 1: g[k] = g[k].normalized()
		out[key] = g
	out[Mesh.ARRAY_INDEX] = I; return out
# lowest level: the same surfaces in the same order with few triangles
func light(id: String, part: String, im: ImporterMesh, own: int, R: float, cut: float, x0: float, x1: float, lip: float, side: float) -> void:
	var all := 0; for s in im.get_surface_count() - 1: all += im.get_surface_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	var o := ArrayMesh.new(); var now := 0
	for s in im.get_surface_count():
		var a := im.get_surface_arrays(s)
		if s == im.get_surface_count() - 1: a = T.tyre(R, cut, x0, x1, lip, side, 22)
		elif own: a = place(Rims.make(own, false).surface_get_arrays(s), cut, lip, side)
		else:
			var want := maxf(a[Mesh.ARRAY_INDEX].size() / 3.0 * minf(1.0, 1250.0 / all), 60.0); var pick: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for l in im.get_surface_lod_count(s): var q := im.get_surface_lod_indices(s, l); if absf(log(q.size() / 3.0 / want)) < absf(log(pick.size() / 3.0 / want)): pick = q
			if pick.size() / 3.0 > want * 1.5: pick = join(a, pick, want)
			var to := {}; var used := PackedInt32Array(); var I := PackedInt32Array()
			for j in pick:
				if not to.has(j): to[j] = used.size(); used.append(j)
				I.append(to[j])
			for key in KEYS:
				if a[key] == null: continue
				var w := 4 if key == Mesh.ARRAY_TANGENT else 1; var g: Variant = a[key].duplicate(); g.resize(used.size() * w)
				for k in used.size(): for h in w: g[k * w + h] = a[key][used[k] * w + h]
				a[key] = g
			a[Mesh.ARRAY_INDEX] = I
		now += a[Mesh.ARRAY_INDEX].size() / 3; o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	ResourceSaver.save(o, "res://assets/light/%s_%s.res" % [id, part.to_lower()], ResourceSaver.FLAG_COMPRESS); print("    light ", now)
