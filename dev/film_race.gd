extends Node
# A short race near the end of the road, then its replay. Pictures every second of the replay, the win picture, and the radio with made up songs.
func _ready() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720)); var a := OS.get_cmdline_user_args()
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.quality = 1; Prefs.d.rivals = 4; Prefs.d.kind = 0; Prefs.d.traffic = 1; Prefs.d.car = "evo9"; Prefs.d.view = 0; Prefs.d.sky = int(a[a.find("--sky") + 1]) if a.has("--sky") else 0; Prefs.apply(m.world, get_viewport())
	print("radio folder ", Radio.folder()); print(Radio.now.step()); print(Radio.now.step()); print(Radio.now.step()); print("songs ", Radio.now.songs)
	m._go("solo", true)
	while not m.race or m.race.state != "done": await get_tree().process_frame
	for i in 20: await get_tree().process_frame
	pic("end"); print("marks ", m.race.film.marks.size(), " frames ", m.race.film.times.size()); m._again(); print("clips ", m.race.film.clips.map(func(c): return "%s %.1f" % [c.kind, c.mid])); var n := 0; var t0 := Time.get_ticks_msec(); var f: Replay = m.race.film; Replay.to = ProjectSettings.globalize_path("user://film")
	while not f.held and Time.get_ticks_msec() - t0 < 60000:
		var w := Time.get_ticks_msec()
		while Time.get_ticks_msec() - w < 1300: await get_tree().process_frame
		pic("%02d" % n); n += 1
	print("saved ", await f.photo()); f.at = 99; f.over.emit()
	for i in 10: await get_tree().process_frame
	pic("back"); get_tree().quit()
func pic(n: String) -> void: var g := get_viewport().get_texture().get_image(); g.resize(960, 540); g.save_jpg("user://film_%s.jpg" % n)
