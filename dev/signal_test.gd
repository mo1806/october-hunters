extends Node
# Indicators with real keys: each side, straight over, off again, flipping by itself, the message to other computers, the replay. Pictures into OUT.
var bad := 0
func ok(w: String, y: bool) -> void: print("ok    " if y else "WRONG ", w); bad += int(not y)
func press(k: int) -> void:
	for on in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); await wait(0.06)
func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func shot(n: String) -> void:
	if DisplayServer.window_can_draw(): await RenderingServer.frame_post_draw
	else: RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/sig_%s.webp" % n, true, 0.9)
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; Prefs.d.traffic = 0; Prefs.d.rivals = 1; Prefs.d.mate = false; Prefs.d.car = OS.get_environment("CAR") if OS.get_environment("CAR") else "corolla22"; Prefs.d.view = 0; Prefs.d.full = false; Prefs.d.quality = 1; Prefs.d.tips = 2
	var see := OS.get_environment("OUT") != "" and DisplayServer.get_name() != "headless"
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	m._go("solo")
	while not m.race: await get_tree().process_frame
	var r: Race = m.race; var c := r.racers[0].car; var o := r.racers[1].car
	while r.clock < 0.3: await get_tree().process_frame
	ok("two lamps on every car", c.sides.size() == 2 and o.sides.size() == 2)
	if OS.get_cmdline_user_args().has("cabin"):   # only the arrows on the dashboard of one car
		r.racers[0].brain.view = 3; await wait(1.0); c.signal_to(1); c.blink_t = 0.0; await get_tree().process_frame; await get_tree().process_frame; await shot("cabin"); get_tree().quit(); return
	await press(KEY_1); ok("left", c.blink == 1); await press(KEY_3); ok("straight over to the right", c.blink == 2); await press(KEY_3); ok("same key: off", c.blink == 0); await wait(0.1); ok("dark", not c.sides[0].visible and not c.sides[1].visible)
	for q in [[KEY_1, 1, "left"], [KEY_3, 2, "right"], [KEY_2, 3, "flip"]]:
		await press(q[0]); var n := [0, 0]; var was := [c.sides[0].visible, c.sides[1].visible]; var both := false; var t := Time.get_ticks_msec(); var seen := not see
		while Time.get_ticks_msec() - t < 3000:
			await get_tree().process_frame
			for i in 2:
				if c.sides[i].visible and not was[i]: n[i] += 1
				was[i] = c.sides[i].visible
			both = both or (was[0] and was[1])
			if not seen and Time.get_ticks_msec() - t > 1200 and (was[0] or was[1]): seen = true; await shot(q[2])
		print("      flashes in 3 s: right %d, left %d" % n); ok(q[2] + " blinks the right lamps, fast", not both and (n[1] >= 6) == (q[1] != 2) and (n[0] >= 6) == (q[1] != 1) and maxi(n[0], n[1]) <= 9)
	o.unpack(c.pack()); ok("other computers see it", o.blink == 3); var old := c.pack(); old.resize(11); o.unpack(old); ok("a message from an older version is fine", o.blink == 3)
	if see:
		var cam := Camera3D.new(); c.add_child(cam); cam.fov = 40; var b: int = r.racers[0].brain.view
		for q in [["front", Vector3(-2.2, 1.4, -6.5)], ["back", Vector3(2.2, 1.4, 6.5)]]:
			cam.position = q[1]; cam.look_at(c.to_global(Vector3(0, 0.6, 0))); cam.make_current(); c.signal_to(1 if q[0] == "front" else 2); c.blink_t = 0.0; await wait(0.03); c.blink_t = 0.0; await get_tree().process_frame; await shot(q[0])
		r.cams[r.racers[0]].make_current(); cam.queue_free(); r.racers[0].brain.view = 3; await wait(0.8); c.signal_to(1); c.blink_t = 0.0; await get_tree().process_frame; await get_tree().process_frame; await shot("cabin"); r.racers[0].brain.view = b
	c.signal_to(2); await wait(0.4); var f: PackedFloat32Array = r.film.frames[-1] if r.film and r.film.frames.size() else PackedFloat32Array(); ok("replay remembers", f.size() > 9 and int(f[9]) >> 2 == 2)
	print("SIGNAL bad ", bad); get_tree().quit()
