extends Node
# The heaviest pictures and meshes in memory during a race, and what the visible things draw. Args as in weak.
func _process(_d: float) -> void:
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func _ready() -> void:
	seed(7); process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; Wallet.loaded = true
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.full = false; Prefs.d.quality = 0; Prefs.d.view = 0; Prefs.d.rivals = 5; Prefs.d.sky = 0; DisplayServer.window_set_size(Vector2i(1600, 720))
	while not m.race or m.race.clock < 7: await get_tree().process_frame
	get_tree().paused = true
	var dirs := {}; var big := []; var seen := {}; var todo := []
	for x in m.find_children("*", "", true, false):
		for pr in ["material_override", "material_overlay", "texture", "process_material", "environment"]:
			if pr in x and x.get(pr) is Resource: todo.append(x.get(pr))
		var me2: Mesh = x.mesh if x is MeshInstance3D else (x.multimesh.mesh if x is MultiMeshInstance3D and x.multimesh else null)
		if me2:
			for i in me2.get_surface_count(): todo.append(me2.surface_get_material(i))
			if x is MeshInstance3D:
				for i in x.get_surface_override_material_count(): todo.append(x.get_surface_override_material(i))
	while todo.size():
		var r = todo.pop_back()
		if r == null or seen.has(r): continue
		seen[r] = 1
		if r is Texture2D or r is TextureLayered:
			var im: int = r.get_format() if r.has_method("get_format") else -1; var ly: int = r.get_layers() if r is TextureLayered else 1
			var w: int = r.get_width(); var h: int = r.get_height()
			var bpp := 4.0 if im < 0 or im == Image.FORMAT_RGBA8 else (0.5 if im in [Image.FORMAT_DXT1, Image.FORMAT_RGTC_R, Image.FORMAT_ETC2_RGB8] else (1.0 if im >= Image.FORMAT_DXT1 else 3.0))
			var by := int(w * h * ly * bpp * 1.33); var k2: String = r.resource_path.get_base_dir() if r.resource_path != "" else "(made)"
			dirs[k2] = dirs.get(k2, 0) + by; big.append([by, "%s %dx%dx%d f%d" % [r.resource_path, w, h, ly, im]]); continue
		for pl in r.get_property_list():
			if pl.type == TYPE_OBJECT:
				var v = r.get(pl.name)
				if v is Resource and not v is Script: todo.append(v)
	var rows := dirs.keys(); rows.sort_custom(func(a, b): return dirs[a] > dirs[b])
	for k in rows.slice(0, 22): print("TEX %6.1f MB  %s" % [dirs[k] / 1e6, k])
	big.sort_custom(func(a, b): return a[0] > b[0])
	for b in big.slice(0, 14): print("BIG %6.1f MB  %s" % [b[0] / 1e6, b[1]])
	var cam := get_viewport().get_camera_3d(); var own := {}; var fr := cam.get_frustum()
	for x in m.find_children("*", "GeometryInstance3D", true, false):
		if not x.is_visible_in_tree() or not (x is MeshInstance3D or x is MultiMeshInstance3D): continue
		var d: float = cam.global_position.distance_to(x.global_transform * x.get_aabb().get_center())
		if x.visibility_range_end > 0 and d > x.visibility_range_end or x.visibility_range_begin > 0 and d < x.visibility_range_begin: continue
		var box: AABB = x.global_transform * x.get_aabb(); var out := false
		for p in fr: if p.distance_to(box.get_support(-p.normal)) > 0: out = true; break
		if out: continue
		var me: Mesh = x.mesh if x is MeshInstance3D else x.multimesh.mesh if x.multimesh else null
		if not me: continue
		var tri := 0
		for s in me.get_surface_count(): var n: int = me.surface_get_array_index_len(s) if me is ArrayMesh else 0; tri += (n if n else (me.surface_get_array_len(s) if me is ArrayMesh else 0)) / 3
		if x is MultiMeshInstance3D: tri *= x.multimesh.instance_count if x.multimesh.visible_instance_count < 0 else x.multimesh.visible_instance_count
		var path: Array = []; var q: Node = x
		while q and q != m and path.size() < 9: path.push_front(str(q.name).left(14)); q = q.get_parent()
		var k := "/".join(path.slice(0, 5)).replace("@", "")
		if k.begins_with("Corridor"):
			var mt: Material = x.material_override if x.material_override else me.surface_get_material(0); var z: Vector3 = me.get_aabb().size
			k = "%s %s mesh %.1fx%.1fx%.1f end %d %s" % [x.get_class().left(6), (mt.shader.resource_path.get_file() if mt is ShaderMaterial else (str(mt.albedo_texture.resource_path.get_file()) if mt is StandardMaterial3D and mt.albedo_texture else "plain")), z.x, z.y, z.z, x.visibility_range_end, me.resource_path.get_file()] if x is MultiMeshInstance3D else "%s %s end %d" % [x.get_class().left(6), (mt.shader.resource_path.get_file() if mt is ShaderMaterial else "plain"), x.visibility_range_end]
		if not own.has(k): own[k] = [0, 0, 0.0, 0]
		own[k][0] += tri; own[k][1] += 1; own[k][2] = maxf(own[k][2], d); own[k][3] += me.get_surface_count()
	var o := own.keys(); o.sort_custom(func(a, b): return own[a][0] > own[b][0])
	for k in o.slice(0, 45): print("SEEN %6dk full  x%-4d parts %-4d far %4.0f  %s" % [own[k][0] / 1000, own[k][1], own[k][3], own[k][2], k])
	get_tree().quit()
