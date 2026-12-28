extends Node
# What each effect of the menu costs: one off at a time, milliseconds a frame at 1080p
func _ready() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.d.vsync = false; Wallet.owned = Garage.SPECS.keys(); Prefs.d.car = "carens"; m._menu(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var e: Environment = m.world.find_children("*", "WorldEnvironment", true, false)[0].environment; var vp := get_viewport(); var sun: DirectionalLight3D = m.world.find_children("*", "DirectionalLight3D", true, false)[0]
	await cost("all"); await cost("all again")
	print("objects %d triangles %d draws %d" % [RenderingServer.get_rendering_info(0), RenderingServer.get_rendering_info(1), RenderingServer.get_rendering_info(2)])
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true); await cost("measure"); print("cpu %.1f gpu %.1f" % [RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())])
	var far: float = m.cam.far; m.cam.far = 700.0; await cost("far 700"); m.cam.far = far
	var d := sun.directional_shadow_max_distance; sun.directional_shadow_max_distance = 60.0; await cost("shadow 60 m"); sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; await cost("shadow 60 m, one"); sun.directional_shadow_max_distance = d; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	vp.mesh_lod_threshold = 2.5; await cost("lod 2.5"); vp.mesh_lod_threshold = 1.2
	vp.scaling_3d_scale = 0.8; await cost("scale 0.8")
	m.cam.far = 1500.0; sun.directional_shadow_max_distance = 60.0; await cost("0.8, far 1500, shadow 60"); e.ssil_enabled = false; await cost("and no ssil"); m.get_children().filter(func(c): return c is CanvasLayer).map(func(c): c.visible = false); await cost("and no menu")
	get_tree().quit()
func cost(n: String) -> void:
	for i in 12: await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for i in 45: await get_tree().process_frame
	print("COST %-22s %.1f ms" % [n, (Time.get_ticks_usec() - t) / 45000.0])
