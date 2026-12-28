extends Node
# Surfaces of a car's model close to its left door mirror, with their materials. Args: ids
func _ready() -> void:
	for id in OS.get_cmdline_user_args():
		var n: Node3D = Car.model(id, Color.RED, 0.0).node; add_child(n); var s := Car.seat_of(n, id)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for k in m.mesh.get_surface_count():
				var V: PackedVector3Array = m.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]; var c := 0
				for v in V: var p := n.global_transform.affine_inverse() * m.global_transform * v; c += int(p.x < -0.90 and p.y > s.y + 0.3 and p.y < s.y + 0.8 and p.z < s.z - 0.2 and p.z > s.z - 1.1)
				if c:
					var mt := m.get_active_material(k); var q := ""
					if mt is ShaderMaterial:
						q = mt.shader.resource_path.get_file() + " " + str(mt.get_meta("kind", ""))
						for u in mt.shader.get_shader_uniform_list(): var x = mt.get_shader_parameter(u.name); if x is float or x is Color or x is Vector3: q += " %s=%s" % [u.name, x]
					print("NR %s %s/%d %s: %d of %d  %s" % [id, m.name, k, mt.resource_name if mt else "-", c, V.size(), q.left(300)])
	get_tree().quit()
