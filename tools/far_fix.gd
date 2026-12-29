extends SceneTree
# Makes the distant piece (Far) and the shadow piece (Shade) of a car light again. The car's own file is not touched: the light pieces are kept in assets/light and put in when the car is loaded, so an update stays small.
# Args after --: names of cars. Points closer than a few centimetres are joined, the skin is thinned evenly, and every new triangle takes the colour of the old one nearest to it.
const WHOLE := ["x5m", "sunny16", "jact5"]
func _hold(a: Array, mt: Material) -> ArrayMesh:
	var h := ArrayMesh.new(); h.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); h.surface_set_material(0, mt); return h
func gather(n: Node, shade: bool) -> Array:   # the car as seen from near, in one piece with its colours in the points
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array()
	for m: MeshInstance3D in n.get_children():
		if not m.name in [&"Body", &"FL", &"FR", &"RL", &"RR"]: continue
		for k in m.mesh.get_surface_count():
			var a: ShaderMaterial = m.mesh.surface_get_material(k); var kind: String = a.get_meta("kind", ""); if kind == "glass" and shade: continue
			var ar := m.mesh.surface_get_arrays(k); var at := V.size(); var r: float = a.get_shader_parameter("radius") * 0.72 if m.name != &"Body" and a.get_shader_parameter("tyre") else 9.0; var im: Image
			var alb: Texture2D = a.get_shader_parameter("alb")
			if alb: im = alb.get_image().duplicate(); im.decompress(); im.clear_mipmaps(); im.resize(256, 256)
			var base: Color = a.get_shader_parameter("col") if a.get_shader_parameter("col") else Color(0.5, 0.5, 0.5); var gloss := Vector2(0.3, 0.2) if kind == "paint" else Vector2(0.1, 0.0) if kind == "glass" else Vector2(clampf(a.get_shader_parameter("rough"), 0.25, 1.0), minf(a.get_shader_parameter("metal"), 0.6))
			if base.s > 0.9 and base.b > 0.5 and not im: base = Color(0.3, 0.3, 0.32)   # the maker's badge colours
			for i in ar[0].size():
				var c := base; var q: Vector3 = ar[0][i]
				if im: var uv: Vector2 = ar[Mesh.ARRAY_TEX_UV][i]; c *= im.get_pixel(posmod(int(uv.x * 256), 256), posmod(int(uv.y * 256), 256))
				if m.name != &"Body" and c.s > 0.5: c = Color(0.42, 0.42, 0.43)   # rims are never blue
				c = c.srgb_to_linear(); c.a = 1.0 if kind == "paint" else 0.0
				if kind == "glass": c = Color(0.02, 0.024, 0.028, 0)
				if Vector2(q.y, q.z).length() > r: c = Color(0.022, 0.022, 0.024, 0).srgb_to_linear(); c.a = 0
				V.append(m.transform * q); N.append(m.basis * ar[1][i]); C.append(c); U.append(gloss)
			for j in ar[Mesh.ARRAY_INDEX]: I.append(j + at)
	var o := []; o.resize(Mesh.ARRAY_MAX); o[0] = V; o[1] = N; o[Mesh.ARRAY_COLOR] = C; o[Mesh.ARRAY_TEX_UV] = U; o[Mesh.ARRAY_INDEX] = I; return o
# --steps names|none for all: writes assets/light/<car>_far.res for every traffic car with two really simple steps in it (about 1000 and 450 triangles) for when it is a few dots on the screen;
# the steps of the engine keep thousands of triangles to the horizon. BROKEN: their far shape lacked doors, wheels or the roof, it is made again from the whole car. Run tools/light_cars.gd after it.
const BROKEN := ["hiace", "sunny17", "sentra", "sportage", "fortuner", "swift", "p3008", "bus"]
const STEPS := [[0.8, 1000], [2.0, 450]]   # length of an edge as the engine counts (from where on it may be used), triangles wanted
func steps(ids: Array) -> void:
	turn = true
	if ids.is_empty(): ids = load("res://vehicles/garage.gd").TRAFFIC.keys()
	for id: String in ids:
		var p := "res://assets/light/%s_far.res" % id; var n: Node = (load("res://assets/cars/%s.scn" % id) as PackedScene).instantiate(); var own: Mesh = n.get_node("Far").mesh; var mt := own.surface_get_material(0)
		var a := gather(n, false) if id in BROKEN else (load(p) if ResourceLoader.exists(p) else own).surface_get_arrays(0) as Array; var b: Array = light(a, 7000, mt).surface_get_arrays(0) if id in BROKEN else a
		for i in Mesh.ARRAY_MAX: if not i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]: b[i] = null
		var lods := {}; var say := "%d" % (b[Mesh.ARRAY_INDEX].size() / 3)
		for s in STEPS:
			var q := light(a, s[1], mt).surface_get_arrays(0); var at: int = b[0].size(); var ix := PackedInt32Array()
			for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]: b[i].append_array(q[i])
			for i in q[Mesh.ARRAY_INDEX]: ix.append(i + at)
			lods[s[0]] = ix; say += " -> %d" % (ix.size() / 3)
		var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], lods); r.surface_set_material(0, mt)
		for k in own.get_meta_list(): r.set_meta(k, own.get_meta(k))
		print("STEPS ", id, " ", say, " ", ResourceSaver.save(r, p, ResourceSaver.FLAG_COMPRESS)); n.free()
