extends RefCounted
# Brake discs for the cars whose own model has none. How far out they stand, as a share of the wheel's width:
# always behind the spokes. Cars with their own discs, or with closed wheels, are not in the list.
const AT := {"aveo": 0.20, "carens": 0.22, "cerato": 0.20, "duster": 0.18, "elantra": 0.18, "evo9": 0.20, "fortuner": 0.20, "gclass": 0.20, "lc200": 0.22, "p3008": 0.05, "p930": 0.02, "punto": -0.02, "sentra": 0.20, "sportage": 0.22, "swift": 0.08, "sunny17": 0.16, "xlv": 0.18}
const SPORT := ["evo9", "p930"]
static var pads := {}
static func fit(n: Node3D, id := "") -> void:
	if not AT.has(id): return
	var wheels: Array = n.get_meta("wheels")
	for i in 4:
		var w := n.get_node_or_null(["FL", "FR", "RL", "RR"][i]) as MeshInstance3D
		if not w: continue
		var r: float = wheels[i][1] * (0.53 if i < 2 else 0.48); var side := signf(w.position.x); var x: float = w.get_aabb().size.x * side * AT[id]
		var shape := CylinderMesh.new(); shape.top_radius = r; shape.bottom_radius = r; shape.height = 0.019; shape.radial_segments = 36; shape.rings = 0
		var mat := ShaderMaterial.new(); mat.shader = preload("res://visual/disc.gdshader"); mat.set_shader_parameter("radius", r)
		var disc := Build.add(w, shape, mat, Vector3(x, 0, 0)); disc.name = "Rotor"; disc.rotation.z = PI * 0.5; disc.visibility_range_end = 25; disc.cast_shadow = 0
		var mount := Node3D.new(); w.add_child(mount); mount.name = "Carrier"
		var pad := MeshInstance3D.new(); pad.mesh = _pad(r, id in SPORT); pad.position.x = x - side * 0.012; mount.add_child(pad); pad.visibility_range_end = 25; pad.cast_shadow = 0
# a caliper: a piece of ring that holds the edge of the disc, with rounded shoulders
static func _pad(r: float, sport: bool) -> ArrayMesh:
	var key := "%.3f%s" % [r, sport]
	if pads.has(key): return pads[key]
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var prof := [Vector2(-0.026, 0.70), Vector2(0.018, 0.70), Vector2(0.026, 0.75), Vector2(0.026, 0.96), Vector2(0.016, 1.04), Vector2(-0.016, 1.04), Vector2(-0.026, 0.96)]; var N := 10; var half := 0.50 if sport else 0.40
	var at := func(p: Vector2, j: int) -> Vector3:
		var a := lerpf(-half, half, float(j) / N) + 0.15; var end := 1.0 - 0.07 * float(j == 0 or j == N); var q := lerpf(0.86, p.y, end) * r; return Vector3(p.x * end, sin(a) * q, cos(a) * q)
	for j in N:
		for k in prof.size():
			var a: Vector2 = prof[k]; var b: Vector2 = prof[(k + 1) % prof.size()]
			for v in [at.call(a, j), at.call(b, j), at.call(b, j + 1), at.call(a, j), at.call(b, j + 1), at.call(a, j + 1)]: t.set_smooth_group(-1); t.add_vertex(v)
	for j in [0, N]:
		for k in range(1, prof.size() - 1):
			for v in [prof[0], prof[k], prof[k + 1]]: t.set_smooth_group(-1); t.add_vertex(at.call(v, j))
	t.generate_normals(); var m := t.commit(); var c := Build.flat(Color("a01a12") if sport else Color(0.20, 0.205, 0.215), 0.42, 0.35); c.cull_mode = BaseMaterial3D.CULL_DISABLED; m.surface_set_material(0, c); pads[key] = m; return m
