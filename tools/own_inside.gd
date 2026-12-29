extends RefCounted
# Cars that keep the inside their own model came with (option "own"): the triangles between the doors go to a mesh "Inside",
# the steering wheel to "Steer" with its axle as own z, everything with the file's own colours and pictures.
# part 5 = inside, 6 = steering wheel. Afterwards the car carries meta "hip" (where the driver sits) and "glass_at" (the mirror).
static func rx(s: String) -> RegEx: var r := RegEx.new(); r.compile("(?i)" + s); return r
static func split(parts: Array, W: Array, high: float, o: Dictionary) -> Dictionary:
	var z0: float = (W[0][0].z + W[2][0].z) * 0.5 + 0.12 + o.get("back", 0.0); var y0: float = o.get("floor", 0.20); var all := rx(o.own if o.own is String and o.own != "" else "^$zz"); var not_ := rx(o.get("skin", "^$zz")); var paint := rx(o.paint)
	var glass := rx(o.get("glass", "glass|window")); var half: float = o.get("half", 0.70); var add := []
	for p in parts:
		var mn: String = p.m.resource_name if p.m else ""
		if not_.search(mn) or (glass.search(mn) and not all.search(mn)): continue
		var keep := PackedInt32Array(); var ins := PackedInt32Array(); var v: PackedVector3Array = p.v; var idx: PackedInt32Array = p.i; var whole := all.search(mn) != null; var painted: bool = o.paint != "" and paint.search(mn) != null
		for i in range(0, idx.size() - 2, 3):
			var m := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0; var f := smoothstep(high * 0.55, high * 0.95, m.y)   # the cabin narrows and shortens to the top
			var in_: bool = whole or (not painted and absf(m.x) < lerpf(half, half - 0.16, f) and m.y > y0 and m.y < high - 0.055 and m.z > z0 - lerpf(1.25, 0.35, f) and m.z < z0 + lerpf(1.45, 1.25, f))
			if in_: ins.append_array([idx[i], idx[i + 1], idx[i + 2]])
			else: keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		if ins.is_empty(): continue
		p.i = keep; add.append({"v": v, "n": p.n, "u": p.u, "i": ins, "m": p.m, "flip": p.flip, "part": 5})
	var st: Array = o.steer if o.has("steer") else find(add, z0, high, o.get("steer_r", 0.18), o.get("steer_min", 14.0))
	if st.is_empty(): print("  NO STEERING WHEEL FOUND"); parts.append_array(add); return {}
	var c: Vector3 = st[0]; var x := Transform3D(Basis(Vector3.RIGHT, -float(st[1])), c); var inv := x.affine_inverse(); var r: float = st[2]; var deep: Array = o.get("steer_deep", [-0.075, 0.07]); var turned := []
	for p in add:
		var keep := PackedInt32Array(); var wh := PackedInt32Array(); var q := PackedVector3Array(); var v: PackedVector3Array = p.v; var idx: PackedInt32Array = p.i; var near := PackedByteArray(); near.resize(v.size())
		for j in idx: if near[j] == 0: var l := inv * v[j]; near[j] = 2 if l.z > deep[0] and l.z < deep[1] and Vector2(l.x, l.y).length() < r + 0.012 else 1
		for i in range(0, idx.size() - 2, 3): (wh if near[idx[i]] == 2 and near[idx[i + 1]] == 2 and near[idx[i + 2]] == 2 else keep).append_array([idx[i], idx[i + 1], idx[i + 2]])
		p.i = keep
		if wh.size(): turned.append({"v": v, "n": p.n, "u": p.u, "i": wh, "m": p.m, "flip": p.flip, "part": 6})
	var n := 0; for p in turned: n += p.i.size() / 3
	var a := 0; for p in add: a += p.i.size() / 3
	print("  own inside ", a, " triangles, wheel ", n, " at %.3v tilt %.2f r %.3f" % [c, st[1], r]); parts.append_array(add); parts.append_array(turned)
	var out := {"steer": x, "hip": Vector3(absf(c.x), minf(c.y - 0.30, high - 1.0) + o.get("sit", 0.0), c.z + 0.47 + o.get("away", 0.0))}   # low enough for the head to stay under the roof
	var g := AABB(); var first := true   # the glass of the inside mirror
	for p in add:
		if not rx(o.get("mirror", "mirror")).search(p.m.resource_name if p.m else ""): continue
		for j: int in p.i:
			var q: Vector3 = p.v[j]
			if absf(q.x) < 0.20 and q.y > high * 0.68 and q.z < z0 + 0.2: g = AABB(q, Vector3.ZERO) if first else g.expand(q); first = false
	if not first: out.glass_at = g; print("  mirror ", g)
	return out
