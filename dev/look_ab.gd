extends Node
# One frozen moment, drawn with several ways of smoothing: pictures user://ab_<n>.png and the time of each.
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; Prefs.d.quality = 1; Prefs.d.tips = 0
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080)); var v := get_viewport()
	while not m.race: await get_tree().process_frame
	while m.race.clock < 9: await get_tree().process_frame
	get_tree().paused = true; var i := 0; var e: Environment; var sun: DirectionalLight3D
	for n in m.world.get_children():
		if n is WorldEnvironment: e = n.environment
		if n is DirectionalLight3D: sun = n
	for q in ["now", "two shadow splits", "no ssao", "no glow", "view 1800", "now again"]:
		sun.directional_shadow_mode = 1 if q == "two shadow splits" else 0; e.ssao_enabled = q != "no ssao"; e.glow_enabled = q != "no glow"; v.get_camera_3d().far = 1800 if q == "view 1800" else 5000
		for k in 40: await get_tree().process_frame
		var a := Time.get_ticks_usec()
		for k in 60: await get_tree().process_frame
		print("LOOK %d %-20s %.1f ms draws %d" % [i, q, (Time.get_ticks_usec() - a) / 60000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]); v.get_texture().get_image().save_png("user://ab_%d.png" % i); i += 1
	get_tree().quit()
