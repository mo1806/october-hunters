extends Node
# Turns the downloaded car files into one common form: metres, nose to -z, tyres on y 0, four separate wheels,
# one mesh per part with our own materials and automatic levels of detail. Saves assets/cars/<name>.scn
# turn: degrees; len: real length; paint: material(s) that carry the body colour; tex 2 = colour lives in the texture
const CARS := {
	"evo9": {"turn": 180, "len": 4.49, "paint": "Body_Paint", "mode": 1, "lamp": "Lights"},
	"lancermid": {"turn": 180, "len": 4.62, "paint": "^Material$", "mode": 1},
	"e36": {"turn": 180, "len": 4.43, "paint": "CarPaint|MainColor", "mode": 1, "drop": "Scene"},
	"nexia": {"turn": 180, "len": 4.48, "paint": "Body", "mode": 2, "gain": 2.6},
	"logan": {"turn": 180, "len": 4.25, "paint": "Kuzov", "mode": 2, "gain": 1.7},
	"vaz2104": {"turn": 180, "len": 4.12, "paint": "Body", "mode": 2, "gain": 1.7},
	"lada2107b": {"turn": 180, "len": 4.15, "paint": "car_paint", "mode": 1},
	"w124": {"turn": 180, "len": 4.66, "paint": "CarPaint", "mode": 1},
	"corolla80": {"turn": 180, "len": 4.14, "paint": "^body", "mode": 1},
	"passatb3": {"turn": 180, "len": 4.57, "paint": "", "mode": 1},
	"hiace": {"turn": 180, "len": 4.43, "paint": "mat", "mode": 1, "van": true},
	"hilux": {"turn": 0, "len": 5.26, "paint": "01_-_Default", "mode": 1},
	"bus": {"turn": 90, "len": 11.0, "paint": "", "mode": 0},
	"garbage": {"file": "civil", "turn": 0, "auto": true, "len": 8.2, "only": "garbagetruck|optics_tex_1$", "paint": "", "mode": 0},
	"ambulance": {"file": "civil", "turn": 0, "auto": true, "len": 6.4, "only": "ambulance|decals_tex$|glass_tex$|optics_tex$", "paint": "", "mode": 0},
}
const SOLID := preload("res://shaders/car.gdshader")
const WHEEL := preload("res://shaders/car_wheel.gdshader")
const GLASS := preload("res://shaders/car_glass.gdshader")
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var names := a if a.size() else PackedStringArray(CARS.keys())
	for n in names: build(n, CARS[n])
	get_tree().quit()
func rx(s: String) -> RegEx:
	var r := RegEx.new(); r.compile("(?i)" + s); return r
