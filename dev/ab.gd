extends Node
# What each thing really costs while racing: switched on and off in turns, so the place on the road does not matter.
var m: Node
func t(n: int) -> float:
	for i in 3: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func ab(name_: String, f: Callable) -> void:
	var on := 0.0; var off := 0.0
	for i in 6:
		f.call(true); on += await t(12); f.call(false); off += await t(24); f.call(true); on += await t(12)
	print("AB %-22s with %.1f  without %.1f  = %.2f ms" % [name_, on / 12, off / 6, on / 12 - off / 6])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; var a := OS.get_cmdline_user_args(); Prefs.d.quality = int(a[a.find("--q") + 1]) if a.has("--q") else 1
	m = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	while m.race.clock < 5: await get_tree().process_frame
	var v := get_viewport(); var e: Environment; var sun: DirectionalLight3D; var r: Node = m.race
	for n in m.world.get_children():
		if n is WorldEnvironment: e = n.environment
		if n is DirectionalLight3D: sun = n
	var show := func(l: Array) -> Callable: return func(on: bool) -> void:
		for x in l:
			if is_instance_valid(x): x.visible = on
	var up := v.scaling_3d_mode; var sc := v.scaling_3d_scale; var B := a.has("--b")
	if not B:
		await ab("everything moving", func(on): get_tree().paused = not on)
		await ab("ssao", func(on): e.ssao_enabled = on)
		await ab("fsr2 vs fsr1+smaa", func(on): v.scaling_3d_mode = up if on else Viewport.SCALING_3D_MODE_FSR; v.screen_space_aa = 0 if on else Viewport.SCREEN_SPACE_AA_SMAA)
		await ab("glow", func(on): e.glow_enabled = on)
		await ab("sun shadows", func(on): sun.shadow_enabled = on)
		await ab("view past 1500 m", func(on): v.get_camera_3d().far = 5000 if on else 1500)
	else:
		await ab("particles", show.call(m.find_children("*", "GPUParticles3D", true, false)))
		await ab("hud", show.call(m.find_children("*", "Hud", true, false) + m.find_children("*", "CanvasLayer", true, false)))
		await ab("people", show.call(m.find_children("*", "Skeleton3D", true, false)))
		await ab("traffic drawn", show.call([r.traffic]))
		await ab("traffic moving", func(on): r.traffic.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED)
		await ab("rivals drawn", show.call(r.racers.filter(func(q): return not q.human).map(func(q): return q.car)))
		await ab("race script", func(on): r.set_process(on))
	get_tree().quit()
