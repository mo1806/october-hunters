extends SceneTree
# Triangles of every plant, near and far version.
func _init() -> void:
	var n := func(m) -> int:
		var t := 0
		for x in (m if m is Array else [m]):
			if x is Mesh: for i in x.get_surface_count(): t += (x.surface_get_array_index_len(i) if x.surface_get_array_index_len(i) else x.surface_get_array_len(i)) / 3
			elif x is SurfaceTool: t += n_(x.commit())
			else: print("  part ", x)
		return t
	print("palm ", n.call(Build.palm(3, 5.4)), " far ", n.call(Build.palm(3, 5.4, 3)))
	print("tree ", n.call(Build.tree(40, 2.2, Vector3(1.9, 1.6, 1.9), 13, 4200, 0.17)), " far ", n.call(Build.tree(40, 2.2, Vector3(1.9, 1.6, 1.9), 13, 420, 0.52)))
	print("ball ", n.call(Build.tree(60, 1.5, Vector3(1.0, 0.95, 1.0), 16, 3600, 0.10)), " far ", n.call(Build.tree(60, 1.5, Vector3(1.0, 0.95, 1.0), 16, 420, 0.30)), " bush ", n.call(Build.tree(70, 0.05, Vector3(0.6, 0.4, 0.6), 7, 800, 0.09)))
	print("palm last ", n.call(Build.palm(3, 5.4, 7)), " tree last ", n.call(Build.tree(40, 2.2, Vector3(1.9, 1.6, 1.9), 7, 110, 1.0)))
	quit()
func n_(m: Mesh) -> int:
	var t := 0
	for i in m.get_surface_count(): t += (m.surface_get_array_index_len(i) if m.surface_get_array_index_len(i) else m.surface_get_array_len(i)) / 3
	return t
