extends Node
# Every page of the menus as a picture and a check of its layout: things past the edge, plates over each other, words cut, no selection.
# Args: --size W H, then names of pages (none = all). Pictures go to $OUT. Run with a HOME of its own.
var m: Node; var a: PackedStringArray; var tag := ""; var bad := 0
func shot(n: String, wait := 25) -> void:
	for i in wait:
		await get_tree().process_frame
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)   # the screen sleeps or the window is covered
	audit(n)
	get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/%s%s.webp" % [tag, n], true, 0.85)
func say(n: String, s: String) -> void: bad += 1; print("BAD %s%s: %s" % [tag, n, s])
func words(c: Node) -> String: return str(c.get("text")).left(40).replace("\n", " ") if c.get("text") != null else c.get_class()
func in_scroll(c: Node) -> bool:
	while c and c != m.page: if c is ScrollContainer: return true
	else: c = c.get_parent()
	return false
func audit(n: String) -> void:
	if not m.page: say(n, "no page"); return
	var full: Rect2 = get_viewport().get_visible_rect(); var tops := []
	for c: Control in m.page.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or in_scroll(c): continue
		var r := c.get_global_rect()
		if (c is Label or c is BaseButton or c is PanelContainer or c is LineEdit) and r.size.x > 1 and not full.grow(1).encloses(r): say(n, "past the edge %s %s of %s" % [words(c), r, full.size])
		if c is Button and not c.text.is_empty():
			var w := 0.0
			for t in c.text.split("\n"): w = maxf(w, c.get_theme_font("font").get_string_size(t, 0, -1, c.get_theme_font_size("font_size")).x)
			if w > r.size.x: say(n, "button words cut " + words(c))
		if c.get_parent() == m.page and (c is PanelContainer or c is BoxContainer or c is Label or c is Button): tops.append(c)
	for i in tops.size(): for j in range(i + 1, tops.size()):
		var q: Rect2 = tops[i].get_global_rect().intersection(tops[j].get_global_rect())
		if q.size.x > 3 and q.size.y > 10: say(n, "over each other: %s %s and %s %s" % [words(tops[i]), tops[i].get_global_rect(), words(tops[j]), tops[j].get_global_rect()])
	if not Prefs.phone_like() and get_viewport().gui_get_focus_owner() == null and not n in ["set3", "photo"]: say(n, "nothing is selected")
func here(w: int) -> void: Account.title = "صقر 42"; Account.token = "x"; Account.clock = 0.0; Account.clock = Time.get_unix_time_from_system(); Account.start = Account.today() - 3; Account.mask = 3; m.acc.first = false; m.acc.say = "كل حاجة محفوظة"
func want(n: String) -> bool: return a.is_empty() or a.has(n)
func _ready() -> void:
	get_tree().create_timer(75.0).timeout.connect(func(): print("ALL MENUS out of time bad=", bad); get_tree().quit()); process_mode = PROCESS_MODE_ALWAYS; OS.set_environment("OH_CHECK", "1"); a = OS.get_cmdline_user_args(); var z := Vector2i(1920, 1080)
	if a.has("--size"): var i := a.find("--size"); z = Vector2i(int(a[i + 1]), int(a[i + 2])); tag = "%dx%d_" % [z.x, z.y]; for k in 3: a.remove_at(i)
	if a.has("--phone"): tag = "phone_" + tag; a.remove_at(a.find("--phone"))
	Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.name = "صقر 42"; Prefs.d.tips = 1; Prefs.d.res = 0; Prefs.d.quality = 1; Prefs.d.sky = 5; Prefs.d.kind = 0; Prefs.d.car = "carens"; Prefs.d.car2 = "evo9"
	m = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.full = false; Prefs.d.res = 0; Prefs.d.car = "carens"; Prefs.d.sky = 5; Prefs.d.kind = 0; Prefs.d.quality = 1; Prefs.d.name = "صقر 42"
	while not m.show_car: await get_tree().process_frame
	Account.title = ""; Account.token = ""; Wallet.owned = ["corolla22", "aveo", "carens", "evo9"]; Wallet.coins = 12500; Wallet.loaded = true; Prefs.d.car = "carens"; Prefs.d.plates = ["نبص ٤٦٢٩", "ك ٧"]; DisplayServer.window_set_size(z); get_window().size = z
	for i in 20: await get_tree().process_frame
	m._menu(); var pages := {"main": m._menu, "friends": m._friends, "way": m._choose.bind("solo"), "kind": m._pick_kind.bind("solo"), "kind_split": m._pick_kind.bind("split"), "solo": m._ready_to.bind("solo"), "split": m._ready_to.bind("split"), "crew": m._ready_to.bind("crew"), "garage": func(): m.who = 0; m._garage(m._menu), "garage2": func(): m.who = 1; m._garage(m._menu), "mods": func(): m.who = 0; m._mods("carens", m._menu), "plate": func(): m._plate("carens", m._menu),
		"account": m._account, "gift": func(): here(0); m._menu(), "gift_main": func(): here(0); m._menu(); m._gift(), "gift_page": func(): here(0); m._account(), "gift_taken": func(): here(0); m._account(); m._gift(), "account2": func(): Account.title = "صقر 42"; Account.token = "x"; m.acc.say = "كل حاجة محفوظة"; m._account(), "set0": m._settings.bind(0), "set0_nv": func(): Prefs.seem = [0, 2, 7, 6]; Prefs.d.up = 6; m._settings(0), "set0_amd": func(): Prefs.seem = [0, 2, 7]; Prefs.d.up = 7; m._settings(0), "set1": func(): Prefs.seem = []; Prefs.d.up = 0; m._settings(1), "set2": m._settings.bind(2), "set3": m._settings.bind(3),
		"join": func(): m.lobby = true; m._lobby(), "room": people.bind(3), "room8": people.bind(8), "turns": func(): Prefs.d.sky = 6; m._ready_to("solo"), "turns_room": func(): Prefs.d.sky = 6; people(4), "room12": func(): Prefs.d.sky = 5; people(12), "room1": people.bind(1), "guest": func(): people(4); m.net.host = false; m.net.id = 3; m._lobby(), "lost": func(): m.net.stop(); m._lost("صاحب الأوضة قفل اللعبة")}
	for k in pages:
		if not want(k): continue
		pages[k].call(); await shot(k); Account.title = ""; Account.token = ""
	m.net.stop(); m.lobby = false; m.who = 0
	if want("club"): await m.club.home(); await shot("club")
	if want("career"): m.club.career(); await shot("career"); m.club.market(); await shot("market"); m.club.profile.cars["logan"] = 60; m.club.confirm_sale(); await shot("sale"); m.club.tune(true); await shot("tune_paid"); m.club.tune(false); await shot("tune")
	if want("fresh"): m._fresh(); await shot("fresh")
	if want("tune_bmw"): var was: String = Prefs.d.car; Prefs.d.car = "f30"; var w = preload("res://visual/workshop.gd").new(); w.start(m.club, "f30", false, m.club.home); w.switch(7); await shot("tune_bmw", 60); Prefs.d.car = was
	if want("garage_new"): Prefs.d.car = "corolla22"; m.who = 0; m._garage(m._menu); for id: String in ["accent", "lanosh", "p508gt", "k4"]: Wallet.owned.append(id); Prefs.d.car = id; m._garage(m._menu); await shot("garage_" + id, 60)
	if want("garage_kinds"):   # one card for each kind: a model that costs the difference, one of three, one that costs nothing
		m.who = 0; Prefs.d.car = "evo9"; m._garage(m._menu); await shot("garage_kind_own", 60); m.other_model.call(1); await shot("garage_kind_due", 60)
		Wallet.owned.append("f30"); Prefs.d.car = "f30"; Wallet.coins = 60000; m._garage(m._menu); await shot("garage_kind_three", 60); m.other_model.call(1); await shot("garage_kind_three_due", 60); m.other_model.call(1); await shot("garage_kind_free", 60)
	if want("service"): await m.club.home(); m.club.service(); await shot("service", 80)
	if want("meet"): m._gather(); m.net.open(); await shot("meet"); m._leave_room()
	if want("visits"): await m.club.home(); m.club.visit(0); await shot("visits"); m._walk(5); await shot("walk"); m._menu()
	if want("race"): await race()
	if want("roam"): await roam()
	if a.has("nine"):   # split screen with seven rivals: a table longer than its place
		Prefs.d.rivals = 7; Prefs.d.traffic = 0; await go(m._go.bind("split")); ends(false); await shot("results_nine"); var sc: Array = m.page.find_children("*", "ScrollContainer", true, false); sc[0].grab_focus()
		for i in 6: var e := InputEventAction.new(); e.action = "ui_down"; e.pressed = true; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
		print("NINE moved ", sc[0].scroll_vertical, " focus after ", get_viewport().gui_get_focus_owner()); await shot("results_nine_down")
	print("ALL MENUS bad=", bad); get_tree().quit()
