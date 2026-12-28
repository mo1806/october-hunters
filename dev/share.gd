extends Node
# What each part of a running race costs. Each part is switched off and on again several times in turn, so other programs on the computer do not
# change the answer. Args: --stage n --from m [--sec s]
func ms(sec: float) -> float:
	for i in 4: await get_tree().process_frame
	var t := Time.get_ticks_usec(); var f := 0
	while Time.get_ticks_usec() - t < sec * 1e6: await get_tree().process_frame; f += 1
	return (Time.get_ticks_usec() - t) / 1000.0 / f
func _ready() -> void:
	seed(7); process_mode = PROCESS_MODE_ALWAYS; var a := OS.get_cmdline_user_args(); var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.save_off = true
	for q in [["full", false], ["vsync", false], ["rivals", 5], ["traffic", 1], ["kind", 0], ["sky", 0], ["view", 0], ["quality", 1]]: Prefs.d[q[0]] = q[1]
	DisplayServer.window_set_size(Vector2i(1920, 1080)); while not m.show_car and not m.race: await get_tree().process_frame
	Prefs.apply(m.world, get_viewport()); if not m.race: m._go("solo", true)
	while not m.race or m.race.clock < 9: await get_tree().process_frame
	var w: Node3D = m.world; var r: Race = m.race; var vp := get_viewport(); var rid := vp.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true)
	var run := await ms(3.0); print("SHARE running %.1f ms  physics %.1f process %.1f  card %.1f draw %.1f setup %.1f  draws %d nodes %d active %d" % [run, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid), RenderingServer.get_frame_setup_time_cpu(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
	get_tree().paused = true; print("SHARE frozen %.1f ms" % await ms(2.0))
	var show_ := func(l: Array) -> Callable: var on := l.filter(func(n): return is_instance_valid(n) and n.visible); return func(v: bool): for n in on: if is_instance_valid(n): n.visible = v
	var parts: Array = w.parts(); var env: Environment = parts.filter(func(n): return n is WorldEnvironment)[0].environment; var sun: Array = w.find_children("*", "DirectionalLight3D", true, false); var re := Rear.now; var was: int = re.render_target_update_mode if re else 0; var sc := vp.scaling_3d_scale
	var T := {"pieces": show_.call(w.pieces.values()), "piece multimesh": show_.call(parts.filter(func(n): return n is MultiMeshInstance3D and not n.has_meta("folk"))), "piece meshes": show_.call(parts.filter(func(n): return n is MeshInstance3D)), "words": show_.call(parts.filter(func(n): return n is Label3D)), "walkers": show_.call(parts.filter(func(n): return n.has_meta("folk"))),
		"trains": show_.call([w.mono]), "traffic": show_.call([r.traffic]), "racers": show_.call(r.racers.map(func(q): return q.car)), "hud": show_.call([m.ui] + r.huds.values()),
		"shadows": func(v: bool): for s in sun: s.shadow_enabled = v, "mirror": func(v: bool): if re: re.render_target_update_mode = was if v else SubViewport.UPDATE_DISABLED, "small picture": func(v: bool): vp.scaling_3d_scale = sc if v else 0.3,
		"ssao": func(v: bool): env.ssao_enabled = v, "3d all": func(v: bool): vp.disable_3d = not v, "crash shapes": func(v: bool): PhysicsServer3D.set_active(v)}
	if not env.ssao_enabled: T.erase("ssao")
	if a.has("--tris"):   # counts only: triangles and draws that go with each part, the same whatever else the computer does
		var cnt := func() -> Array:
			for i in 4: await get_tree().process_frame
			return [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
		var full: Array = await cnt.call(); print("TRIS all %.2fM draws %d" % full)
		for k in T:
			if k in ["small picture", "crash shapes"]: continue
			T[k].call(false); var x: Array = await cnt.call(); T[k].call(true); print("TRIS %-16s %6.2fM draws %d" % [k, full[0] - x[0], full[1] - x[1]])
		var kinds := {}
		for n in parts:
			if n is GeometryInstance3D and n.visible and not n is Label3D:
				var mesh: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else (n.mesh if n is MeshInstance3D else null)
				if not mesh or mesh.get_surface_count() == 0: continue
				var mat: Material = n.material_override if n.material_override else mesh.surface_get_material(0); var key := "%s %s %s" % ["many" if n is MultiMeshInstance3D else "one", mat.shader.resource_path.get_file() if mat is ShaderMaterial and mat.shader else (mat.albedo_texture.resource_path.get_file() if mat is BaseMaterial3D and mat.albedo_texture else "plain"), str(mesh.resource_name if mesh.resource_name else mesh.resource_path.get_file()) if n is MultiMeshInstance3D else ""]
				kinds.get_or_add(key, []).append(n)
		var res := []
		for k in kinds:
			for n in kinds[k]: n.visible = false
			var x: Array = await cnt.call(); res.append([full[0] - x[0], full[1] - x[1], kinds[k].size(), k])
			for n in kinds[k]: n.visible = true
		res.sort_custom(func(p, q): return p[0] > q[0])
		for q in res.slice(0, 26): print("TRIS   %6.2fM draws %4d nodes %5d  %s" % q)
		get_tree().quit(); return
	for k in T:
		var sum := 0.0; var on := 0.0
		for i in 2: T[k].call(false); var x := await ms(0.35); T[k].call(true); var y := await ms(0.35); sum += y - x; on += y
		print("SHARE %-16s %5.1f of %.1f ms" % [k, sum / 2, on / 2])
	get_tree().quit()
