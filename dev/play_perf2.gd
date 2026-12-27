extends Node
# What costs script and physics time: switches parts of the running race off one by one.
func ms(n := 26) -> Array:
	for i in 6: await get_tree().process_frame
	var a := Time.get_ticks_usec(); var p0 := Engine.get_physics_frames(); var ph := 0.0
	for i in n: await get_tree().process_frame; ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return [(Time.get_ticks_usec() - a) / 1000.0 / n, float(Engine.get_physics_frames() - p0) / n, ph / n * 1000]
func say(t: String, a: Array) -> void: print("%-26s frame %.1f  steps/frame %.1f  physics-step %.1f" % [t, a[0], a[1], a[2]])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.d.full = false; Prefs.d.vsync = false; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	var r: Race = m.race
	while r.clock < 6: await get_tree().process_frame
	say("racing", await ms())
	var off := func(t: String, a: Array, f: Callable, g: Callable) -> void:
		for n in a: f.call(n)
		say(t, await ms())
		for n in a: g.call(n)
	var e: Environment; var sun: DirectionalLight3D
	for n in m.world.get_children():
		if n is WorldEnvironment: e = n.environment
		if n is DirectionalLight3D: sun = n
	var put := func(t: String, p: String, v: Variant) -> void:
		var o: Variant = e.get(p); e.set(p, v); say(t, await ms()); e.set(p, o)
	await put.call("no sdfgi", "sdfgi_enabled", false); await put.call("sdfgi cell 0.8", "sdfgi_min_cell_size", 0.8); say("racing again", await ms())
	e.sdfgi_enabled = false; await put.call("no sdfgi, no ssr", "ssr_enabled", false); await put.call("no sdfgi, no ssao", "ssao_enabled", false)
	await off.call("nosd traffic hidden", [r.traffic], func(n): n.visible = false, func(n): n.visible = true)
	await off.call("nosd shadows off", [sun], func(n): n.shadow_enabled = false, func(n): n.shadow_enabled = true)
	await off.call("nosd interpolation off", [0], func(_n): get_tree().physics_interpolation = false, func(_n): get_tree().physics_interpolation = true)
	await off.call("nosd race disabled", [r], func(n): n.process_mode = PROCESS_MODE_DISABLED, func(n): n.process_mode = PROCESS_MODE_PAUSABLE)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; get_viewport().use_taa = true; say("nosd taa not fsr2", await ms())
	get_tree().quit()