func _init() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if args.has("--steps"): args.erase("--steps"); steps(args); quit(); return
	for id in args:
		var p := "res://assets/cars/%s.scn" % id; var n: Node = (load(p) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		for part in [["Far", 12000], ["Shade", 4000]]:
			var m := n.get_node_or_null(part[0]) as MeshInstance3D
			if id in WHOLE: m.mesh = _hold(gather(n, false), m.mesh.surface_get_material(0))   # its old distant piece lost wheels or doors
			if not m or m.mesh.surface_get_array_index_len(0) / 3 < part[1] * 1.4: continue
			var before: int = m.mesh.surface_get_array_index_len(0) / 3; var mt := m.mesh.surface_get_material(0); m.mesh = light(m.mesh.surface_get_arrays(0), part[1], mt)
			ResourceSaver.save(m.mesh, "res://assets/light/%s_%s.res" % [id, part[0].to_lower()], ResourceSaver.FLAG_COMPRESS)
			print("LIGHT ", id, " ", part[0], " ", before, " -> ", m.mesh.surface_get_array_index_len(0) / 3)
		n.free()
	quit()
func join(V: PackedVector3Array, I: PackedInt32Array, cell: float) -> Array:   # one point for each small cube
	var at := {}; var sum := PackedVector3Array(); var cnt := PackedInt32Array(); var to := PackedInt32Array(); to.resize(V.size())
	for i in V.size():
		var k := Vector3i((V[i] / cell).round())
		if not at.has(k): at[k] = sum.size(); sum.append(Vector3.ZERO); cnt.append(0)
		var j: int = at[k]; sum[j] += V[i]; cnt[j] += 1; to[i] = j
	for j in sum.size(): sum[j] /= cnt[j]
	var out := PackedInt32Array(); var had := {}
	for t in range(0, I.size(), 3):
		var a := to[I[t]]; var b := to[I[t + 1]]; var c := to[I[t + 2]]
		if a == b or b == c or a == c: continue
		var q := [a, b, c]; q.sort(); var k := Vector3i(q[0], q[1], q[2])
		if had.has(k): continue
		had[k] = 1; out.append_array([a, b, c])
	return [sum, out]
func seen(V: PackedVector3Array, I: PackedInt32Array) -> PackedInt32Array:   # only what can be seen from outside, looked at from many sides
	const PX := 0.014; var pts := PackedVector3Array(); var of := PackedInt32Array()
	for t in range(0, I.size(), 3):
		var a := V[I[t]]; var b := V[I[t + 1]]; var c := V[I[t + 2]]; var n := clampi(ceili(sqrt((b - a).cross(c - a).length()) / PX), 1, 40)
		for x in n:
			for y in n - x: pts.append(a + (b - a) * ((x + 0.33) / n) + (c - a) * ((y + 0.33) / n)); of.append(t)
	var keep := PackedByteArray(); keep.resize(I.size()); const W := 1100
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, 1, 0.01), Vector3(1, 0.5, 0), Vector3(-1, 0.5, 0), Vector3(0, 0.5, 1), Vector3(0, 0.5, -1), Vector3(1, 0.25, 1), Vector3(-1, 0.25, 1), Vector3(1, 0.25, -1), Vector3(-1, 0.25, -1)]:
		var w := d.normalized(); var u := Vector3.UP.cross(w).normalized(); var v := w.cross(u); var deep := PackedFloat32Array(); deep.resize(W * W); deep.fill(-99.0); var at := PackedInt32Array(); at.resize(pts.size()); var z := PackedFloat32Array(); z.resize(pts.size())
		for i in pts.size():
			var q := pts[i]; var k := (int(q.dot(u) / PX) + W / 2) + (int(q.dot(v) / PX) + W / 2) * W; var e := q.dot(w); at[i] = k; z[i] = e
			if e > deep[k]: deep[k] = e
		for i in pts.size(): if z[i] > deep[at[i]] - 0.008: keep[of[i]] = 1
	var o := PackedInt32Array()
	for t in range(0, I.size(), 3): if keep[t]: o.append(I[t]); o.append(I[t + 1]); o.append(I[t + 2])
	print("   seen from outside: ", o.size() / 3, " of ", I.size() / 3); return o
