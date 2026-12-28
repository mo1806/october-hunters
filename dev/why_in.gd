extends Node
# From the driver's seat: whole time of a drawn picture (processor + card, one after the other) with parts switched off.
func ms(n := 24) -> float:
	var a := []
	for i in n + 4:
		var t := Time.get_ticks_usec(); RenderingServer.force_draw(false, 0.016); RenderingServer.force_sync(); a.append((Time.get_ticks_usec() - t) / 1000.0)
	a = a.slice(4); a.sort(); return a[a.size() / 2]
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 3; Prefs.d.quality = 1; Prefs.d.car = "aveo"; DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	while m.race.clock < 6: await get_tree().process_frame
	get_tree().paused = true; await get_tree().process_frame
	var re := Rear.now; var cab: Cabin = m.race.find_children("*", "", true, false).filter(func(x): return x is Cabin and x.dials)[0]
	var rear := func(on: bool) -> void: re.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	var dial := func(on: bool) -> void: cab.dials.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	var cabin := func(on: bool) -> void: cab.visible = on
	var cam := func(on: bool) -> void: (get_viewport().get_camera_3d() as Camera3D).fov = 75.0 if on else 60.0
	var env: Environment
	for n in m.world.get_children(): if n is WorldEnvironment: env = n.environment
	print("ENV glow %s ssao %s ssil %s sdfgi %s vol %s ssr %s fog %s | race kids %d" % [env.glow_enabled, env.ssao_enabled, env.ssil_enabled, env.sdfgi_enabled, env.volumetric_fog_enabled, env.ssr_enabled, env.fog_enabled, m.race.get_child_count()])
	var lite: Environment = env.duplicate(); lite.glow_enabled = false; lite.ssao_enabled = false; lite.ssil_enabled = false; lite.sdfgi_enabled = false; lite.volumetric_fog_enabled = false; lite.ssr_enabled = false
	var cost := func(t: String) -> void:
		var df := []
		for z in 3: rear.call(true); var x := ms(18); rear.call(false); df.append(x - ms(18))
		df.sort(); print("WHY %-26s %+.1f (%.1f to %.1f)" % [t, df[1], df[0], df[2]])
	cost.call("as it is")
	var suns: Array = m.world.get_children().filter(func(x): return x is DirectionalLight3D)
	for x in suns: print("SUN shadow %s layers %d energy %.2f mode %d sky %d size %.2f" % [x.shadow_enabled, x.layers, x.light_energy, x.directional_shadow_mode, x.sky_mode, x.light_angular_distance])
	var at = re.eye.attributes; re.eye.attributes = null; cost.call("no own exposure, haze"); re.eye.attributes = at
	var own_sky: Environment = env.duplicate(); own_sky.sky = env.sky.duplicate(); own_sky.sky.radiance_size = Sky.RADIANCE_SIZE_32; re.eye.environment = own_sky; cost.call("own small sky"); re.eye.environment = null
	var dull: Environment = env.duplicate(); dull.fog_sun_scatter = 0.0; dull.sky = own_sky.sky; re.eye.environment = dull; cost.call("own sky, no sun in haze"); print("WHY    main picture %.1f" % ms(18))
	get_tree().quit()