func people(n: int) -> void:
	m.net.stop(); m.lobby = true; m.net.on = true; m.net.host = true; m.net.id = 1; m.net.people = {1: m.net._me()}; m.net.code = "KX7Q2"; m.net.code_note = "ابعت الكود لصحابك"; m.net.people = {1: m.net.people.get(1, {"name": "صقر 42", "car": "carens", "paint": 1, "ride": 0, "look": "sport", "ok": true})}
	for i in n - 1: m.net.people[i + 2] = {"name": ["ديب 17", "نمس 63", "فهد 88", "غزال 90", "صقر الجيزة 12", "حودة", "كيمو"][i % 7], "car": ["e36", "lancermid", "carens", "evo9", "aveo", "corolla22", "e36"][i % 7], "paint": i % 5, "ride": 2 if i == 1 else 0, "look": "sport", "ok": i < 2}
	m._lobby()
func go(f: Callable) -> void:
	f.call()
	while not m.race or m.race.clock < 3: await get_tree().process_frame
func race() -> void:
	Prefs.d.rivals = 7; Prefs.d.traffic = 0; await go(m._go.bind("solo")); m._pause(); await shot("pause"); m._resume()
	if Prefs.phone_like(): m._pause(); m._pause_touch(); await shot("pause_touch"); m._resume()
	m.club.photo(); await shot("photo"); m.club.leave_photo()
	if want("ends"): await m._quit_race(); return
	ends(false); await shot("results"); m._launch(m.last.cfg, m.last.list); while not m.race or m.race.clock < 3: await get_tree().process_frame
	m.last.cfg["cup"] = {"of": 3, "at": 1, "pts": {}}; ends(true); await shot("results_cup"); await m._quit_race(); await shot("after_race")
func roam() -> void:
	Prefs.d.traffic = 0; await go(m.club.launch.bind(false)); m._pause(); await shot("pause_roam"); m.club.map_page(); await shot("map"); m._resume(); m.fuel.open(); await get_tree().create_timer(4.0).timeout; await shot("fuel"); m.fuel.close(); await m._quit_race()
	await go(m.club.launch.bind(true)); ends(false); await shot("results_career"); await m._quit_race(); await shot("after_career")
func ends(_c: bool) -> void:   # the table as after a finished race
	var i := 0
	for r in m.race.racers: i += 1; r.place = i; r.time = 143.2 + i * 3.1; r.best = i; r.score = 5400
	m._results()
