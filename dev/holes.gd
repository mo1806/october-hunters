extends Node3D
# Along both monorail beams: is there really a drawn surface at every point? Also looks for broken numbers in every mesh of the world.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while not w.has_node("Mono"): await get_tree().process_frame
	var boxes := []; var big := []
	for n in w.get_children():
		if not n is MeshInstance3D: continue
		var b: AABB = n.get_aabb(); var g: AABB = n.global_transform * b
		if not b.position.is_finite() or not b.size.is_finite(): print("HOLE broken box ", n.name)
		if g.end.y > 11.0 and g.size.x > 60: big.append(n)
		for i in n.mesh.get_surface_count():
			var c: Vector3 = g.get_center()
			if g.end.y > 11.0 and g.position.y > 8.0 and g.size.x > 60: boxes.append([g, n.mesh.surface_get_array_len(i), n.visibility_range_begin, n.visibility_range_end, n.material_override.albedo_color if n.material_override is StandardMaterial3D else null, n.position])
	for n in w.get_children():
		if not n is MeshInstance3D: continue
		var a: Array = n.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] else PackedVector3Array(); var tt: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] else PackedFloat32Array(); var bad := [0, 0, 0, 0]
		for q in v: bad[0] += int(not q.is_finite())
		for q in nn: bad[1] += int(not q.is_finite() or q.length() < 0.5)
		for q in tt: bad[2] += int(not is_finite(q))
		if a[Mesh.ARRAY_INDEX]:
			var used := {}
			for x in a[Mesh.ARRAY_INDEX]: used[x] = true
			if used.size() < v.size(): print("HOLE lost %d of %d corners at %s" % [v.size() - used.size(), v.size(), n.position])
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size())); var g: AABB = n.global_transform * n.get_aabb(); var say := ""
		if g.end.y > 11.0 and g.position.y > 8.0:
			for t in range(0, ix.size() - 2, 3):
				if v[ix[t]].distance_to(v[ix[t + 1]]) > 200 or v[ix[t]].distance_to(v[ix[t + 2]]) > 200: bad[3] += 1; say = "%s %s %s" % [n.position + v[ix[t]], n.position + v[ix[t + 1]], n.position + v[ix[t + 2]]]
		if bad[0] + bad[1] + bad[2] + bad[3] > 0: print("HOLE %s verts %d broken places %d normals %d tangents %d long %d %s box %s" % [n.position, v.size(), bad[0], bad[1], bad[2], bad[3], say, g.size.round()])
	var W: Dictionary = w.W; var last := []
	for k in 4:
		var b: Array = W.beams[k]
		for i in b.size() - 1:
			var d := Vector2(b[i][0] - b[i + 1][0], b[i][2] - b[i + 1][2]).length()
			if d > 4 or d < 0.2: print("STEP beam %d at %d: %.2f m  %s" % [k, i, d, b[i]])
	get_tree().quit()
