extends Node
# Starts the real game and takes pictures at given seconds. Args: mode seconds...   (menu = only the menu)
func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var a := OS.get_cmdline_user_args(); var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.read(); Prefs.d.full = false; Prefs.d.vsync = false; Prefs.save_off = true; Wallet.owned = Garage.SPECS.keys(); Wallet.loaded = true
	if a.has("--fresh"): Prefs.d.learned = []
	var i := a.find("--shots"); var marks := []
	for k in range(i + 1, a.size() - int(a.has("--end"))): marks.append(float(a[k]))
	add_child(m); Prefs.d.full = false; Prefs.d.vsync = false; Wallet.owned = Garage.SPECS.keys()   # the menu reads the settings itself
	for q in ["view", "quality", "car", "tips", "sky", "rivals", "traffic", "kind", "mirror", "tips"]:
		if a.has("--" + q): var x: String = a[a.find("--" + q) + 1]; Prefs.d[q] = int(x) if q != "car" else x
	DisplayServer.window_set_size(Vector2i(1920, 864) if a.has("--phone") else Vector2i(1920, 1080)); var n := 0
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
	if a.has("--hits"):   # every thrown thing on the driver, pictures at 0.4, 0.8, 1.2 and 1.9 s; views 0 outside, 3 inside
		for kind: String in (["oil", "nails", "water", "smoke"] if not a.has("--new") else ["flour", "melon", "shield"]):
			var r: Racer = m.race.racers[0]; r.immune = 0.0; r.fx.clear(); m.race.reset(r); r.car.put(m.race.lane.frame(r.s + 40, 0), 26.0); var w0: float = m.race.clock
			while m.race.clock < w0 + 0.8: await get_tree().process_frame
			if kind == "shield": m.race.items.raise_shield(r)
			else: m.race.items.hurt(r, kind, null)
			var h0: float = m.race.clock; var o0 := r.off; var v0 := r.car.speed; var turn := 0.0; var was := r.car.global_rotation.y
			for w in [0.4, 0.8, 1.2, 1.9]:
				while m.race.clock < h0 + w: await get_tree().process_frame; turn += angle_difference(was, r.car.global_rotation.y); was = r.car.global_rotation.y
				get_viewport().get_texture().get_image().save_png("user://look_hit_%s_%d_%d.png" % [kind, Prefs.d.view, int(w * 10)])
			if kind == "shield": r.immune = 0.0; m.race.items.hurt(r, "melon", null); print("shield left after a hit: ", r.fx)
			print("%s: turned %.0f deg, sideways %.1f m, %.0f -> %.0f km/h" % [kind, rad_to_deg(turn), r.off - o0, v0 * 3.6, r.car.speed * 3.6])
	while a.has("--end") and m.race.state != "done": await get_tree().process_frame
	if a.has("--end"):
		for i3 in 20: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://look_end.png")
	get_tree().quit()
