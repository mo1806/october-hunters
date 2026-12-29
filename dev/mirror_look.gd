extends Node
# Reflections of the street in the player's car (visual/mirror.gd): the same frozen moment without and with them (JOB=look), or the time of a frame while driving (JOB=time).
# env: OUT prefix, Q level, SKY number, FROM metres, CAR id, PAINT number
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) else d
func ms(n: int) -> String:
	var l := PackedFloat32Array(); var last := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame; var b := Time.get_ticks_usec(); l.append((b - last) / 1000.0); last = b
	l.sort(); var s := 0.0; for x in l: s += x
	return "frame %.2f ms, middle %.2f, slowest tenth from %.2f" % [s / n, l[n / 2], l[n * 9 / 10]]
func far(x: Image, y: Image) -> float:
	var t := 0.0
	for i in range(400, 1200, 5):
		for j in [420, 460, 500, 560]: t += absf(x.get_pixel(i, j).get_luminance() - y.get_pixel(i, j).get_luminance())
	return t
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; Wallet.loaded = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.steady = false; Prefs.d.quality = int(env("Q", "2")); DisplayServer.window_set_size(Vector2i(1600, 900))
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars"); AudioServer.set_bus_mute(0, true); Weather.apply(w, int(env("SKY", "0"))); Prefs.apply(w, get_viewport())
	var r := Race.new(); r.process_mode = PROCESS_MODE_PAUSABLE; add_child(r); var list := []; var ids := [env("CAR", "f30"), "logan", "lancermid", "tucson"]
	for i in 4: list.append({"name": "R%d" % i, "human": i == 0, "car": ids[i], "paint": int(env("PAINT", "0")) if i == 0 else i})
	r.setup(w, {"seed": 7, "traffic": 70, "auto": true, "mode": "solo", "from": float(env("FROM", "135"))}, list); r.start()
	var mi: Node3D
	for n in r.get_children(): if n.get_script() == Race.MIRROR: mi = n
	while r.clock < 6.0: await get_tree().process_frame
	print("MIRROR there ", mi != null, " on ", mi and mi.on, " quality ", Prefs.d.quality); if not mi: get_tree().quit(1); return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	if env("JOB", "look") == "time":
		for turn in 3:
			for reach in [0.0, 60.0, 120.0]: mi.reach = reach; mi.set_process(reach > 0.0); mi._show(reach > 0.0); await ms(20); print("reach %3.0f  " % reach, await ms(170))
		print("DONE bad=0"); get_tree().quit(); return
	var c := Camera3D.new(); add_child(c); c.fov = 42; c.far = 4000; c.cull_mask = r.cams.values()[0].cull_mask; var car: Car = r.racers[0].car; r.views.hide()
	for shot in 3:
		get_tree().paused = true; c.make_current(); var b := car.global_basis; var o := car.global_position + Vector3.UP * 0.75
		c.global_position = o + b * [Vector3(-3.6, 0.5, -3.4), Vector3(3.4, 0.7, 3.8), Vector3(-4.6, 0.25, 0.4)][shot]; c.look_at(o)
		for on in 2:
			mi._show(on == 1); mi.set_process(false)
			for k in 30: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("user://%s_%d%d.jpg" % [env("OUT", "mi"), shot, on], 0.93)
		if shot == 2:   # the take-over: the first camera is sent up into the air and its picture laid over the other one, by halves
			var seen := []
			mi.two[0].global_position = car.global_position + Vector3.UP * 18.0
			for f in [0.0, 0.5, 1.0]:
				mi.two[0].intensity = f
				for k in 14: await RenderingServer.frame_post_draw
				seen.append(get_viewport().get_texture().get_image())
			var h := far(seen[0], seen[1]); var one := far(seen[0], seen[2])
			print("TAKEOVER half %.2f whole %.2f %s" % [h, one, "ok" if one > 0.5 and h > one * 0.25 and h < one * 0.8 else "BAD"])
		get_tree().paused = false; r.cams.values()[0].make_current(); await get_tree().create_timer(1.2).timeout
	print("DONE bad=0"); get_tree().quit()
