extends RefCounted
# What comes off a car in a crash: a bumper first hangs, then falls on the road; a mirror breaks away when the side is scraped.
# The body stays one mesh. The shader (shaders/car_common.gdshaderinc) leaves out the lost part, and the piece on the road is the same
# mesh with everything else left out. Where the parts begin is measured per car by dev/mirror_cut.gd.
static var table := {}
static var plain := RenderingServer.get_current_rendering_method() == "mobile"   # phones keep the short paint program (shaders/car_common.gdshaderinc), which cannot leave parts out: there nothing comes off
static func of(id: String) -> Dictionary:
	if plain: return {}
	if table.is_empty(): table = JSON.parse_string(FileAccess.get_file_as_string("res://data/parts.json"))
	return table.get(id, {})
static func fit(c: Car) -> void:   # tells the shader where the parts are, once
	var q := of(c.id)
	if q.is_empty(): return
	var m: Array = q.get("mirror", [9.0, 0.0, 0.0, 9.0])
	for a in c.mats: a.set_shader_parameter("parts_at", Vector4(q.front, q.back, q.top, m[0])); a.set_shader_parameter("parts_m", Vector4(m[1], m[2], m[3], 0))
# after every blow: how much has each end taken
static func judge(c: Car) -> void:
	var q := of(c.id)
	if q.is_empty(): return
	var sum := [0.0, 0.0]; var side := [0.0, 0.0]; var now := c.lost
	for d in c.dents:
		var at: Vector3 = d[0]; var deep: float = (d[2] as Vector3).length()
		if absf(at.z) > c.size.z * 0.36: var e := 0 if at.z < 0 else 1; sum[e] += deep; side[e] += at.x * deep
		if q.has("mirror") and absf(at.x) > c.size.x * 0.34 and absf(at.z - (q.mirror[1] + q.mirror[2]) * 0.5) < 0.95 and absf((d[2] as Vector3).x) > 0.085: now[2 if at.x < 0 else 3] = 2.0
	for e in 2:
		if now[e] < 1.5: now[e] = 2.0 if sum[e] > 0.46 else clampf((sum[e] - 0.13) / 0.28, 0.0, 1.0)
	for k in 4:
		if now[k] > 1.5 and c.lost[k] < 1.5: _drop(c, q, k)
	c.lost = now; tell(c, Vector2(signf(side[0]) if side[0] else 1.0, signf(side[1]) if side[1] else 1.0))
static func tell(c: Car, side := Vector2.ONE) -> void:
	for a in c.mats: a.set_shader_parameter("parts_lost", c.lost); a.set_shader_parameter("parts_sag", side)
	for e in 2:
		var p := c.body.get_node_or_null("Plate%d" % e) as Node3D
		if p and p.position.y < of(c.id).get("top", 0.0) + 0.05: p.visible = c.lost[e] < 0.5
		var b := c.body.get_node_or_null("Beam%d" % e) as Node3D
		if b: b.visible = c.lost[e] > 1.5
		elif c.lost[e] > 1.5: _beam(c, e)
static func _beam(c: Car, e: int) -> void:   # what stands behind a bumper: the steel beam, the radiator, dark
	var q := of(c.id); var s := -1.0 if e == 0 else 1.0; var z: float = (q.front if e == 0 else q.back) - 0.02; var n := Node3D.new(); n.name = "Beam%d" % e; c.body.add_child(n); var w := c.size.x * 0.68; var mid := (q.top as float) * 0.72
	for k in [[Vector3(w, q.top - 0.20, 0.05), Vector3(0, q.top * 0.5 + 0.10, z), Color(0.012, 0.012, 0.014), 0.95, 0.0], [Vector3(w * 0.96, 0.10, 0.07), Vector3(0, mid, z + 0.12), Color(0.20, 0.21, 0.22), 0.45, 0.8], [Vector3(w * 0.52, 0.24, 0.04), Vector3(0, mid - 0.13, z + 0.05), Color(0.055, 0.058, 0.062), 0.6, 0.5], [Vector3(0.07, 0.08, 0.16), Vector3(w * 0.36, mid, z + 0.04), Color(0.13, 0.13, 0.14), 0.5, 0.7], [Vector3(0.07, 0.08, 0.16), Vector3(-w * 0.36, mid, z + 0.04), Color(0.13, 0.13, 0.14), 0.5, 0.7]]:
		var b := BoxMesh.new(); b.size = k[0]; b.material = Build.flat(k[2], k[3], k[4]); var m := MeshInstance3D.new(); m.mesh = b; m.position = Vector3(k[1].x, k[1].y, k[1].z * s); m.visibility_range_end = 40.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.add_child(m)
static var fallen: Array = []
static func _drop(c: Car, q: Dictionary, k: int) -> void:
	if not c.is_inside_tree() or c.get_parent() == null: return
	var hz := c.size.z * 0.5; var o: Vector3; var z: Vector3
	if k < 2: o = Vector3(0, q.top * 0.62, (-(q.front + hz) if k == 0 else q.back + hz) * 0.5); z = Vector3(c.size.x * 0.82, q.top * 0.6, 0.30)
	else: var m: Array = q.mirror; o = Vector3((m[0] + 0.09) * (-1 if k == 2 else 1), m[3] + 0.09, (m[1] + m[2]) * 0.5); z = Vector3(0.18, 0.14, 0.14)
	var b := RigidBody3D.new(); b.mass = 7.0 if k < 2 else 1.0; b.collision_layer = 0; b.collision_mask = 1; b.continuous_cd = true; b.angular_damp = 0.6; var h := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = z; h.shape = x; b.add_child(h)
	var src := c.body.get_node_or_null("Body") as MeshInstance3D
	if not src: b.free(); return
	var m := MeshInstance3D.new(); m.mesh = src.mesh; m.transform = Transform3D(src.transform.basis, src.transform.origin - o); m.visibility_range_end = 70.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; b.add_child(m)
	for i in src.mesh.get_surface_count():
		var a := src.get_active_material(i)
		if a is ShaderMaterial: a = a.duplicate(); a.set_shader_parameter("parts_only", k + 1); a.set_shader_parameter("parts_lost", Vector4.ZERO); a.set_shader_parameter("light", 0.0)
		m.set_surface_override_material(i, a)
	c.get_parent().add_child(b); b.global_transform = c.global_transform * Transform3D(Basis.IDENTITY, o); b.reset_physics_interpolation()
	b.linear_velocity = c.linear_velocity * 0.72 + Vector3(randf_range(-1, 1), randf_range(1.5, 3.0), randf_range(-1, 1)) + c.global_basis.x * (0.0 if k < 2 else (-2.5 if k == 2 else 2.5)); b.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-4, 4))
	fallen = fallen.filter(func(n): return is_instance_valid(n)); fallen.append(b)
	if fallen.size() > 6: fallen.pop_front().queue_free()   # each one is drawn with the whole car's points
	b.get_tree().create_timer(9.0, false).timeout.connect(func(): if is_instance_valid(b): b.queue_free())
