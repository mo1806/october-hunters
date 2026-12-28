extends SceneTree
# The parts of a finished car: number, name, colour and where it lies. Args: ids
func _init() -> void:
	for id in OS.get_cmdline_user_args():
		var n: Node = load("res://assets/cars/%s.scn" % id).instantiate(); var m: Mesh = n.get_node("Body").mesh; print("== ", id)
		for i in m.get_surface_count():
			var s := m.surface_get_material(i) as ShaderMaterial
			if not s: continue
			var c: Variant = s.get_shader_parameter("col"); var v: PackedVector3Array = m.surface_get_arrays(i)[0]; var b := AABB(v[0], Vector3.ZERO)
			for q in v: b = b.expand(q)
			print("SF %2d %-16s %-6s %s r%.2f m%.1f %s x %.2f y %.2f..%.2f z %.2f..%.2f n%d" % [i, m.surface_get_name(i).left(16), s.get_meta("kind", ""), c.to_html(false) if c is Color else "-", s.get_shader_parameter("rough") if c is Color else 0.0, s.get_shader_parameter("metal") if c is Color else 0.0, "T" if s.get_shader_parameter("alb") else " ", b.end.x, b.position.y, b.end.y, b.position.z, b.end.z, v.size()])
	quit()
