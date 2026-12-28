extends Node
# Pictures of the intro at given seconds: -- 1 3 5 …  ; also how fast it runs. Pass --skip to press a key at 3 s and see that the menu comes back.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.quality = 1; Prefs.apply(m.world, get_viewport())
	for i in 20: await get_tree().process_frame
	var t0 := Time.get_ticks_msec(); m._intro(); print("made in %d ms" % (Time.get_ticks_msec() - t0)); var n := 0; var f0 := Engine.get_frames_drawn(); t0 = Time.get_ticks_msec(); var worst := 0.0
	for q in a:
		if q == "--skip":
			while m.film and m.film.t < 3.0: await get_tree().process_frame
			var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.physical_keycode = KEY_SPACE; e.pressed = true; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame; print("skipped: film ", m.film, " page ", m.page_name); continue
		while m.film and m.film.t < float(q): await get_tree().process_frame; worst = maxf(worst, get_process_delta_time())
		if not m.film: break
		var g := get_viewport().get_texture().get_image(); g.resize(960, 540); g.save_png("user://film_%02d.png" % n); n += 1
	print("fps %.0f worst %.0f ms" % [(Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t0), worst * 1000]); while m.film: await get_tree().process_frame
	for i in 30: await get_tree().process_frame
	print("after: ", m.page_name, " nodes left ", m.world.find_children("*", "Cabin", true, false).size()); get_viewport().get_texture().get_image().save_png("user://film_menu.png"); get_tree().quit()
