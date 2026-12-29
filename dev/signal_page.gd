extends Node
# The controls page and the phone buttons with the signals (run with --phone for the phone). Pictures into OUT.
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; Prefs.d.full = false; Prefs.d.tips = 2; Prefs.d.traffic = 0; var ph := Prefs.phone_like(); var o := OS.get_environment("OUT")
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1600, 720) if ph else Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	m._settings(3); await get_tree().create_timer(1.0).timeout; if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_webp("%s/page%d.webp" % [o, int(ph)], true, 0.9)
	if ph:
		m._go("solo")
		while not m.race or m.race.clock < 0.5: await get_tree().process_frame
		var bad := 0; var c: Car = m.race.racers[0].car
		for w in 4:
			for q in 3:
				for crew in [false, true]:
					Prefs.d.touch_way = w; Prefs.d.touch_size = q; m.pads.crew = crew; var s: Dictionary = m.pads.spots(); var k := s.keys()
					for i in k.size():
						for j in range(i + 1, k.size()): if s[k[i]][0].distance_to(s[k[j]][0]) < s[k[i]][1] + s[k[j]][1]: bad += 1; print("OVER ", k[i], " ", k[j], " way ", w, " size ", q)
		Prefs.d.touch_way = 0; Prefs.d.touch_size = 1; m.pads.crew = true; m.pads.clear()
		for q in [["sigl", 1], ["sigr", 2], ["flip", 3]]:
			for on in [true, false]: var e := InputEventScreenTouch.new(); e.index = 0; e.position = m.pads.spots()[q[0]][0]; e.pressed = on; Input.parse_input_event(e); await get_tree().create_timer(0.15).timeout
			if c.blink != q[1]: bad += 1; print("WRONG ", q)
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_webp(o + "/phone.webp", true, 0.9); print("PADS bad ", bad)
	get_tree().quit()
