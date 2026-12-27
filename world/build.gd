class_name Build
# Small mesh helpers shared by the world scripts.
static func tex(n: String) -> Texture2D: return load("res://assets/tex/%s.jpg" % n)
static func noise() -> NoiseTexture2D:
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.012
	f.fractal_octaves = 5
	var t := NoiseTexture2D.new()
	t.noise = f; t.seamless = true; t.width = 1024; t.height = 1024; t.generate_mipmaps = true
	return t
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
	for v in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		st.set_normal(n); st.set_uv(v[1]); st.add_vertex(v[0])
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
static func many(parent: Node3D, mesh: Mesh, mat: Material, xf: Array[Transform3D], far := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = xf.size()
	for i in xf.size(): mm.set_instance_transform(i, xf[i])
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
static func palm(seed_v: int, height: float) -> Array[ArrayMesh]:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := int(height / 0.16); var bend := Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5))
	var at := func(i: float) -> Vector3: var k := i / rings; return Vector3(bend.x * k * k, height * k, bend.y * k * k)
	for i in rings:
		for s in 12:
			var a0 := TAU * s / 12.0; var a1 := TAU * (s + 1) / 12.0
			var r0 := 0.25 + 0.10 * exp(-i * 0.25) ; var r1 := r0 + 0.045
			var p: Vector3 = at.call(float(i)); var q: Vector3 = at.call(float(i + 1))
			var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
			quad(t, p + d0 * r0, q + d0 * r1, q + d1 * r1, p + d1 * r0, Vector2(s, i), Vector2(s, i + 1), Vector2(s + 1, i + 1), Vector2(s + 1, i))
	var f := SurfaceTool.new(); f.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Vector3 = at.call(float(rings))
	for k in 58:
		var yaw := k * 2.39996 + r.randf() * 0.3; var age := k / 58.0
		var pitch := lerpf(1.35, -0.75, age) + r.randf_range(-0.1, 0.1); var ln := r.randf_range(3.1, 3.9)
		var p := top; var fwd := Vector3(cos(yaw), 0, sin(yaw)); var side := Vector3(-sin(yaw), 0, cos(yaw))
		for j in 26:
			pitch -= 0.034 + 0.02 * age
			var dir: Vector3 = fwd * cos(pitch) + Vector3.UP * sin(pitch); var up: Vector3 = side.cross(dir).normalized()
			if up.y < 0: up = -up
			var q: Vector3 = p + dir * ln / 26.0
			quad(f, p - side * 0.018, q - side * 0.016, q + side * 0.016, p + side * 0.018, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, Vector2.ONE)
			if j > 3:
				for sg: float in [-1.0, 1.0]:
					for h in 3:
						var b: Vector3 = p.lerp(q, h / 3.0); var ll := 0.52 * sin(clampf(j / 26.0, 0.12, 0.97) * PI) + 0.12
						var tip: Vector3 = b + (side * sg * 0.80 + dir * 0.55 + up * 0.34 + Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5) * 0.2) * ll
						var n: Vector3 = (up + Vector3.UP * 0.4).normalized(); var w := dir * 0.027
						for v in [[b - w, 0.0], [tip, 1.0], [b + w, 0.0]]:
							f.set_normal(n); f.set_uv(Vector2(v[1], age)); f.add_vertex(v[0])
			p = q
	return [t.commit(), f.commit()]

# Leafy ball made of small leaves, for street trees and shrubs. Returns [wood, leaves].
static func tree(seed_v: int, trunk: float, crown: Vector3, blobs: int, leaves: int, leaf: float) -> Array[ArrayMesh]:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var limb := func(a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		var d := (b - a).normalized(); var x := d.cross(Vector3(0.3, 0.1, 0.9)).normalized(); var y := d.cross(x)
		for s in 7:
			var u0 := x * cos(TAU * s / 7.0) + y * sin(TAU * s / 7.0); var u1 := x * cos(TAU * (s + 1) / 7.0) + y * sin(TAU * (s + 1) / 7.0)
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
