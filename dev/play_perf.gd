extends Node
# What costs time while racing: freezes the race, then turns things off one by one.
var vp: RID
var plain := false
func ms(n := 22) -> Array:
	for i in 8: await get_tree().process_frame
	var a := Time.get_ticks_usec(); var c := 0.0; var g := 0.0
	for i in n:
		await get_tree().process_frame
		if plain: continue
		c += RenderingServer.viewport_get_measured_render_time_cpu(vp); g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	return [(Time.get_ticks_usec() - a) / 1000.0 / n, c / n, g / n]
func say(t: String, a: Array) -> void: print("%-26s frame %.1f  render cpu %.1f  gpu %.1f  draws %d" % [t, a[0], a[1], a[2], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.d.full = false; Prefs.d.vsync = false; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080)); vp = get_viewport().get_viewport_rid(); plain = OS.get_cmdline_user_args().has("--plain"); RenderingServer.viewport_set_measure_render_time(vp, not plain)
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	say("racing", await ms()); say("racing 2", await ms(60)); print("script %.1f physics %.1f" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000]); get_tree().paused = true; say("frozen", await ms())
	if plain: get_viewport().get_texture().get_image().save_png("user://look_sep.png"); get_tree().quit(); return
	if OS.get_cmdline_user_args().has("--quick"):
		var v := get_viewport(); var su: DirectionalLight3D; var en: Environment
		for n in m.world.get_children():
			if n is DirectionalLight3D: su = n
			if n is WorldEnvironment: en = n.environment
		var shot := func(t: String) -> void: get_viewport().get_texture().get_image().save_png("user://look_q_%s.png" % t)
		shot.call("fsr2"); v.scaling_3d_scale = 0.59; say("fsr2 0.59", await ms()); shot.call("fsr2b")
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; v.use_taa = true; v.scaling_3d_scale = 0.67; say("fsr1+taa 0.67", await ms()); shot.call("fsr1"); v.scaling_3d_scale = 0.77; say("fsr1+taa 0.77", await ms()); shot.call("fsr1b")
		v.use_taa = false; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; say("fsr1+smaa 0.77", await ms()); v.use_taa = true; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		su.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; say("+ 2 splits", await ms()); en.ssr_enabled = false; say("+ no ssr", await ms()); en.ssao_enabled = false; say("+ no ssao", await ms()); en.glow_enabled = false; say("+ no glow", await ms()); v.scaling_3d_scale = 0.4; say("+ 0.4", await ms())
		get_tree().quit(); return
	var r: Race = m.race; var w: Node3D = m.world
	if OS.get_cmdline_user_args().has("--mix"):
		var v := get_viewport(); var pr := func() -> String: return "  prims %.1fM" % (Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6)
		print(pr.call()); v.mesh_lod_threshold = 4; say("lod 4", await ms()); print(pr.call()); v.mesh_lod_threshold = 1.2
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; say("bilinear same scale", await ms()); v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		for c in w.get_children():
			if c.name.begins_with("_") or c.get_child_count() > 0 or c is MeshInstance3D and (c as MeshInstance3D).get_aabb().size.length() > 300: pass
		var g := {}
		for c in w.find_children("*", "GeometryInstance3D", true, false):
			if not c.visible: continue
			var key := c.get_class(); var mesh: Mesh = c.mesh if c is MeshInstance3D else c.multimesh.mesh if c is MultiMeshInstance3D and c.multimesh else null
			if mesh: key += " " + (mesh.resource_path.get_file() if mesh.resource_path else mesh.resource_name) + " f%d" % (mesh.get_faces().size() / 3)
			if not g.has(key): g[key] = []
			g[key].append(c)
		var list := []
		for k in g: list.append([g[k].size() * (int(k.get_slice(" f", 1)) if " f" in k else 1), k])
		list.sort_custom(func(a, b): return a[0] > b[0])
		for q in list.slice(0, 14):
			for n in g[q[1]]: n.visible = false
			for i in 3: await get_tree().process_frame
			print("%-60s x%d %s" % [q[1].left(60), g[q[1]].size(), pr.call()])
			for n in g[q[1]]: n.visible = true
		get_tree().quit(); return
	for t in [["hud off", r.huds.values()], ["racers off", r.racers.map(func(q): return q.car)], ["traffic off", [r.traffic]], ["boxes off", [r.items]]]:
		for n in t[1]: n.visible = false
		say(t[0], await ms())
		for n in t[1]: n.visible = true
	var e: Environment; var sun: DirectionalLight3D
	for n in w.get_children():
		if n is WorldEnvironment: e = n.environment
		if n is DirectionalLight3D: sun = n
	for p in ["ssr_enabled", "ssao_enabled", "glow_enabled", "fog_enabled"]: e.set(p, false); say(p + " off", await ms()); e.set(p, true)
	sun.shadow_enabled = false; say("shadows off", await ms()); sun.shadow_enabled = true
	get_viewport().scaling_3d_scale = 0.5; say("half size", await ms()); get_viewport().scaling_3d_scale = 0.67
	for t in ["MultiMeshInstance3D", "Label3D", "MeshInstance3D"]:
		var a := w.find_children("*", t, false, false); var on := []
		for n in a:
			if n.visible: on.append(n); n.visible = false
		say("%s x%d off" % [t, on.size()], await ms())
		for n in on: n.visible = true
	get_tree().quit()
