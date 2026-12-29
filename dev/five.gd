extends Node
# The five graphics levels on one frozen moment of a race: card time and a picture of each. Run: --go solo --auto [--phone]; pictures go to user://five_*.jpg
# The cars keep the pieces they were built with (Car.lighten runs when a car is made), so the end levels differ a little more in a real race.
func _ready() -> void:
	seed(7); process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; Wallet.loaded = true; var a := OS.get_cmdline_user_args(); var phone := a.has("--phone")
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); var v := get_viewport(); var set_ := {"full": false, "vsync": false, "quality": 1, "edge": 0, "rivals": 5, "traffic": 1, "view": 0, "steady": false, "sky": 0, "up": 0, "dmode": 0, "sharp": 0, "gi": false, "frames": false}
	for k in set_: Prefs.d[k] = set_[k]
	DisplayServer.window_set_size(Vector2i(1600, 720) if phone else Vector2i(1920, 1080))
	while not m.race or m.race.clock < 5: await get_tree().process_frame
	get_tree().paused = true; Engine.max_fps = 0; RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	if a.has("--parts"): await parts(m, v); get_tree().quit(); return
	for g in ([0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1] if a.has("--low") else [0, 1, 2, 3, 4, 0, 1, 2, 3, 4]):   # twice: the first round also warms the card up, the second counts
		Prefs.set_grade(g); Prefs.apply(m.world, v); Engine.max_fps = 0; assert(Prefs.grade() == g)
		for i in 30: await get_tree().process_frame
		var c := []
		for i in 60: await get_tree().process_frame; c.append(RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()))
		c.sort(); print("FIVE %d %s card %.2f ms  scale %.2f  draws %d  triangles %dk  video memory %d MB" % [g, Prefs.LEVELS[g], c[30], v.scaling_3d_scale, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6])
		v.get_texture().get_image().save_jpg("user://five_%s%d.jpg" % ["phone_" if phone else "", g], 0.93)
	print("FIVE done"); get_tree().quit()
func cost(v: Viewport) -> float:
	var c := []
	for i in 12: await get_tree().process_frame
	for i in 40: await get_tree().process_frame; c.append(RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()))
	c.sort(); return c[20]
func parts(m: Node, v: Viewport) -> void:   # --parts: what each thing costs on the lowest level
	Prefs.set_grade(0); Prefs.apply(m.world, v); Engine.max_fps = 0; await cost(v); await cost(v)
	var e: Environment = m.world.find_children("*", "WorldEnvironment", true, false)[0].environment; var sun: Light3D = m.world.find_children("*", "DirectionalLight3D", true, false).filter(func(x): return x.visible and x.shadow_enabled).front() if m.world.find_children("*", "DirectionalLight3D", true, false).any(func(x): return x.visible and x.shadow_enabled) else null
	var tries := {"glow": [func(): e.glow_enabled = false, func(): e.glow_enabled = true], "fog": [func(): e.fog_enabled = false, func(): e.fog_enabled = true], "volume": [func(): e.volumetric_fog_enabled = false, func(): pass], "aa": [func(): v.screen_space_aa = 0; v.msaa_3d = 0, func(): v.screen_space_aa = 1], "scale .45": [func(): v.scaling_3d_scale = 0.45, func(): v.scaling_3d_scale = Prefs.scale], "bilinear": [func(): v.scaling_3d_mode = 0, func(): v.scaling_3d_mode = 1]}
	if sun: tries["sun shadow"] = [func(): sun.shadow_enabled = false, func(): sun.shadow_enabled = true]
	print("FIVE volumetric ", e.volumetric_fog_enabled, " ssao ", e.ssao_enabled)
	for k in tries:
		var b := await cost(v); tries[k][0].call(); var x := await cost(v); tries[k][1].call(); print("FIVE without %-10s %.2f -> %.2f" % [k, b, x])
