extends Node
# Goes through October Club, the garage studio, the city places, a free drive, a jump, photo mode and a career race. Pictures go to $OUT.
var m: Node
func shot(n: String) -> void:
	for i in 40: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + n + ".png"); print("CLUB %s  %.0f fps  page %s s %d" % [n, Engine.get_frames_per_second(), m.page_name, Time.get_ticks_msec() / 1000])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; seed(7); OS.set_environment("OH_CHECK", "1"); DirAccess.remove_absolute("user://career_test.cfg"); m = load("res://ui/main.tscn").instantiate(); Prefs.read(); Prefs.save_off = true; Wallet.owned = Garage.SPECS.keys(); Wallet.loaded = true; add_child(m)
	Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.car = "evo9"; Prefs.d.tips = 0; DisplayServer.window_set_size(Vector2i(1920, 1080)); var a := OS.get_cmdline_user_args()
	while not m.show_car: await get_tree().process_frame
	if a.has("pages"):
		await shot("menu"); m._garage(m._menu); await shot("garage"); await m.club.home(); await shot("club"); m.club.career(); await shot("career"); m.club.market(); await shot("market"); m.club.tune(true); await shot("tune")
		for i in 4: m.club.visit(i); await shot("place%d" % i)
		m.club.service(); await get_tree().create_timer(0.3).timeout; await shot("service"); m.club.meet(); await shot("meet"); m.club.close_meet(); await shot("home"); m._walk(5); await shot("walk"); m._menu(); await shot("menu2")
	if a.has("drive"):
		Prefs.d.quality = 1; m.club.launch(false, true)
		while not m.race or m.race.clock < 5: await get_tree().process_frame
		await shot("roam"); m.club.photo(); await shot("photo"); m.club.leave_photo(); await m.club.jump(23000.0)
		for i in 200: await get_tree().process_frame
		var r: Racer = m.race.racers[0]; print("CLUB after the jump s %.0f off %.1f" % [r.s, r.off]); await shot("jump"); await m._quit_race(); await shot("after")
		m.club.launch(true, true)
		while not m.race or m.race.clock < 4: await get_tree().process_frame
		await shot("event"); var t := Time.get_ticks_msec()
		while m.race and m.race.state != "done" and Time.get_ticks_msec() - t < 45000: await get_tree().process_frame
		await shot("result")
	m._close()
