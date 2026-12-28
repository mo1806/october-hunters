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
		Prefs.d.dmode = k; Prefs.d.up = 2; Prefs.d.quality = 1; Prefs.apply(m.world, get_viewport()); var s := get_viewport().scaling_3d_scale; print("MODE ", Prefs.MODES[k], " ", snappedf(s, .001)); bad += int(k > 0 and absf(s - Prefs.SHARE[k]) > 0.001)
	Prefs.d.up = 0; Prefs.apply(m.world, get_viewport()); bad += int(Prefs.mode() != 0)
	# the page on an NVIDIA card with Windows: only looked at, nothing applied
	Prefs.d.full = true; Prefs.d.res = 0; Prefs.apply(m.world, get_viewport()); Prefs.seem = [0, 2, 7, 6, -6]   # -6: a card with NVIDIA's own frames
	for c in [0, 6, 7]:
		Prefs.d.up = c; Prefs.d.dmode = 2 if c == 6 else 0; m._settings(0)
		for i in 30:
			await get_tree().process_frame
			if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
		var t := []; var low := 0.0
		for r in m.page.find_children("*", "PanelContainer", true, false): if r.has_method("to"): t.append(r.name_l.text); low = maxf(low, r.get_global_rect().end.y)
		print("PAGE ", c, " bottom ", roundi(low), " of ", get_viewport().get_visible_rect().size.y, " ", t); bad += int(low > 1050.0 * m._k() or t.has("موديل الـDLSS") != (c == 6) or t.has("إصدار الـFSR") != (c == 7))
		get_viewport().get_texture().get_image().save_jpg("user://card_%d.jpg" % c, 0.9)
	Prefs.seem = [0, 2, 7, 6]   # RTX 20 / 30: DLSS with AMD's frames
	for c in [0, 6, 7, 2]: Prefs.d.up = c; m._settings(0); await get_tree().process_frame; var has: bool = m.page.find_children("*", "PanelContainer", true, false).any(func(r): return r.has_method("to") and r.name_l.text.ends_with("من AMD")); print("FRAMES ROW ", c, " ", has); bad += int(not has)
	print("RES bad ", bad); get_tree().quit()
