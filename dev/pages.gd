extends Node
# Pictures of the menu pages. Args: pages (solo split crew garage lobby set0..3 friends main) and --sky k
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.d.vsync = false; Wallet.owned = Garage.SPECS.keys(); Wallet.coins = 12500
	if a.has("--sky"): Prefs.d.sky = int(a[a.find("--sky") + 1])
	for p in a:
		if p == "--sky": break
		if p in ["solo", "split", "crew"]: m._ready_to(p)
		elif p == "garage": m._garage(m._menu)
		elif p == "lobby": m.lobby = true; m._lobby()
		elif p == "friends": m._friends()
		elif p.begins_with("set"): m._settings(int(p.right(1)))
		else: m._menu()
		for i in 45: await get_tree().process_frame
		var g := get_viewport().get_texture().get_image(); g.resize(1280, 720); g.save_png("user://page_%s.png" % p)
	get_tree().quit()
