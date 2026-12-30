extends Node
# The game started the way a player starts it, with the opening film over the loading. Says how smooth it was.
# -- --film [--skip SECONDS]   pictures to OUT, AT=1,5,9 for pictures of the film (they slow it)
func _ready() -> void:
	Prefs.save_off = true; var a := OS.get_cmdline_user_args(); var out := OS.get_environment("OUT"); var skip := float(a[a.find("--skip") + 1]) if a.has("--skip") else -1.0
	var m = load("res://ui/main.tscn").instantiate(); var root := get_tree().root; root.add_child.call_deferred(m); var t0 := Time.get_ticks_msec(); var last := Time.get_ticks_usec(); var bad := []; var n := 0; var first := -1; var said := {}; var far := 0.0; var at := Array(OS.get_environment("AT").split(",", false)).map(func(q): return float(q))
	while true:
		await get_tree().process_frame; var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now
		if m.film and is_instance_valid(m.film):
			if first < 0: first = Time.get_ticks_msec(); print("FILM starts after ", first - t0, " ms"); continue
			n += 1; var x: float = m.film.t
			far = maxf(far, m.film.drift)
			if at.size() and x >= at[0]: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/f%04.1f.jpg" % [out, at.pop_front()]); last = Time.get_ticks_usec()
			if ms > 34.0: bad.append("%.1fs:%dms" % [x, ms])
			if m.film.ready_ and not said.has("r"): said.r = 1; print("GAME READY at film second %.1f" % x)
			if not said.has("w") and m.world and is_instance_valid(m.bar) and m.bar.value >= 1.0: said.w = 1; print("ROAD READY at film second %.1f" % x)
			if skip >= 0.0 and x > skip and not said.has("s"): said.s = 1; var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.physical_keycode = KEY_SPACE; e.pressed = true; Input.parse_input_event(e); print("KEY at ", x)
		elif first > 0: break
		if Time.get_ticks_msec() - t0 > 75000: print("TOO LONG"); break
	var gone := Time.get_ticks_msec(); print("FILM frames ", n, " in ", gone - first, " ms, fps %.0f" % (n * 1000.0 / (gone - first)), "  held: ", bad, "  farthest from the sound %.3f s" % far)
	if out != "": await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(out + "/after.jpg")
	while not m.page_name in ["main", "fresh"]: await get_tree().process_frame
	print("PAGE ", m.page_name); print("MENU after ", Time.get_ticks_msec() - gone, " ms"); var w := 0.0; for i in 90: await get_tree().process_frame; w = maxf(w, get_process_delta_time())
	print("menu worst %.0f ms, 3d off: %s, music paused: %s, mouse %d" % [w * 1000, root.disable_3d, m.music.stream_paused, Input.mouse_mode])
	if out != "": root.get_texture().get_image().save_jpg(out + "/menu.jpg")
	if a.has("--again"):   # from the menu, and out of it with a key
		m._intro(); var f = m.film; for i in 20000:
			await get_tree().process_frame
			if not is_instance_valid(f) or f.t > 2.0: break
		print("AGAIN at %.1f, picture at %.2f, 3d off: %s, music paused: %s" % [f.t, f.pic.stream_position, root.disable_3d, m.music.stream_paused]); var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.physical_keycode = KEY_SPACE; e.pressed = true; Input.parse_input_event(e)
		await get_tree().create_timer(1.5).timeout; print("and back: film gone %s, 3d off: %s, music paused: %s, page %s" % [not is_instance_valid(f), root.disable_3d, m.music.stream_paused, m.page_name])
	m._close()
