extends Node
# Resolution and DLSS/FSR modes: what the picture really measures. Pictures of the settings page.
func _ready() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m)
	while not m.show_car: await get_tree().process_frame
	var bad := 0; var scr := DisplayServer.screen_get_size()
	for full in [true, false]:
		for r in [0, 720, 900]:
			Prefs.d.full = full; Prefs.d.res = r; Prefs.apply(m.world, get_viewport()); m._settings(0)
			for i in 40:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			var g := get_viewport().get_texture().get_image(); var ok: bool = g.get_height() == (r if r else scr.y) if full else (r == 0 or DisplayServer.window_get_size().y == r)
			print("RES full ", full, " want ", r, " picture ", g.get_size(), " window ", DisplayServer.window_get_size(), " ok ", ok); bad += int(not ok)
			if full: g.save_jpg("user://res_%d.jpg" % r, 0.9)
	for k in 6:
		Prefs.d.dmode = k; Prefs.d.up = 0; Prefs.d.quality = 1; Prefs.apply(m.world, get_viewport()); var s := get_viewport().scaling_3d_scale; print("MODE ", Prefs.MODES[k], " ", snappedf(s, .001)); bad += int(k > 0 and absf(s - Prefs.SHARE[k]) > 0.001)
	print("RES bad ", bad); get_tree().quit()
