extends Node
# Which things of the road take the most draw calls and time: hides each kind in turn while the race stands still.
func ms(n := 24) -> float:
	for i in 5: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func dr() -> int: return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = OS.get_cmdline_user_args().has("--full"); Prefs.d.vsync = false; Prefs.d.quality = 1; Prefs.d.view = 0; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	if not Prefs.d.full: DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	get_tree().paused = true; print("window %s mode %d frozen %.1f ms draws %d prims %.1fM" % [DisplayServer.window_get_size(), DisplayServer.window_get_mode(), await ms(60), dr(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	if Prefs.d.full: get_tree().quit(); return
	if OS.get_cmdline_user_args().has("--mats"):
		var mt := {}
		for c: MeshInstance3D in m.world.find_children("*", "MeshInstance3D", true, false):
			if not c.visible or c.visibility_range_end > 0: continue
			for i in c.mesh.get_surface_count():
				var a := c.get_active_material(i); var k2 := "none"
				if a is ShaderMaterial: k2 = a.shader.resource_path.get_file()
				elif a: k2 = "std tex%d tr%d cull%d em%d" % [int(a.albedo_texture != null), a.transparency, a.cull_mode, int(a.emission_enabled)]
				k2 += " over%d child%d par %s fmt%d" % [int(c.material_override != null), int(c.get_child_count() > 0), c.get_parent().name.left(12) if c.get_parent() != m.world else "world", int(c.get_aabb().size.x > 400 or c.get_aabb().size.z > 400)]
				if not mt.has(k2): mt[k2] = [0, {}]
				mt[k2][0] += 1; mt[k2][1][a] = 1
		var o2 := []
		for k2 in mt: o2.append([mt[k2][0], mt[k2][1].size(), k2])
		o2.sort_custom(func(x, y): return x[0] > y[0])
		for q in o2.slice(0, 30): print("draws of ", q)
		get_tree().quit(); return
	var g := {}
	for c: GeometryInstance3D in m.world.find_children("*", "GeometryInstance3D", true, false):
		if not c.visible: continue
		var k: String = c.get_class(); var mesh: Mesh = c.mesh if c is MeshInstance3D else c.multimesh.mesh if c is MultiMeshInstance3D and c.multimesh else null
		if mesh: k = ("MM " if c is MultiMeshInstance3D else "M ") + (mesh.resource_path.get_file() + "|" + mesh.resource_name if c is MultiMeshInstance3D else "%.0f-%.0f" % [c.visibility_range_begin, c.visibility_range_end]) + " f%d" % (mesh.get_faces().size() / 3 if c is MultiMeshInstance3D else 0) + " r%.0f sh%d" % [c.visibility_range_end, c.cast_shadow]
		if not g.has(k): g[k] = []
		g[k].append(c)
	var out := []
	for k in g:
		if g[k].size() < 8: continue
		var d0 := dr(); var p0 := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		for c in g[k]: c.visible = false
		for i in 4: await get_tree().process_frame
		out.append([d0 - dr(), k, g[k].size(), (p0 - Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1e6])
		for c in g[k]: c.visible = true
		for i in 4: await get_tree().process_frame
	out.sort_custom(func(a, b): return a[0] > b[0])
	for q in out.slice(0, 40): print("draws %4d  prims %.2fM  nodes %4d  %s" % [q[0], q[3], q[2], q[1]])
	get_tree().quit()
