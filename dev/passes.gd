extends Node
# Time of every drawing stage on the card and on the processor, averaged, while the race stands still.
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; var a := OS.get_cmdline_user_args(); Prefs.d.quality = int(a[a.find("--q") + 1]) if a.has("--q") else 1
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.quality = int(a[a.find("--q") + 1]) if a.has("--q") else 1; Prefs.d.full = false; Prefs.d.view = 0; Prefs.d.rivals = 5; DisplayServer.window_set_size(Vector2i(1920, 1080)); var v := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(v, true)
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	for run in ["frozen", "far 700"]:
		get_tree().paused = true
		if run == "far 700": get_viewport().get_camera_3d().far = 700
		for i in 20: await get_tree().process_frame
		var rd := RenderingServer.get_rendering_device(); var g := {}; var c := {}; var order := []; var n := 40; var vc := 0.0; var vg := 0.0; var t0 := Time.get_ticks_usec(); var su := 0.0
		for f in n:
			await get_tree().process_frame
			vc += RenderingServer.viewport_get_measured_render_time_cpu(v); vg += RenderingServer.viewport_get_measured_render_time_gpu(v); su += RenderingServer.get_frame_setup_time_cpu()
			var k := rd.get_captured_timestamps_count()
			for i in k - 1:
				var nm := rd.get_captured_timestamp_name(i)
				if not g.has(nm): g[nm] = 0.0; c[nm] = 0.0; order.append(nm)
				g[nm] += (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1e6 / n; c[nm] += (rd.get_captured_timestamp_cpu_time(i + 1) - rd.get_captured_timestamp_cpu_time(i)) / 1e3 / n
		print("== %s: frame %.1f ms, view cpu %.2f gpu %.2f, setup %.2f" % [run, (Time.get_ticks_usec() - t0) / 1000.0 / n, vc / n, vg / n, su / n])
		for nm in order:
			if g[nm] > 0.12 or c[nm] > 0.12: print("  %-42s gpu %6.2f  cpu %6.2f" % [nm, g[nm], c[nm]])
	get_tree().quit()
