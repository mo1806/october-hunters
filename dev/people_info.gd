extends Node
func walk(n: Node, t: Transform3D, o: Array) -> void:
	var x := t * (n as Node3D).transform if n is Node3D else t
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i); o.append([n.name, m.resource_name if m else "-", x * (n.mesh.surface_get_aabb(i) if n.mesh.has_method("surface_get_aabb") else n.mesh.get_aabb()), n.mesh.surface_get_array_index_len(i) / 3])
	for c in n.get_children(): walk(c, x, o)
func _ready() -> void:
	for id in Garage.SPECS:
		var c: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); var b: MeshInstance3D = c.get_node("Body"); print("== ", id, " ", c.get_meta("size"))
		for i in b.mesh.get_surface_count():
			var a: Array = b.mesh.surface_get_arrays(i); var v: PackedVector3Array = a[0]; var bb := AABB(v[0], Vector3.ZERO)
			for p in v: bb = bb.expand(p)
			var m: ShaderMaterial = b.mesh.surface_get_material(i); print("  %-34s %s tris %d  x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f %s tex %s" % [(m.resource_name + " " + b.mesh.surface_get_name(i)).left(34), m.get_meta("kind", "-"), (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else v.size()) / 3, bb.position.x, bb.end.x, bb.position.y, bb.end.y, bb.position.z, bb.end.z, m.get_shader_parameter("col"), m.get_shader_parameter("alb") != null])
	get_tree().quit()