# the rim is a loose piece, or several, as wide as it is long along its own slope: tried at every place where a driver could hold it
static func find(add: Array, z0: float, high: float, r_ := 0.18, least := 14.0) -> Array:
	var pts := PackedVector3Array()
	for p in add:
		var seen := {}
		for j: int in p.i:
			var q: Vector3 = p.v[j]
			if not seen.has(j) and q.x > -0.66 and q.x < -0.08 and q.y > high * 0.40 and q.y < high * 0.80 and q.z > z0 - 0.85 and q.z < z0 - 0.05: pts.append(q); seen[j] = true
	if pts.size() > 5000:
		var few := PackedVector3Array(); var s := pts.size() / 5000.0
		for i in 5000: few.append(pts[int(i * s)])
		pts = few
	var best := 0.0; var got := []; var lo := [Vector3(-0.37, high * 0.62, z0 - 0.42), 0.40, r_]
	for pass_ in 3:
		var step: float = [0.03, 0.012, 0.005][pass_]; var span: int = [5, 3, 3][pass_]; var c0: Vector3 = lo[0]; var t0: float = lo[1]; var r0: float = lo[2]; best = 0.0
		for ti in range(-2, 3):
			var t: float = t0 + ti * [0.10, 0.04, 0.015][pass_]; var inv := Basis(Vector3.RIGHT, -t).inverse()
			for xi in range(-2, 3) if pass_ == 0 else range(-span, span + 1):
				for yi in range(-span, span + 1):
					for zi in range(-span - (2 if pass_ == 0 else 0), span + (2 if pass_ == 0 else 0) + 1):
						var c := c0 + Vector3(xi, yi, zi) * step; var tol := step * 0.75; var ang := {}; var out_ := 0; var hits := 0; var big := r0 + tol + 0.02
						for q in pts:
							if absf(q.x - c.x) > big or absf(q.y - c.y) > big: continue
							var l := inv * (q - c)
							if absf(l.z) > 0.02 + tol: continue
							var d := Vector2(l.x, l.y).length()
							if absf(d - r0) < tol + 0.008: var k := int((atan2(l.y, l.x) + PI) * 24 / TAU); ang[k] = ang.get(k, 0) + 1; hits += 1
							elif d > r0 + tol + 0.012 and d < r0 + 0.06: out_ += 1
						var sc := ang.size() + minf(hits / 200.0, 3.0) - out_ / 60.0
						if sc > best: best = sc; got = [c, t, r0]
		if got.is_empty(): return []
		lo = got.duplicate()
	print("  wheel found, score ", snappedf(best, 0.1))
	return got if best > least else []
static func stuff(m: Material, o: Dictionary, tex: Callable) -> Material:   # as the file has it, pictures no bigger than needed
	var b := m as BaseMaterial3D
	if not b: return StandardMaterial3D.new()
	var s := StandardMaterial3D.new(); s.resource_name = b.resource_name; s.albedo_color = b.albedo_color; s.roughness = clampf(b.roughness, 0.25, 1.0); s.metallic = b.metallic; s.cull_mode = b.cull_mode; s.metallic_specular = 0.4
	if o.has("srgb"): s.albedo_color = s.albedo_color.srgb_to_linear()
	var dim := false
	for q in o.get("cols_in", {}):
		if rx(q).search(b.resource_name): s.albedo_color = o.cols_in[q][0]; s.roughness = o.cols_in[q][1]; s.metallic = o.cols_in[q][2]; dim = true
	if maxf(s.albedo_color.r, maxf(s.albedo_color.g, s.albedo_color.b)) < 0.02 and not b.albedo_texture: s.albedo_color = Color(0.022, 0.022, 0.024)   # pure black shows no shape at all
	if b.albedo_texture: s.albedo_texture = tex.call(b.albedo_texture, false, o.get("lim_in", 1024)); s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and s.albedo_color.a < 0.95 or (b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and b.albedo_texture): s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if b.albedo_texture else BaseMaterial3D.TRANSPARENCY_ALPHA
	if b.emission_enabled: s.emission_enabled = true; s.emission = b.emission; s.emission_energy_multiplier = 0.15 if dim else 0.6; s.emission_texture = tex.call(b.emission_texture, false, 512) if b.emission_texture else null
	return s
