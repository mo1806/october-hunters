extends Node
# What the still meshes are, by size and by draw range, before they are joined.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.gd").new() if not ResourceLoader.exists("res://world/corridor.tscn") else load("res://world/corridor.tscn").instantiate()
	add_child(w); await get_tree().process_frame
	var by := {}
	for n in w.get_children():
		if n is MeshInstance3D or n is MultiMeshInstance3D:
			var s: Vector3 = n.get_aabb().size; var a := [s.x, s.y, s.z]; a.sort(); var k := "%s end %d beg %d sh %d long<%d mid<%d" % [n.get_class().left(6), n.visibility_range_end, n.visibility_range_begin, n.cast_shadow, nearest_po2(int(ceil(a[2]))), nearest_po2(int(ceil(a[1])))]
			by[k] = by.get(k, 0) + 1
	var ks := by.keys(); ks.sort_custom(func(x, y): return by[x] > by[y])
	for k in ks.slice(0, 45): print("%5d  %s" % [by[k], k])
	get_tree().quit()
