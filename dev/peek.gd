extends Node
# What lies between the dashboard and the windscreen: triangles of a car's own model in that box, counted by surface. Args: ids
func _ready() -> void:
	for id in OS.get_cmdline_user_args():
		var n: Node3D = Car.model(id, Color.RED, 0.0).node; add_child(n); var s := Car.seat_of(n, id); print("PK ", id, " seat ", s)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for k in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(k); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c := 0; var b := AABB()
				for v in V:
					var p := n.global_transform.affine_inverse() * m.global_transform * v
					if p.z < s.z - 0.55 and p.z > s.z - 1.35 and p.y > s.y + 0.25 and p.y < s.y + 0.62 and absf(p.x) < 0.68:
						b = AABB(p, Vector3.ZERO) if c == 0 else b.expand(p); c += 1
				if c: var mt := m.get_active_material(k); print("PK  %s/%d %s: %d of %d  y %.2f..%.2f z %.2f..%.2f" % [m.name, k, mt.resource_name if mt else "-", c, V.size(), b.position.y - s.y, b.end.y - s.y, b.position.z - s.z, b.end.z - s.z])
	get_tree().quit()
