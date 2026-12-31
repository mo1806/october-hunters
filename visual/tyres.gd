extends RefCounted
# a tyre round a rim: from the bead over the side wall and the shoulder across the tread and back
static var mat: ShaderMaterial
static func rubber() -> ShaderMaterial:
	if not mat: mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/tyre_side.gdshader"); mat.set_shader_parameter("side", load("res://assets/tex/tyre_side.png")); mat.set_meta("kind", "tyre")
	return mat
static func tyre(R: float, cut: float, x0: float, x1: float, lip: float, side: float, N: int) -> Array:
	var h := R - cut; var bead := minf(lip, x1 - 0.003); var c := (x0 + x1) * 0.5; var half := (x1 - x0) * 0.5; var tread := half * 0.80
	var P := []   # x, radius, v
	var wall := [[bead - 0.012, cut - 0.006, 0.0], [bead - 0.001, cut - 0.0035, 0.02], [bead + 0.002, cut + h * 0.05, 0.08], [lerpf(bead, x1, 0.7), cut + h * 0.20, 0.22], [x1, cut + h * 0.42, 0.45], [x1 - 0.001, cut + h * 0.62, 0.65], [c + half * 0.965, cut + h * 0.80, 0.82], [c + half * 0.905, cut + h * 0.92, 0.94], [c + tread, R - h * 0.022, 1.0]]
	for q in wall: P.append(q)
	for k in 5: var u := k / 4.0; P.append([lerpf(c + tread, c - tread, u), R - h * 0.022 * pow(absf(u * 2.0 - 1.0), 3.0), 1.0 + lerpf(1.0, 0.0, u)])
	for k in range(wall.size() - 1, -1, -1): var q: Array = wall[k]; P.append([maxf(2.0 * c - q[0], x0), q[1], q[2]])
	var V := PackedVector3Array(); var NN := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array(); var n := P.size()
	var norm := []
	for k in n:
		var a: Array = P[k - 1] if k > 0 else P[k]; var b: Array = P[k + 1] if k < n - 1 else P[k]
		if k > 0 and P[k][2] == 1.0 and P[k - 1][2] == 2.0 or k > 0 and P[k][0] == P[k - 1][0]: a = P[maxi(k - 2, 0)]
		if k < n - 1 and P[k][0] == P[k + 1][0]: b = P[mini(k + 2, n - 1)]
		norm.append(Vector2(-(b[1] - a[1]), b[0] - a[0]).normalized() * -1.0)
	for i in N + 1:
		var an := TAU * i / N; var e := Vector3(0, cos(an), sin(an))
		for k in n: V.append(Vector3(P[k][0] * side, 0, 0) + e * P[k][1]); NN.append((Vector3(norm[k].x * side, 0, 0) + e * norm[k].y).normalized()); U.append(Vector2((-1.0 if side > 0 else 1.0) * i / N, P[k][2]))
	for i in N:
		for k in n - 1:
			if P[k][0] == P[k + 1][0] and P[k][1] == P[k + 1][1]: continue
			var a := i * n + k; var b := a + 1; var c2 := a + n; var d := c2 + 1
			I.append_array([a, b, d, a, d, c2] if side < 0 else [a, d, b, a, c2, d])
	var out := []; out.resize(Mesh.ARRAY_MAX); out[0] = V; out[1] = NN; out[Mesh.ARRAY_TEX_UV] = U; out[Mesh.ARRAY_INDEX] = I; return out