var turn := false
func light(ar: Array, goal: int, mt: Material) -> ArrayMesh:
	var V: PackedVector3Array = ar[0]; var N: PackedVector3Array = ar[1]; var C: PackedColorArray = ar[Mesh.ARRAY_COLOR]; var U: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV]; var I: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	I = seen(V, I)
	var P := V; var pick := I
	for cell in [0.02, 0.025, 0.03, 0.035, 0.04, 0.045, 0.05, 0.055, 0.06, 0.07, 0.08, 0.09, 0.10, 0.115, 0.13, 0.145, 0.16, 0.18, 0.20, 0.22, 0.25, 0.28, 0.32, 0.36, 0.40, 0.45]:   # even steps only: the engine's own simplifier drops whole wheels at this size
		var j := join(V, I, cell); P = j[0]; pick = j[1]
		if pick.size() / 3 <= goal: print("   joined at ", cell); break
	# colours, gloss and smooth directions: what most of the old skin around says
	var grid := {}; const G := 0.07; var sp := PackedVector3Array(); var sn := PackedVector3Array(); var sf := PackedVector3Array(); var st := PackedInt32Array(); var sw := PackedFloat32Array()
	for t in range(0, I.size(), 3):
		var a := V[I[t]]; var b := V[I[t + 1]]; var c := V[I[t + 2]]; var area := (b - a).cross(c - a).length() * 0.5; var steps := clampi(int(sqrt(area) / 0.03), 1, 24); var fl := (b - a).cross(a - c).normalized() if area > 1e-9 else N[I[t]]
		for x in steps:
			for y in steps - x:
				var w := Vector2((x + 0.33) / steps, (y + 0.33) / steps); var q := a + (b - a) * w.x + (c - a) * w.y; var k := Vector3i((q / G).floor())
				if not grid.has(k): grid[k] = PackedInt32Array()
				grid[k].append(sp.size()); sp.append(q); sf.append(fl); sn.append((N[I[t]] * (1.0 - w.x - w.y) + N[I[t + 1]] * w.x + N[I[t + 2]] * w.y).normalized()); st.append(I[t]); sw.append(area / (steps * (steps + 1) * 0.5))
	var V2 := PackedVector3Array(); var N2 := PackedVector3Array(); var C2 := PackedColorArray(); var U2 := PackedVector2Array(); var I2 := PackedInt32Array(); var map := {}; var soft := {}; var mid_all := Vector3.ZERO
	for q in V: mid_all += q
	mid_all /= V.size()
	for t in range(0, pick.size(), 3):
		var tri := [P[pick[t]], P[pick[t + 1]], P[pick[t + 2]]]; var mid: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0; var up: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		if up.dot(mid - mid_all) < 0.0: up = -up
		var vote := {}; var who := {}; var k := Vector3i((mid / G).floor()); var out_ := Vector3.ZERO
		for r in [1, 2, 3]:
			for x in range(-r, r + 1):
				for y in range(-r, r + 1):
					for z in range(-r, r + 1):
						for i: int in grid.get(k + Vector3i(x, y, z), []):
							var d := mid - sp[i]; var g := exp(-d.length_squared() / 0.0018) * absf(up.dot(sf[i])) * sw[i] * exp(-d.dot(up) * 40.0)   # the outermost skin counts most
							var c := C[st[i]].to_rgba32(); vote[c] = vote.get(c, 0.0) + g; who[c] = st[i]; out_ += sn[i] * g
			if vote.size(): break
		var win := -1.0; var col := Color.BLACK; var uv := Vector2(0.5, 0)
		for c in vote: if vote[c] > win: win = vote[c]; col = C[who[c]]; uv = U[who[c]]
		var order := [0, 1, 2]
		if turn and out_.length_squared() > 0.0:   # a joined triangle may look inwards: turn it to where the old skin looks, or there is a hole
			if up.dot(out_) < 0.0: up = -up
			if (tri[2] - tri[0]).cross(tri[1] - tri[0]).dot(up) < 0.0: order = [0, 2, 1]
		for q: int in order:
			var side := Vector3i((up * 1.3).round()); var ck := [pick[t + q], col.to_rgba32(), side]
			if not map.has(ck):
				var sk := [pick[t + q], side]
				if not soft.has(sk):
					var sum := Vector3.ZERO; var kk := Vector3i((tri[q] / G).floor())
					for x in range(-1, 2):
						for y in range(-1, 2):
							for z in range(-1, 2):
								for i: int in grid.get(kk + Vector3i(x, y, z), []):
									var dn := up.dot(sf[i])
									if absf(dn) > 0.5: sum += sn[i] * signf(up.dot(sn[i])) * sw[i] * dn * dn * exp(-tri[q].distance_squared_to(sp[i]) / 0.0014)
					soft[sk] = sum.normalized() if sum.length_squared() > 1e-16 else up
				map[ck] = V2.size(); V2.append(tri[q]); N2.append(soft[sk]); C2.append(col); U2.append(uv)
			I2.append(map[ck])
	var o := []; o.resize(Mesh.ARRAY_MAX); o[0] = V2; o[1] = N2; o[Mesh.ARRAY_COLOR] = C2; o[Mesh.ARRAY_TEX_UV] = U2; o[Mesh.ARRAY_INDEX] = I2
	var h := ImporterMesh.new(); h.add_surface(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, mt); h.generate_lods(60, 25, []); return h.get_mesh()
