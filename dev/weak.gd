extends Node
# What a weak phone or a computer without a card has to carry: card time, processor time, draw calls, triangles, memory; then the same with one thing taken away at a time.
# Args: --q 0|1|2, --phone, --parts; the renderer comes from --rendering-method.
var v: Viewport
func look(n := 60) -> Array:   # [card ms, drawing on the processor ms, draws, triangles]
	for i in 8: await get_tree().process_frame
	var g := []; var c := []
	for i in n:
		await get_tree().process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())); c.append(RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu())
	g.sort(); c.sort(); return [g[n / 2], c[n / 2], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
func _process(_d: float) -> void:
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func _ready() -> void:
	seed(7); process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; Wallet.loaded = true; var a := OS.get_cmdline_user_args(); var q := int(a[a.find("--q") + 1]) if a.has("--q") else 0
	var grade := int(a[a.find("--grade") + 1]) if a.has("--grade") else q + 1; var t_ := Time.get_ticks_msec()   # --grade 0..4: one of the five levels
	if a.has("--grade"): Prefs.set_grade(grade); q = Prefs.d.quality
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); v = get_viewport()
	for k in {"full": false, "vsync": false, "quality": q, "rivals": 5, "traffic": 1, "view": int(a[a.find("--view") + 1]) if a.has("--view") else 0, "steady": false, "sky": 0}: Prefs.d[k] = {"full": false, "vsync": false, "quality": q, "rivals": 5, "traffic": 1, "view": int(a[a.find("--view") + 1]) if a.has("--view") else 0, "steady": false, "sky": int(a[a.find("--sky") + 1]) if a.has("--sky") else 0}[k]
	DisplayServer.window_set_size(Vector2i(1600, 720) if a.has("--phone") else Vector2i(1366, 768))
	while not m.race: await get_tree().process_frame
	var t_race := Time.get_ticks_msec()
	while m.race.clock < 7: await get_tree().process_frame
	Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	var t0 := Time.get_ticks_usec(); var pr := 0.0; var ph := 0.0; var n := 150
	for i in n: await get_tree().process_frame; pr += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("WEAK q ", q, " ", RenderingServer.get_current_rendering_method(), " picture ", v.get_visible_rect().size, " x ", v.scaling_3d_scale, " traffic ", m.race.traffic.get_child_count(), " frame ms %.1f  scripts %.1f  physics %.1f" % [(Time.get_ticks_usec() - t0) / 1000.0 / n, pr / n * 1000, ph / n * 1000])
	print("MEM textures %.0f MB  buffers %.0f MB  nodes %d" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var rss := []; OS.execute("ps", ["-o", "rss=", "-p", str(OS.get_process_id())], rss); var vid := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6
	print("SUM grade %d  own now %.0f MB  own top %.0f MB  video %.0f MB  own+video %.0f MB  resident %.0f MB  start to race %.1f s  kinds %d" % [grade, OS.get_static_memory_usage() / 1e6, OS.get_static_memory_peak_usage() / 1e6, vid, OS.get_static_memory_usage() / 1e6 + vid, float(rss[0].strip_edges()) / 1000.0, (t_race - t_) / 1000.0, m.race.traffic.cars.map(func(n): return n.kind).reduce(func(o, k): o[k] = 1; return o, {}).size()])
	get_tree().paused = true; var b := await look(); print("BASE card %.2f  processor %.2f  draws %d  triangles %dk" % [b[0], b[1], b[2], b[3] / 1000])
	v.get_texture().get_image().save_jpg("user://weak_%s_%d%s.jpg" % [RenderingServer.get_current_rendering_method(), grade - 1, a[a.find("--tag") + 1] if a.has("--tag") else ""], 0.92)
	if a.has("--ab"):   # new things of the picture, off and on in turn on the same frozen moment: card ms with, without
		var under: ShaderMaterial = Car.PLATES.under.material; var U: Array = m.find_children("Under*", "MeshInstance3D", true, false); var T := {"painted shadows": func(on: bool): if SunShade.mat: SunShade.mat.set_shader_parameter("on", float(on)),
			"shade of cars": func(on: bool): for x in U: x.visible = on, "people": func(on: bool): for x in m.world.parts(): if x.has_meta("folk"): x.visible = on}
		for k in T:
			var on := []; var off := []
			for i in 4: T[k].call(false); off.append((await look(20))[0]); T[k].call(true); on.append((await look(20))[0])
			on.sort(); off.sort(); print("WEAK_AB %-16s with %.2f without %.2f" % [k, (on[1] + on[2]) / 2, (off[1] + off[2]) / 2])
	if a.has("--spots"):   # the same places of the road whatever the cars did: to lay an old and a new version side by side
		var fix := Camera3D.new(); fix.far = 4000; fix.fov = 70; m.race.add_child(fix); var was_ := v.get_camera_3d(); fix.current = true
		for d in [20.0, 38.0, 56.0]:
			fix.global_transform = m.race.lane.frame(6200.0 + d, 0.0).translated_local(Vector3(0, 3.0, 0)); await look(12); v.get_texture().get_image().save_jpg("user://spot_%d.jpg" % d, 0.9)
		was_.current = true; fix.queue_free()
	if a.has("--lamps"):   # every light that is on right now
		var c3 := v.get_camera_3d(); var by := {}
		for x in m.find_children("*", "Light3D", true, false):
			if not x.is_visible_in_tree() or x is DirectionalLight3D: continue
			var k := "%s %s energy %.2f mask %d shadow %s" % [x.get_class(), str(m.get_path_to(x)).left(70) if x.global_position.distance_to(c3.global_position) < 60 else "far " + str(x.name).rstrip("0123456789").left(20), x.light_energy, x.light_cull_mask, x.shadow_enabled]; by[k] = by.get(k, 0) + 1
		for k in by: print("LAMP x", by[k], " ", k)
	if not a.has("--parts"): get_tree().quit(); return
	var say := func(what: String) -> void: var z := await look(30); print("  without %-22s card %+.2f  processor %+.2f  draws %+d  triangles %+dk" % [what, z[0] - b[0], z[1] - b[1], z[2] - b[2], (z[3] - b[3]) / 1000])
	if a.has("--air"):   # what the air costs: sky, haze, glow, soft edges
		var we: WorldEnvironment = m.world.find_children("*", "WorldEnvironment", true, false)[0]; var e := we.environment; print("AIR fog ", e.fog_enabled, " glow ", e.glow_enabled, " adj ", e.adjustment_enabled, " tone ", e.tonemap_mode)
		var bg := e.background_mode; e.background_mode = Environment.BG_COLOR; await say.call("sky"); e.background_mode = bg
		e.fog_enabled = false; await say.call("haze"); e.fog_enabled = true
		var gl := e.glow_enabled; e.glow_enabled = false; await say.call("glow"); e.glow_enabled = gl; e.adjustment_enabled = false; await say.call("adjust"); e.adjustment_enabled = true
		v.msaa_3d = Viewport.MSAA_DISABLED; await say.call("soft edges"); v.msaa_3d = Viewport.MSAA_2X
		for s in m.find_children("*", "Light3D", true, false): if s.visible and not s is DirectionalLight3D: s.visible = false
		await say.call("lamps"); get_tree().quit(); return
	if a.has("--shaders") or a.has("--count"):   # every kind of surface painted plain, one after the other: what its colouring costs
		var by := {}; var plain := StandardMaterial3D.new(); plain.albedo_color = Color(0.4, 0.4, 0.4)
		for x in m.find_children("*", "GeometryInstance3D", true, false):
			if not x.is_visible_in_tree(): continue
			var me: Mesh = x.mesh if x is MeshInstance3D else (x.multimesh.mesh if x is MultiMeshInstance3D and x.multimesh else null)
			if not me: continue
			var mt: Material = x.material_override if x.material_override else (x.get_active_material(0) if x is MeshInstance3D else me.surface_get_material(0)); var k: String = mt.shader.resource_path.get_file() if mt is ShaderMaterial and mt.shader else "standard"
			if not by.has(k): by[k] = []
			by[k].append(x)
		var all := []
		for k in by: all.append_array(by[k])
		by["EVERYTHING"] = all
		if a.has("--count"):   # what each kind really draws
			var rows2 := []
			for k in by:
				for x in by[k]: x.visible = false
				for i in 4: await get_tree().process_frame
				rows2.append([int(b[3] - Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(b[2] - Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), k])
				for x in by[k]: x.visible = true
			rows2.sort_custom(func(x, y): return x[0] > y[0])
			for r in rows2: print("  COUNT %-34s triangles %dk draws %d" % [r[2], r[0] / 1000, r[1]])
			for r in m.race.racers:
				for x in r.car.find_children("*", "GeometryInstance3D", true, false):
					if not x.is_visible_in_tree(): continue
					x.visible = false
					for i in 3: await get_tree().process_frame
					var t := int(b[3] - Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); x.visible = true
					if t > 1500: print("  CAR %s %s %dk" % [r.car.name, r.car.get_path_to(x), t / 1000])
			get_tree().quit(); return
		for k in by:
			var was: Array = by[k].map(func(x): return x.material_override)
			for x in by[k]: x.material_override = plain
			await say.call("colours of " + k + " x%d" % was.size())
			for i in was.size(): by[k][i].material_override = was[i]
		get_tree().quit(); return
	var sun: Array = m.world.find_children("*", "DirectionalLight3D", true, false).filter(func(x): return x.visible and x.shadow_enabled)
	for s in sun: s.shadow_enabled = false
	await say.call("sun shadows")
	for s in sun: s.shadow_enabled = true
	var groups := {"traffic": [m.race.traffic], "racers": m.race.racers.map(func(r): return r.car), "whole world": [m.world], "all of 2D": m.find_children("*", "CanvasLayer", true, false) + m.find_children("*", "Control", false, false)}
	for k in groups:
		var was := []
		for x in groups[k]: was.append(x.visible); x.visible = false
		await say.call(k)
		for i in was.size(): groups[k][i].visible = was[i]
	var kinds := {}
	for x in m.world.find_children("*", "GeometryInstance3D", true, false):
		if not x.is_visible_in_tree(): continue
		var p: Node = x
		while p.get_parent() != m.world and p.get_parent().get_parent() != m.world and p.get_parent(): p = p.get_parent()
		var k: String = x.get_class() + " " + str(x.name).rstrip("0123456789").replace("@", "").left(16)
		if x is MultiMeshInstance3D: k += " " + str(x.multimesh.mesh.resource_path.get_file() if x.multimesh and x.multimesh.mesh else "")
		if not kinds.has(k): kinds[k] = []
		kinds[k].append(x)
	var rows := []
	for k in kinds:
		var d := 0
		for x in kinds[k]: x.visible = false
		for i in 4: await get_tree().process_frame
		d = int(b[3] - Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); rows.append([d, int(b[2] - Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), k, kinds[k].size()])
		for x in kinds[k]: x.visible = true
	rows.sort_custom(func(x, y): return x[0] > y[0])
	for r in rows.slice(0, 22): print("   KIND %-46s x%d  triangles %dk  draws %d" % [r[2], r[3], r[0] / 1000, r[1]])
	for f in [0.8, 0.5]: v.scaling_3d_scale *= f; await say.call("resolution x%.1f more" % f)
	get_tree().quit()
