extends Node
# Pictures of the menu pages. Args: pages (solo split crew garage lobby set0..3 friends main) and --sky k
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1280, 576) if a.has("--phone") else Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false
	if a.has("--q"): Prefs.d.quality = int(a[a.find("--q") + 1])
	Prefs.apply(m.world, get_viewport()); DisplayServer.window_set_size(Vector2i(1280, 576) if a.has("--phone") else Vector2i(1280, 720))
	for i in 90: await get_tree().process_frame
	Prefs.d.full = false; Prefs.d.vsync = false; Wallet.owned = Garage.SPECS.keys(); Wallet.coins = 12500
	if a.has("--sky"): Prefs.d.sky = int(a[a.find("--sky") + 1])
	for p in a:
		if p.begins_with("--"): break
		if p in ["solo", "split", "crew"]: m._ready_to(p)
		elif p == "way": m._choose("solo")
		elif p == "kind": m._pick_kind("solo")
		elif p == "garage": m._garage(m._menu)
		elif p in Garage.SPECS: Prefs.d.car = p; m._garage(m._menu)
		elif p.begins_with("car:"): Prefs.d.car = p.substr(4); p = "car_" + p.substr(4); m._garage(m._menu)
		elif p.begins_with("mods"): var id: String = p.substr(5); Prefs.d.paint = {"e36": 1, "corolla22": 2, "evo9": 0, "aveo": 3}.get(id, 5); Prefs.d.trims[id] = {"e36": {"art": 1, "rim": 3, "low": 1}, "corolla22": {"art": 5, "rim": 4}, "evo9": {"art": 4, "rim": 6, "low": 2}, "aveo": {"art": 3, "matt": 1, "rim": 1}}.get(id, {"art": 2, "rim": 1}); m._mods(id, m._menu)
		elif p == "plate": Prefs.d.car = "carens"; Prefs.d.plates = ["نبص ٤٦٢٩", "ك ٧"]; m._plate("carens", m._menu); var ed: Array = m.page.find_children("*", "LineEdit", true, false); ed[0].text = "م"; ed[1].text = "7777"; ed[0].text_changed.emit("م"); ed[1].text_changed.emit("7777")
		elif p == "lobby": m.lobby = true; m._lobby()
		elif p == "friends": m._friends()
		elif p == "account": m._account()
		elif p == "account2": Account.title = "صقر 42"; Account.token = "x"; m.acc.say = "كل حاجة محفوظة"; m._account()
		elif p.begins_with("set"): m._settings(int(p.right(1)))
		else: m._menu()
		if a.has("--news"): m.news.info = {"base": "0.5", "n": 1, "size": 12582912}; m.news.state = "new"; m.news.changed.emit()
		for i in 160:
			await get_tree().process_frame
			if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
		print("PAGE %s fps %d mode %d scale %.2f" % [p, Engine.get_frames_per_second(), get_viewport().scaling_3d_mode, get_viewport().scaling_3d_scale]); var g := get_viewport().get_texture().get_image(); g.resize(1280, 576 if a.has("--phone") else 720); g.save_png("user://page_%s.png" % p)
	get_tree().quit()