func build(name_: String, o: Dictionary) -> void:
	var t0 := Time.get_ticks_msec(); var d := GLTFDocument.new(); var st := GLTFState.new()
	d.append_from_file("res://assets/cars/src/%s.glb" % o.get("file", name_), st); var root: Node3D = d.generate_scene(st); add_child(root)
	var only := rx(o.get("only", ".*")); var drop := rx(o.get("drop", "^$zz")); var turn := Basis(Vector3.UP, deg_to_rad(o.turn))
	var parts := []; var box := AABB(); var first := true
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(s); var mn := mt.resource_name if mt else ""
			if not only.search(mn) or (o.has("drop") and drop.search(mn)): continue
			if m.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: continue
			var ar := m.mesh.surface_get_arrays(s); var x := Transform3D(turn, Vector3.ZERO) * m.global_transform; var v: PackedVector3Array = x * (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var nb := x.basis.inverse().transposed(); var nn := PackedVector3Array(); nn.resize(v.size()); var src: PackedVector3Array = ar[Mesh.ARRAY_NORMAL] if ar[Mesh.ARRAY_NORMAL] else PackedVector3Array()
			for i in v.size(): nn[i] = (nb * src[i]).normalized() if src.size() else Vector3.UP
			var idx: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			parts.append({"v": v, "n": nn, "u": ar[Mesh.ARRAY_TEX_UV], "i": idx, "m": mt, "flip": x.basis.determinant() < 0})
			for q in v: box = AABB(q, Vector3.ZERO) if first else box.expand(q); first = false
	if o.has("auto"):   # parked at an angle in the file: turn it to the narrowest outline
		var bw := 1e9; var ba := 0.0
		for a in 180:
			var e := Vector2(1, 0).rotated(deg_to_rad(a)); var lo := 1e9; var hi := -1e9
			for p in parts:
				var v: PackedVector3Array = p.v
				for i in range(0, v.size(), 5):
					var q := v[i].x * e.x + v[i].z * e.y
					lo = minf(lo, q); hi = maxf(hi, q)
			if hi - lo < bw: bw = hi - lo; ba = deg_to_rad(a)
		var R := Basis(Vector3.UP, ba + deg_to_rad(o.turn)); first = true
		for p in parts:
			p.v = Transform3D(R, Vector3.ZERO) * (p.v as PackedVector3Array); p.n = Transform3D(R, Vector3.ZERO) * (p.n as PackedVector3Array)
			for q in p.v: box = AABB(q, Vector3.ZERO) if first else box.expand(q); first = false
	var k: float = o.len / box.size.z; var c := box.get_center(); var y0 := box.position.y
	for p in parts:
		var v: PackedVector3Array = p.v
		for i in v.size(): v[i] = (v[i] - Vector3(c.x, y0, c.z)) * k
		p.v = v
	var W := wheels(parts, o.len)
	# sort every triangle into the body or one of the wheels
	var out := {}
	for p in parts:
		var v: PackedVector3Array = p.v; var idx: PackedInt32Array = p.i; var hit := PackedByteArray(); hit.resize(v.size())
		for i in v.size():
			hit[i] = 0
			for w in 4:
				var h: Array = W[w]; var q := v[i] - (h[0] as Vector3)
				if absf(q.x) < h[2] and q.y * q.y + q.z * q.z < pow(h[1] * 1.025, 2): hit[i] = w + 1; break
		var g := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
		for i in range(0, idx.size() - 2, 3):
			var w := hit[idx[i]]
			if w != hit[idx[i + 1]] or w != hit[idx[i + 2]]: w = 0
			if p.flip: g[w].append_array([idx[i], idx[i + 2], idx[i + 1]])
			else: g[w].append_array([idx[i], idx[i + 1], idx[i + 2]])
		for w in 5:
			if g[w].is_empty(): continue
			var key := [w, p.m]
			if not out.has(key): out[key] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
			var e: Array = out[key]; var map := PackedInt32Array(); map.resize(v.size()); map.fill(-1); var off: Vector3 = W[w - 1][0] if w else Vector3.ZERO; var uv: Variant = p.u
			var V: PackedVector3Array = e[0]; var N: PackedVector3Array = e[1]; var U: PackedVector2Array = e[2]; var I: PackedInt32Array = e[3]
			for j in g[w]:
				if map[j] < 0: map[j] = V.size(); V.append(v[j] - off); N.append(p.n[j]); U.append(uv[j] if uv else Vector2.ZERO)
				I.append(map[j])
			out[key] = [V, N, U, I]
	var car := Node3D.new(); car.name = name_; var tris := 0; var mats := {}
	for w in 5:
		var im := ImporterMesh.new(); var any := false
		for key in out:
			if key[0] != w: continue
			var e: Array = out[key]; var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = e[0]; ar[Mesh.ARRAY_NORMAL] = e[1]; ar[Mesh.ARRAY_TEX_UV] = e[2]; ar[Mesh.ARRAY_INDEX] = e[3]; tris += e[3].size() / 3
			var mk := [key[1], w > 0]
			if not mats.has(mk): mats[mk] = material(key[1], o, w > 0)
			if (key[1] is BaseMaterial3D) and key[1].normal_texture:
				var tl := SurfaceTool.new(); tl.create_from_arrays(ar); tl.generate_tangents(); ar = tl.commit_to_arrays()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, mats[mk], key[1].resource_name if key[1] else ""); any = true
		if not any: print("  EMPTY part ", w); continue
		im.generate_lods(60, 25, [])
		var mi := MeshInstance3D.new(); mi.mesh = im.get_mesh(); mi.name = ["Body", "FL", "FR", "RL", "RR"][w]
		if w:
			mi.position = W[w - 1][0]; for i in mi.mesh.get_surface_count(): mi.mesh.surface_get_material(i).set_shader_parameter("radius", W[w - 1][1])
		car.add_child(mi); mi.owner = car
	# widest points along the car make the crash shape
	var hull := PackedVector3Array(); var bins := {}
	for key in out:
		if key[0] != 0: continue
		for q: Vector3 in out[key][0]:
			var b := Vector2i(roundi(q.z / 0.35), roundi(q.y / 0.25))
			if not bins.has(b) or bins[b] < absf(q.x): bins[b] = absf(q.x)
	for b: Vector2i in bins:
		for s in [-1.0, 1.0]:
			if b.y * 0.25 > 0.2 and bins[b] > 0.3: hull.append(Vector3(s * bins[b] * 0.97, b.y * 0.25, b.x * 0.35))
	car.set_meta("wheels", W); car.set_meta("size", box.size * k); car.set_meta("hull", hull)
	var ps := PackedScene.new(); ps.pack(car); var err := ResourceSaver.save(ps, "res://assets/cars/%s.scn" % name_, ResourceSaver.FLAG_COMPRESS)
	print("%s size %.2v tris %d mats %d wheels %s save %d  %d ms" % [name_, box.size * k, tris, mats.size(), W.map(func(q): return "%.2v r%.2f w%.2f" % q), err, Time.get_ticks_msec() - t0]); root.queue_free()
