extends Node
# A race in which the weather turns: a picture in the middle and at the end of every change, and the grip then. Run with --go solo --auto
func _ready() -> void:
	Prefs.save_off = true; Wallet.loaded = true; Prefs.d.sky = Weather.TURNS; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720)); Prefs.d.full = false; Prefs.d.sky = Weather.TURNS; Prefs.d.quality = 1; Prefs.d.traffic = 0
	while not m.race or m.race.clock < 3.0: await get_tree().process_frame
	var r: Race = m.race; var k := Weather.kind; var n := 0; print("TURN starts with ", Weather.NAMES[k], " cfg ", r.cfg.sky)
	while n < 3:
		r.clock += 30.0; var t := 0.0
		while Weather.kind == k and t < 20.0: await get_tree().process_frame; t += get_process_delta_time()
		k = Weather.kind
		for q in [2.5, 14.0]: await get_tree().create_timer(q).timeout; get_viewport().get_texture().get_image().save_png("user://turn_%d%d.png" % [n, int(q > 5)]); print("TURN to %s grip %.2f wet %.2f clock %.0f fps %d" % [Weather.NAMES[k], Weather.grip(), Weather.soak, r.clock, Engine.get_frames_per_second()])
		n += 1
	print("TURN done"); get_tree().quit()
