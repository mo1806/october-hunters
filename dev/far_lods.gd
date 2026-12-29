extends SceneTree
# How many triangles the far shape of every traffic car keeps at each step of simplification. Run headless with --script.
func _init() -> void:
	for f in DirAccess.get_files_at("res://assets/light"):
		if not f.ends_with(".scn") or f.contains("_mid"): continue
		var n: Node = load("res://assets/light/" + f).instantiate(); var s := f.get_basename()
		for k in ["Far", "Body"]:
			var m: ArrayMesh = n.get_node(k).mesh
			for i in m.get_surface_count():
				var d := RenderingServer.mesh_get_surface(m.get_rid(), i); var w := 2 if d.vertex_count <= 65536 else 4
				s += "  %s%d %d [%s]" % [k, i, d.index_count / 3, " ".join(d.get("lods", []).map(func(l): return "%.3f:%d" % [l.edge_length, l.index_data.size() / w / 3]))]
		print(s); n.free()
	quit()
