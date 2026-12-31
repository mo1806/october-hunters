class_name Build
# Small mesh helpers shared by the world scripts.
static func tex(n: String) -> Texture2D:   # as large as the graphics level needs (tools/small_tex.py)
	var d := Prefs.tex_dir(); var p := "res://assets/tex/%s%s.jpg" % [d, n]
	return load(p if d == "" or ResourceLoader.exists(p) else "res://assets/tex/%s.jpg" % n)
# dev/bake_noise.gd preserves the original L8 texels and all ten mip levels.
# Share one immutable texture across the world, its streamed pieces and cabins.
static func noise() -> Texture2D:
	return preload("res://world/surface_noise.res")
static func shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params: m.set_shader_parameter(k, params[k])
	return m
static func pbr(n: String, tile: float, tint := Color.WHITE, rough := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(n + "_diff"); m.albedo_color = tint
	m.normal_enabled = true; m.normal_texture = tex(n + "_nor")
	m.roughness_texture = tex(n + "_arm"); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = rough
	m.ao_enabled = true; m.ao_texture = tex(n + "_arm"); m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m
static func flat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = rough; m.metallic = metal
	return m
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	# a b c d clockwise as seen from the front (Godot front faces are clockwise)
	var n := (c - a).cross(b - a).normalized()
	# SurfaceTool retains the normal. Avoid seven temporary arrays per face.
	st.set_normal(n)
	st.set_uv(ua); st.add_vertex(a)
	st.set_uv(ub); st.add_vertex(b)
	st.set_uv(uc); st.add_vertex(c)
	st.set_uv(ua); st.add_vertex(a)
	st.set_uv(uc); st.add_vertex(c)
	st.set_uv(ud); st.add_vertex(d)
# Sweeps a profile (x, y points, left to right as seen looking down -Z) from z0 to z1.
static func extrude(profile: PackedVector2Array, z0: float, z1: float, step := 40.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := z0
	while z > z1:
		var e: float = maxf(z - step, z1)
		var u := 0.0
		for i in profile.size() - 1:
			var p := profile[i]; var q := profile[i + 1]; var l := p.distance_to(q)
			quad(st, Vector3(p.x, p.y, z), Vector3(p.x, p.y, e), Vector3(q.x, q.y, e), Vector3(q.x, q.y, z), Vector2(u, -z), Vector2(u, -e), Vector2(u + l, -e), Vector2(u + l, -z))
			u += l
		z = e
	st.generate_tangents()
	return st.commit()
static func add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh; m.material_override = mat; m.position = pos
	m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	parent.add_child(m)
	return m
static func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size
	return add(parent, b, mat, pos)
static func many(parent: Node3D, mesh: Mesh, mat: Material, xf: Array[Transform3D], far := 0.0, colors := PackedColorArray()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.use_colors = not colors.is_empty(); mm.instance_count = xf.size()
	for i in xf.size(): mm.set_instance_transform(i, xf[i])
	for i in colors.size(): mm.set_instance_color(i, colors[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	if mat: n.material_override = mat
	n.visibility_range_end = far
	parent.add_child(n)
	return n
# Spreads a downloaded model; `variant` picks one of several plants laid side by side in the file.
static func scatter(parent: Node3D, path: String, variant: int, xf: Array[Transform3D], far := 0.0) -> void:
	var s: Node3D = (load(path) as PackedScene).instantiate()
	var found: Array[Node] = s.find_children("*", "MeshInstance3D", true, false)
	if variant >= 0: found = [found[variant % found.size()]]
	for m: MeshInstance3D in found:
		var local := Transform3D.IDENTITY; var n: Node = m
		while n is Node3D and n != s: local = (n as Node3D).transform * local; n = n.get_parent()
		if variant >= 0:
			var c := (local * m.mesh.get_aabb()).get_center(); local.origin -= Vector3(c.x, 0, c.z)
		var all: Array[Transform3D] = []
		for x in xf: all.append(x * local)
		many(parent, m.mesh, null, all, far)
	s.free()
# light: 1 = every leaf, 3 = from about 100 m, 7 = from about 500 m
static func palm(seed_v: int, height: float, light := 1) -> Array[ArrayMesh]:
	var ring := 1 if light == 1 else 6 if light == 3 else 17; var sides := 12 if light == 1 else 6 if light == 3 else 4; var stem := 1 if light == 1 else 6 if light == 3 else 13
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := int(height / 0.16); var bend := Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5))
	var at := func(i: float) -> Vector3: var k := i / rings; return Vector3(bend.x * k * k, height * k, bend.y * k * k)
	for i in range(0, rings, ring):
		for s in sides:
			var a0 := TAU * s / sides; var a1 := TAU * (s + 1) / sides
			var r0 := 0.25 + 0.10 * exp(-i * 0.25) ; var r1 := r0 + 0.045
			var p: Vector3 = at.call(float(i)); var q: Vector3 = at.call(float(mini(i + ring, rings)))
			var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
			quad(t, p + d0 * r0, q + d0 * r1, q + d1 * r1, p + d1 * r0, Vector2(s, i), Vector2(s, i + ring), Vector2(s + 1, i + ring), Vector2(s + 1, i))
	var f := SurfaceTool.new(); f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Vector3 = at.call(float(rings))
	for k in range(0, 58, 2 if light > 3 else 1):
		var yaw := k * 2.39996 + r.randf() * 0.3; var age := k / 58.0
		var pitch := lerpf(1.35, -0.75, age) + r.randf_range(-0.1, 0.1); var ln := r.randf_range(3.1, 3.9)
		var p := top; var from := top; var fwd := Vector3(cos(yaw), 0, sin(yaw)); var side := Vector3(-sin(yaw), 0, cos(yaw))
		for j in 26:
			pitch -= 0.034 + 0.02 * age
			var dir: Vector3 = fwd * cos(pitch) + Vector3.UP * sin(pitch); var up: Vector3 = side.cross(dir).normalized()
			if up.y < 0: up = -up
			var q: Vector3 = p + dir * ln / 26.0
			if (j + 1) % stem == 0 or j == 25:
				var fat := 1.0 if light == 1 else 1.5 if light == 3 else 3.0; quad(f, from - side * 0.018 * fat, q - side * 0.016 * fat, q + side * 0.016 * fat, from + side * 0.018 * fat, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, Vector2.ONE); from = q
			if j > 3 and j % light == 0:
				for sg: float in [-1.0, 1.0]:
					for h in (3 if light == 1 else 1):
						var b: Vector3 = p.lerp(q, h / 3.0); var ll := 0.52 * sin(clampf(j / 26.0, 0.12, 0.97) * PI) + 0.12
						var tip: Vector3 = b + (side * sg * 0.80 + dir * 0.55 + up * 0.34 + Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5) * 0.2) * ll
						var n: Vector3 = (up + Vector3.UP * 0.4).normalized(); var w := dir * 0.027 * (1.0 if light == 1 else light * 1.9)
						for v in [[b - w, 0.0], [tip, 1.0], [b + w, 0.0]]:
							f.set_normal(n); f.set_uv(Vector2(v[1], age)); f.add_vertex(v[0])
			p = q
	return [t.commit(), f.commit()]

# Leafy ball made of small leaves, for street trees and shrubs. Returns [wood, leaves].
static func tree(seed_v: int, trunk: float, crown: Vector3, blobs: int, leaves: int, leaf: float) -> Array[ArrayMesh]:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_ := 7 if leaves > 500 else 3   # sides of a branch
	var limb := func(a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		var d := (b - a).normalized(); var x := d.cross(Vector3(0.3, 0.1, 0.9)).normalized(); var y := d.cross(x)
		for s in n_:
			var u0 := x * cos(TAU * s / n_) + y * sin(TAU * s / n_); var u1 := x * cos(TAU * (s + 1) / n_) + y * sin(TAU * (s + 1) / n_)
			quad(t, a + u1 * ra, b + u1 * rb, b + u0 * rb, a + u0 * ra, Vector2(s, 0), Vector2(s, 6), Vector2(s + 1, 6), Vector2(s + 1, 0))
	var fork := Vector3(r.randf_range(-0.12, 0.12), trunk, r.randf_range(-0.12, 0.12))
	limb.call(Vector3(0, -0.2, 0), fork, 0.13 * maxf(trunk, 0.3) / 2.0, 0.09 * maxf(trunk, 0.3) / 2.0)
	var f := SurfaceTool.new(); f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := fork + Vector3(0, crown.y * 0.85, 0)
	for i in blobs:
		var o := Vector3(r.randf_range(-1, 1), r.randf_range(-0.75, 0.9), r.randf_range(-1, 1)).limit_length(1.0)
		var c := mid + o * crown * 0.68; var rad := r.randf_range(0.30, 0.48)
		limb.call(fork, c, 0.05 * maxf(trunk, 0.3) / 2.0, 0.012)
		for k in leaves / blobs:
			var d := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
			var q := c + d * crown * rad * pow(r.randf(), 0.35)
			var out := ((q - mid) / crown + d * 0.5).normalized()
			var a := (Vector3(r.randfn(), r.randfn(), r.randfn()) + out * 0.6).normalized() * leaf * r.randf_range(0.7, 1.3)
			var b := a.cross(d + Vector3(0.1, 0.2, 0.3)).normalized() * leaf * 0.42
			var n := (out + Vector3.UP * 0.35).normalized()
			var shade := clampf(((q - mid) / crown).length(), 0, 1)
			for v in [q - a * 0.5, q + b, q + a * 0.5, q - a * 0.5, q + a * 0.5, q - b]:
				f.set_normal(n); f.set_uv(Vector2(shade, r.randf() * 0.7)); f.add_vertex(v)
	return [t.commit(), f.commit()]

# Plain saloon (0) or minibus (1) for car parks and distant traffic. Front is +z. Returns [paint, glass, black, lamps].
static func filler_car(kind: int) -> Array[ArrayMesh]:
	var paint := SurfaceTool.new(); var glass := SurfaceTool.new(); var black := SurfaceTool.new(); var lamp := SurfaceTool.new()
	for s in [paint, glass, black, lamp]: s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [z, half width, shoulder height, top height at the middle]
	var low := [[-2.24, 0.70, 0.62, 0.66], [-2.16, 0.80, 0.88, 0.93], [-1.95, 0.85, 0.96, 1.01], [-1.3, 0.88, 0.95, 1.0], [0.0, 0.89, 0.92, 0.97], [0.95, 0.88, 0.89, 0.97], [1.6, 0.86, 0.80, 0.88], [2.02, 0.81, 0.68, 0.76], [2.22, 0.70, 0.56, 0.60]]
	var cab := [[-1.72, 0.74, 0.98, 0.99], [-1.05, 0.62, 1.38, 1.42], [-0.3, 0.61, 1.44, 1.48], [0.25, 0.61, 1.42, 1.46], [1.12, 0.74, 0.94, 0.96]]
	var wz := [-1.33, 1.36]; var ht := 0.80
	if kind == 1:
		low = [[-2.36, 0.78, 1.05, 1.06], [-2.30, 0.84, 1.08, 1.10], [0.0, 0.85, 1.08, 1.1], [1.6, 0.85, 1.05, 1.08], [2.1, 0.82, 0.96, 1.0], [2.36, 0.74, 0.80, 0.86]]
		cab = [[-2.34, 0.80, 1.06, 1.07], [-2.20, 0.74, 1.84, 1.93], [-1.0, 0.74, 1.88, 1.97], [0.9, 0.74, 1.86, 1.95], [2.02, 0.79, 1.02, 1.04]]
		wz = [-1.45, 1.55]; ht = 0.9
	var ring := func(q: Array, b: float, skirt: float) -> Array:
		return [Vector3(-q[1] * b, skirt, q[0]), Vector3(-q[1], lerpf(skirt, q[2], 0.45), q[0]), Vector3(-q[1] * 0.985, q[2], q[0]), Vector3(-q[1] * 0.80, q[3] - 0.012, q[0]), Vector3(0, q[3], q[0]), Vector3(q[1] * 0.80, q[3] - 0.012, q[0]), Vector3(q[1] * 0.985, q[2], q[0]), Vector3(q[1], lerpf(skirt, q[2], 0.45), q[0]), Vector3(q[1] * b, skirt, q[0])]
	var skin := func(st: SurfaceTool, a: Array, b: Array, from: int, to: int) -> void:
		for k in range(from, to): quad(st, a[k], a[k + 1], b[k + 1], b[k], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	for i in low.size() - 1: skin.call(paint, ring.call(low[i], 0.93, 0.24), ring.call(low[i + 1], 0.93, 0.24), 0, 8)
	for e in [0, low.size() - 1]:
		var r: Array = ring.call(low[e], 0.93, 0.24)
		for k in range(1, 8):
			if e == 0: quad(paint, r[0], r[k], r[k + 1], r[k + 1], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
			else: quad(paint, r[0], r[k + 1], r[k], r[k], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	for i in cab.size() - 1:
		var a: Array = ring.call(cab[i], 1.08, 0.90 if kind == 0 else 1.05); var b: Array = ring.call(cab[i + 1], 1.08, 0.90 if kind == 0 else 1.05)
		var roof := i > 0 and i < cab.size() - 2
		skin.call(glass, a, b, 0, 2); skin.call(glass, a, b, 6, 8); skin.call(paint if roof else glass, a, b, 2, 6)
		if roof or i == 0:   # pillars
			for x in [2, 6]:
				var p: Vector3 = b[x]; var q: Vector3 = b[x - 2] if x == 2 else b[x + 2]; var d := Vector3(signf(p.x) * 0.012, 0, 0); var w := Vector3(0, 0, 0.05)
				for f in [0, 1]: quad(paint, p + d - w * (1 if f else -1), q + d - w * (1 if f else -1), q + d + w * (1 if f else -1), p + d + w * (1 if f else -1), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	for z: float in wz:
		for sx: float in [-1.0, 1.0]:
			for k in 18:
				var a0 := TAU * k / 18.0; var a1 := TAU * (k + 1) / 18.0; var r := 0.325; var o := Vector3(sx * 0.80, r, z)
				var u := Vector3(0, sin(a0), cos(a0)); var v := Vector3(0, sin(a1), cos(a1)); var n := Vector3(sx * 0.115, 0, 0)
				# arch shadow, tyre side, rim
				for l: Array in [[0.0, 1.0, 0.0, black], [0.0, 0.62, 0.006, lamp]]:
					var c := o + n + Vector3(sx * l[2], 0, 0); var q := [c, c + u * r * l[1], c + v * r * l[1]]
					if sx < 0: q.reverse()
					(l[3] as SurfaceTool).set_normal(Vector3(sx, 0, 0)); (l[3] as SurfaceTool).set_uv(Vector2.ZERO)
					for w: Vector3 in q: l[3].set_normal(Vector3(sx, 0, 0)); l[3].set_uv(Vector2.ZERO); l[3].add_vertex(w)
				quad(black, o + n + u * r, o - n + u * r, o - n + v * r, o + n + v * r, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
				quad(black, o + n + v * r, o - n + v * r, o - n + u * r, o + n + u * r, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	var under := BoxMesh.new(); under.size = Vector3(1.55, 0.22, 4.1); black.append_from(under, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0)))
	var hl := BoxMesh.new(); hl.size = Vector3(0.34, 0.13, 0.12)
	for sx: float in [-1.0, 1.0]: lamp.append_from(hl, 0, Transform3D(Basis(Vector3.UP, sx * 0.35), Vector3(sx * 0.58, ht * 0.80, low[-1][0] - 0.05)))
	var out: Array[ArrayMesh] = [paint.commit(), glass.commit(), black.commit(), lamp.commit()]
	return out
