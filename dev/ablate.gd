extends Node
# What each part of the picture costs: the race is frozen and parts are taken away one at a time. Args: --quality q
func fps(sec := 2.0) -> float:
	for i in 12: await get_tree().process_frame
	var t := Time.get_ticks_usec(); var f := Engine.get_frames_drawn()
	while Time.get_ticks_usec() - t < sec * 1e6: await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 1000.0 / (Engine.get_frames_drawn() - f)
func _ready() -> void:
	seed(7)
	process_mode = PROCESS_MODE_ALWAYS; var a := OS.get_cmdline_user_args(); var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.rivals = 5; Prefs.d.traffic = 1; Prefs.d.kind = 0; Prefs.d.sky = 0; Prefs.d.view = 0; Prefs.d.quality = int(a[a.find("--quality") + 1]) if a.has("--quality") else 1
	DisplayServer.window_set_size(Vector2i(1920, 1080)); while not m.show_car and not m.race: await get_tree().process_frame
	Prefs.apply(m.world, get_viewport()); if not m.race: m._go("solo", true)
	while not m.race or m.race.clock < 16: await get_tree().process_frame
	print("ABL running        %.1f ms" % await fps(3.0)); get_tree().paused = true; var full := await fps(3.0); print("ABL frozen         %.1f ms draws %d" % [full, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var w: Node3D = m.world; var kids := w.get_children(); var set_ := {}
	set_["people"] = kids.filter(func(n): return n.has_meta("folk"))
	set_["multimesh"] = kids.filter(func(n): return n is MultiMeshInstance3D and not n.has_meta("folk"))
	set_["meshes"] = kids.filter(func(n): return n is MeshInstance3D)
	set_["mono"] = kids.filter(func(n): return n is Mono)
	set_["traffic"] = [m.race.traffic]; set_["racers"] = m.race.racers.map(func(r): return r.car)
	for k in set_:
		var on: Array = set_[k].filter(func(n): return n.visible); for n in on: n.visible = false
		var t := await fps(); print("ABL without %-10s saves %.1f ms (%d nodes) draws %d" % [k, full - t, on.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]); for n in on: n.visible = true
	var re := Rear.now
	if re: var was = re.render_target_update_mode; re.set_process(false); re.render_target_update_mode = SubViewport.UPDATE_DISABLED; print("ABL without mirror     saves %.1f ms" % (full - await fps())); re.render_target_update_mode = was; re.set_process(true)
	for s in w.find_children("*", "DirectionalLight3D", true, false): s.shadow_enabled = false
	print("ABL without shadows    saves %.1f ms draws %d" % [full - await fps(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	for s in w.find_children("*", "DirectionalLight3D", true, false): s.shadow_enabled = true
	var vp := get_viewport(); var rid := vp.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); await fps(1.0); print("ABL card %.1f ms, processor %.1f ms for the main picture, setup %.1f" % [RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid), RenderingServer.get_frame_setup_time_cpu()])
	var sc := vp.scaling_3d_scale; vp.scaling_3d_scale = 0.35; print("ABL tiny picture       saves %.1f ms (scale was %.2f)" % [full - await fps(), sc]); vp.scaling_3d_scale = sc
	var env: Environment = w.get_children().filter(func(n): return n is WorldEnvironment)[0].environment
	for q in ["ssao_enabled", "glow_enabled", "ssil_enabled", "ssr_enabled", "volumetric_fog_enabled", "fog_enabled", "sdfgi_enabled"]:
		if env.get(q): env.set(q, false); print("ABL without %s saves %.1f ms" % [q, full - await fps()]); env.set(q, true)
	print("ABL taa %s msaa %s" % [vp.use_taa, vp.msaa_3d])
	m.ui.visible = false; print("ABL without hud        saves %.1f ms" % (full - await fps())); m.ui.visible = true
	get_viewport().disable_3d = true; print("ABL without 3D         saves %.1f ms" % (full - await fps())); get_viewport().disable_3d = false
	print("ABL frozen again   %.1f ms" % await fps()); get_tree().quit()