# finds the four tyres: they are what touches the ground, and their outline is a circle resting on it
func wheels(parts: Array, L: float) -> Array:
	var out := []; var pts := PackedVector3Array()
	for p in parts:
		for v: Vector3 in p.v:
			if v.y < 1.1: pts.append(v)
	for f in [-1.0, 1.0]:
		var lo := []
		for v in pts:
			if v.y < 0.035 and v.z * f > L * 0.1: lo.append(v.z)
		lo.sort(); var z0: float = (lo[lo.size() / 50] + lo[lo.size() - 1 - lo.size() / 50]) * 0.5 if lo.size() else f * L * 0.3
		var best := -1.0; var bz := z0; var br := 0.31
		for zi in range(-8, 9):
			var z := z0 + zi * 0.012
			for ri in range(24, 56):
				var r := ri * 0.01; var ang := {}
				for v in pts:
					if absf(v.z - z) > r + 0.01 or absf(v.x) < 0.4: continue
					var e := sqrt(pow(v.z - z, 2) + pow(v.y - r, 2))
					if absf(e - r) < 0.006: ang[int((atan2(v.y - r, v.z - z) + PI) * 16 / TAU)] = 1 + ang.get(int((atan2(v.y - r, v.z - z) + PI) * 16 / TAU), 0)
				var sc := float(ang.size()) + minf(r, 0.5) * 2.0
				if sc > best: best = sc; bz = z; br = r
		for s in [-1.0, 1.0]:
			var x0 := 9.0; var x1 := 0.0
			for v in pts:
				if v.y < br * 0.25 and absf(v.z - bz) < br * 0.6 and v.x * s > 0.3: x0 = minf(x0, v.x * s); x1 = maxf(x1, v.x * s)
			if x1 == 0.0: x0 = 0.6; x1 = 0.8
			x0 = maxf(x0, x1 - 0.42); out.append([Vector3(s * (x0 + x1) * 0.5, br, bz), br, (x1 - x0) * 0.5 + 0.03])
	if absf(out[0][1] - out[2][1]) > 0.035 and L < 6.0:   # one axle was read too big: both use the smaller tyre
		var r := minf(out[0][1], out[2][1])
		for q in out: q[1] = r; q[0].y = r
	return out
func material(m: Material, o: Dictionary, wheel := false) -> ShaderMaterial:
	var b := m as BaseMaterial3D; var n := (m.resource_name if m else "").to_lower(); var s := ShaderMaterial.new()
	var see := b and b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and b.albedo_color.a < 0.95
	if not wheel and (rx("glass|window|windshield|sklo|tinted").search(n) and not rx("headl|front_light|lens").search(n) or (see and not rx("light|lens|lamp").search(n))):
		s.shader = GLASS; s.set_meta("kind", "glass"); return s
	s.shader = WHEEL if wheel else SOLID; s.set_meta("kind", "solid")
	if b:
		s.set_shader_parameter("col", Color(b.albedo_color, 1)); s.set_shader_parameter("rough", clampf(b.roughness, 0.08, 1.0)); s.set_shader_parameter("metal", b.metallic)
		if b.albedo_texture: s.set_shader_parameter("alb", tex(b.albedo_texture, false))
		if b.normal_texture: s.set_shader_parameter("nor", tex(b.normal_texture, true)); s.set_shader_parameter("nor_on", 1.0)
		if b.roughness_texture: s.set_shader_parameter("orm", tex(b.roughness_texture, false))
	if wheel and not (b and b.albedo_texture): s.set_shader_parameter("tyre", 1.0)
	if not wheel and o.paint != "" and rx(o.paint).search(n):
		s.set_meta("kind", "paint"); s.set_shader_parameter("paint_on", float(o.mode)); s.set_shader_parameter("coat", 1.0); s.set_shader_parameter("gain", o.get("gain", 1.6))
		if o.mode == 1: s.set_shader_parameter("rough", 0.32); s.set_shader_parameter("metal", 0.25)
	if o.has("van"): s.set_shader_parameter("van", 1.0)
	if rx("brake_light|stoplamp|rearlight|red_brake|headlights_red|backlight").search(n): s.set_meta("kind", "brake"); s.set_shader_parameter("light_col", Color(1, 0.03, 0.02))
	return s
func tex(t: Texture2D, normal: bool) -> Texture2D:
	var i := t.get_image()
	if i.is_compressed(): i.decompress()
	if maxi(i.get_width(), i.get_height()) > 2048: i.resize(mini(2048, i.get_width()), mini(2048, i.get_height()))
	i.generate_mipmaps(normal); i.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if normal else Image.COMPRESS_SOURCE_GENERIC)
	return ImageTexture.create_from_image(i)
