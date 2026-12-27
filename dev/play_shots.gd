extends Node
# Starts the real game and takes pictures at given seconds. Args: mode seconds...   (menu = only the menu)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.read(); Prefs.d.full = false; Prefs.d.vsync = false; Prefs.save_off = true
	for q in ["view", "quality", "car", "tips"]:
		if a.has("--" + q): var x: String = a[a.find("--" + q) + 1]; Prefs.d[q] = int(x) if q != "car" else x
	if a.has("--fresh"): Prefs.d.learned = []
	var i := a.find("--shots"); var marks := []
	for k in range(i + 1, a.size() - int(a.has("--end"))): marks.append(float(a[k]))
	add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080)); var n := 0
	while not m.show_car and not m.race: await get_tree().process_frame
	print('menu after %d ms' % Time.get_ticks_msec())
	Prefs.d.full = false
	for i2 in 30: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://look_menu.png")
	if marks.is_empty(): get_tree().quit(); return
	while not m.race: await get_tree().process_frame
	var f0 := 0; var t0 := 0; var slow := 0.0
	for s in marks:
		f0 = Engine.get_frames_drawn(); t0 = Time.get_ticks_msec()
		while m.race and m.race.clock < s and m.race.state != "done": await get_tree().process_frame; slow = maxf(slow, get_process_delta_time())
		get_viewport().get_texture().get_image().save_png("user://look_play%d.png" % n); n += 1
		if m.race.state == "done": break
		var r: Racer = m.race.racers[0]; print("shot %d: clock %.0f fps %.1f slowest %.0f ms  s %.0f speed %.0f place %d draws %d prims %.1fM physics %.1f ms script %.1f" % [n - 1, s, (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t0), slow * 1000, r.s, r.car.speed * 3.6, r.place, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000]); slow = 0
	while a.has("--end") and m.race.state != "done": await get_tree().process_frame
	if a.has("--end"):
		for i3 in 20: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://look_end.png")
	get_tree().quit()
