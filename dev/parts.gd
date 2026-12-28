extends Node
# What a downloaded car file holds: every material with its colour, size and place. Args: folder names...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(1, a.size()):
		var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(a[0] + "/" + a[i] + ".glb", st); var n: Node3D = d.generate_scene(st); add_child(n); var by := {}
		for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in q.mesh.get_surface_count():
				var m := q.mesh.surface_get_material(s) as BaseMaterial3D; var k := m.resource_name if m else "none"; var ar := q.mesh.surface_get_arrays(s); var v: PackedVector3Array = ar[0]
				if not by.has(k): by[k] = [m, 0, AABB(q.global_transform * v[0], Vector3.ZERO)]
				by[k][1] += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] else v.size()) / 3
				for j in range(0, v.size(), 3): by[k][2] = (by[k][2] as AABB).expand(q.global_transform * v[j])
		print("=== ", a[i])
		for k in by:
			var m: BaseMaterial3D = by[k][0]; var b: AABB = by[k][2]
			print("%s|%s%s a%.2f|%d|(%s)+(%s)" % [k, m.albedo_color.to_html(false) if m else "", " tex" if m and m.albedo_texture else "", m.albedo_color.a if m and m.transparency else 1.0, by[k][1], ",".join([b.position.x, b.position.y, b.position.z].map(func(x): return String.num(x, 2))), ",".join([b.size.x, b.size.y, b.size.z].map(func(x): return String.num(x, 2)))])
		n.queue_free()
	get_tree().quit()
