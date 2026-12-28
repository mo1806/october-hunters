extends Node
# Frame time only: menu to race, standing and racing.
func ms(n: int) -> float:
	for i in 10: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func _process(_d: float) -> void:   # covered by another window: drawn all the same
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; var a := OS.get_cmdline_user_args(); Prefs.d.quality = int(a[a.find("--q") + 1]) if a.has("--q") else 1
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.quality = int(a[a.find("--q") + 1]) if a.has("--q") else 1; DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	if not a.has("--try"):
		var r := await ms(700 if a.has("--long") else 120); get_tree().paused = true; print("PACE window drawn ", DisplayServer.window_can_draw(), " traffic ", m.race.traffic.get_child_count(), " quality ", Prefs.d.quality, " scale ", get_viewport().scaling_3d_scale, " mode ", get_viewport().scaling_3d_mode); print("PACE racing %.1f frozen %.1f" % [r, await ms(80)]); get_tree().quit(); return
	var e: Environment; var v := get_viewport()
	for n in m.world.get_children():
		if n is WorldEnvironment: e = n.environment
	print("PACE plain %.1f" % await ms(80))
	e.ssao_enabled = false; print("PACE no ssao %.1f" % await ms(80))
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; v.scaling_3d_scale = 0.67; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; print("PACE + fsr1 smaa .67 %.1f" % await ms(80))
	e.ssao_enabled = true; print("PACE fsr1 smaa with ssao %.1f" % await ms(80)); e.ssao_enabled = false
	for h in m.find_children("*", "CanvasLayer", true, false) + m.find_children("*", "Control", true, false): h.visible = false
	print("PACE + no hud %.1f" % await ms(80))
	for h in m.find_children("*", "GPUParticles3D", true, false): h.visible = false
	print("PACE + no particles %.1f" % await ms(80))
	for h in m.find_children("*", "Skeleton3D", true, false): h.visible = false
	print("PACE + no people %.1f" % await ms(80))
	m.race.traffic.process_mode = PROCESS_MODE_DISABLED; print("PACE + traffic stopped %.1f" % await ms(80)); get_tree().quit()
