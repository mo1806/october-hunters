extends Node
# Made-up frames behind each upscaler: are they shown, and do they really lie between two drawn frames? Needs our own engine (tools/src/eng).
var bytes: PackedByteArray
func _process(_d: float) -> void:
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func ms(n: int) -> float:
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func far(a: Image, b: Image) -> float:
	var s := 0.0
	for y in range(0, a.get_height(), 18):
		for x in range(0, a.get_width(), 18): s += absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance())
	return s * 324.0 / a.get_width() / a.get_height() * 255.0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; Wallet.loaded = true
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.full = false; Prefs.d.quality = 1; Prefs.d.res = 0; Prefs.d.steady = false; DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race or m.race.clock < 5: await get_tree().process_frame
	var v := get_viewport(); var bad := 0; print("CAN ", Prefs.can_make_frames(v), " ", Prefs.ups())
	for way in [[7, 1], [2, 0], [2, 1]]:   # FSR 2 stands for DLSS here: the frames come the same way behind both
		Prefs.d.up = way[0]; Prefs.d.frames = way[1] == 1; Prefs.d.vsync = false; Prefs.apply(m.world, v); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		for i in 40: await get_tree().process_frame
		var a: int = RenderingServer.get_frame_generation_presented_count(); var t := await ms(120); var n: int = RenderingServer.get_frame_generation_presented_count() - a
		print("WAY ", way, " mode ", v.scaling_3d_mode, " drawn ms ", snappedf(t, .1), " made ", n, " of 120")
		if not way[1]: bad += int(n != 0); continue
		bad += int(n < 100)
		var wrong := 0; var line := ""
		for turn in 10:   # one good picture can be luck
			for i in 3: await get_tree().process_frame
			var before := v.get_texture().get_image(); await get_tree().process_frame; await get_tree().process_frame
			var after := v.get_texture().get_image(); var o: RID = RenderingServer.get_frame_generation_output_texture()
			if not o.is_valid(): wrong += 1; continue
			RenderingServer.call_on_render_thread(func(): bytes = RenderingServer.get_rendering_device().texture_get_data(o, 0)); RenderingServer.force_sync()
			var made := Image.create_from_data(before.get_width(), before.get_height(), false, Image.FORMAT_RGBAH, bytes); made.convert(Image.FORMAT_RGB8); before.convert(Image.FORMAT_RGB8); after.convert(Image.FORMAT_RGB8)
			var x := far(before, after); var p := far(before, made); var q := far(made, after); line += " %.1f/%.1f/%.1f" % [x, p, q]; var off := minf(p, q) > maxf(x * 1.3, 4.0); wrong += int(off)
			if turn == 0 or off: for k in [["before", before], ["made", made], ["after", after]]: k[1].save_jpg("user://fg_%d_%s.jpg" % [way[0], k[0]], 0.92)
		print("   apart/before-made/made-after", line, "  wrong ", wrong, " of 10"); bad += wrong
	print("FRAMES bad ", bad); get_tree().quit()
