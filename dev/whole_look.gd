extends Node3D
# Pictures along the whole road. Args: --stage N --at s1 s2 … [--off o] [--up h] [--back] [--side]. Writes to $TMP or user://
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var get_ := func(k: String, d: float) -> float: return float(a[a.find(k) + 1]) if a.has(k) else d
	get_window().size = Vector2i(1280, 720); var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	Prefs.save_off = true; Prefs.d.quality = 1; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.apply(w, get_viewport()); var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; c.near = 0.1; c.fov = 62
	var n := int(get_.call("--stage", 0)); if n: await w.show_stage(n)
	if a.has("--night"): Weather.apply(w, 1)
	var i := a.find("--at") + 1; var out := OS.get_environment("OUT")
	while i > 0 and i < a.size() and a[i].is_valid_float():
		var s := float(a[i]); var off: float = get_.call("--off", 1.8); var way := -1.0 if a.has("--back") else 1.0; c.position = w.at(s, off, get_.call("--up", 1.5)); c.look_at(w.at(s + 45.0 * way, off * 0.6 + get_.call("--side", 0.0), 1.9 + get_.call("--look", 0.0)))
		for f in 20: await get_tree().process_frame
		while w.making or w.wanted.any(func(k): return not w.pieces.has(k)): await get_tree().process_frame
		for f in 45: await get_tree().process_frame
		var t0 := Time.get_ticks_usec(); for f in 40: await get_tree().process_frame
		print("LOOK s%.0f  %.0f fps  draws %d  tris %.1fM  mem %d MB vram %d MB pieces %s" % [s, 40e6 / (Time.get_ticks_usec() - t0), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, OS.get_static_memory_usage() >> 20, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20, w.pieces.keys()])
		get_viewport().get_texture().get_image().save_png(out + "/w%05d.png" % int(s)); i += 1
	get_tree().quit()
