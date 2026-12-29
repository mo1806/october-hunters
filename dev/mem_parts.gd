extends Node
# Where the memory goes, without a window (headless keeps pictures and shapes in the same count): the world alone, then a race; then things are taken away one kind after another.
func mb() -> float: return OS.get_static_memory_usage() / 1e6
func say(what: String, was: float) -> float: var n := mb(); print("PART %-34s %+.0f MB  (now %.0f)" % [what, n - was, n]); return n
func _ready() -> void:
	seed(7); process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; Wallet.loaded = true; var a := OS.get_cmdline_user_args(); var g := int(a[a.find("--grade") + 1]) if a.has("--grade") else 0
	Prefs.set_grade(g); Prefs.d.traffic = 1; Prefs.d.rivals = 5; Prefs.d.sky = 0; var m := mb(); print("PART before anything ", roundi(m))
	var M: Node = load("res://ui/main.tscn").instantiate(); add_child(M); Prefs.set_grade(g); m = say("program and menu", m)
	while not M.world or not M.world.at_start(0): await get_tree().process_frame
	m = say("world and menu", m)
	while not M.race: await get_tree().process_frame
	m = say("race made", m); while M.race.clock < 1: await get_tree().process_frame
	m = say("race runs", m); get_tree().paused = true; M.world.set_process(false); var w: Node3D = M.world
	var by := {}; var had := {}; var pics := {}   # shapes and pictures of the world by kind of surface
	for x in w.find_children("*", "GeometryInstance3D", true, false):
		var me: Mesh = x.mesh if x is MeshInstance3D else x.multimesh.mesh if x is MultiMeshInstance3D and x.multimesh else null
		if not me: continue
		var mt: Material = x.material_override if x.material_override else me.surface_get_material(0); var k: String = mt.shader.resource_path.get_file() if mt is ShaderMaterial else "standard"
		if mt is ShaderMaterial: for u in mt.shader.get_shader_uniform_list(): var v: Variant = mt.get_shader_parameter(u.name); if v is Texture2D: pics[v] = 1
		if mt is BaseMaterial3D: for t in BaseMaterial3D.TEXTURE_MAX: if mt.get_texture(t): pics[mt.get_texture(t)] = 1
		if had.has(me): continue
		had[me] = 1; k = ("many " if x is MultiMeshInstance3D else "one ") + k; var o: Array = by.get_or_add(k, [0, 0, 0, 0])
		for i in me.get_surface_count():
			var d := RenderingServer.mesh_get_surface(me.get_rid(), i); var b := 0
			for q in ["vertex_data", "attribute_data", "index_data"]: b += (d.get(q, PackedByteArray()) as PackedByteArray).size()
			for l in d.get("lods", []): b += (l.index_data as PackedByteArray).size()
			o[0] += b; o[1] += 1; o[2] += int(d.vertex_count); o[3] += b if d.format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES else 0
	var ks := by.keys(); ks.sort_custom(func(p, q): return by[p][0] > by[q][0])
	for k in ks.slice(0, 16): print("SHAPE %-26s %.1f MB (%.1f packed)  %d surfaces %dk corners" % [k, by[k][0] / 1e6, by[k][3] / 1e6, by[k][1], by[k][2] / 1000])
	var ps := []; for t: Texture2D in pics: var im := t.get_image(); if im: ps.append([im.get_data_size() / 1e6, t.resource_path.get_file() if t.resource_path else t.get_class(), im.get_size(), im.get_format()])
	ps.sort_custom(func(p, q): return p[0] > q[0]); print("PICS %.0f MB in %d: " % [ps.reduce(func(o, p): return o + p[0], 0.0), ps.size()], ps.slice(0, 14))
	var c := {}
	for n in w.find_children("*", "", true, false): c[n.get_class()] = c.get(n.get_class(), 0) + 1
	print("PART world nodes ", c); print("PART pieces ", w.pieces.keys(), " making ", w.making != null)
	for k in w.pieces: var p: Node = w.pieces[k]; p.set("W", {}); p.set("P", {})
	await get_tree().process_frame; m = say("lists of the pieces", m)
	w.ROAD.clear(); m = say("road list", m)
	M.race.queue_free(); M.race = null; await get_tree().process_frame; await get_tree().process_frame; Npc.looks.clear(); m = say("race", m)
	for cl in ["CollisionShape3D", "Label3D", "MultiMeshInstance3D", "MeshInstance3D"]:
		for n in w.find_children("*", cl, true, false): if is_instance_valid(n): n.free()
		await get_tree().process_frame; m = say(cl, m)
	w.queue_free(); await get_tree().process_frame; await get_tree().process_frame; m = say("rest of the world", m)
	M.queue_free(); await get_tree().process_frame; await get_tree().process_frame; m = say("menu", m); print("PART done"); get_tree().quit()
