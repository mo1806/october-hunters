extends Node
# The fixed price of a frame: the real race frozen, then with less and less in it. No engine timers, only the clock.
func ms(n := 60) -> float:
	for i in 12: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func say(t: String) -> void: print("%-34s %.1f ms  draws %d" % [t, await ms(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.quality = 1; Prefs.d.view = 0; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080)); var v := get_viewport()
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	await say("racing"); get_tree().paused = true; await say("frozen")
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; await say("no fsr2"); v.scaling_3d_scale = 0.3; await say("+ tiny"); v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; v.scaling_3d_scale = 0.59
	DisplayServer.window_set_size(Vector2i(960, 540)); await say("small window"); DisplayServer.window_set_size(Vector2i(1920, 1080))
	var env: WorldEnvironment; var sun: DirectionalLight3D
	for n in m.world.get_children():
		if n is WorldEnvironment: env = n
		if n is DirectionalLight3D: sun = n
	var probes: Array = m.world.find_children("*", "ReflectionProbe", true, false); print("probes %d" % probes.size())
	for p in probes: p.visible = false
	await say("no probes")
	sun.visible = false; await say("+ no sun")
	m.race.visible = false; m.world.visible = false; await say("+ no world")
	env.environment = null; await say("+ no sky")
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; await say("+ no fsr2")
	v.disable_3d = true; await say("+ no 3d at all")
	for h in m.race.huds.values(): h.visible = false
	await say("+ no hud"); get_tree().quit()
