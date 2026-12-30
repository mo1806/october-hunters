extends Node
# Walks the menu with real key, pad and mouse events and checks where each one leads.
var m: Node; var bad := 0
func key(k: int) -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func pad(k: int) -> void:
	for d in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = k; e.pressed = d; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func click(c: Control) -> void:
	for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = c.get_global_rect().get_center(); e.global_position = e.position; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func ok(what: String, yes: bool) -> void: print("ok   " if yes else "FAIL ", what, "" if yes else "  page=%s focus=%s" % [m.page_name, get_viewport().gui_get_focus_owner()]); bad += int(not yes)
func f() -> Control: return get_viewport().gui_get_focus_owner()
func buttons(n: Node) -> Array:
	var a := []
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree(): a.append(c)
		a += buttons(c)
	return a
func find(t: String) -> Button:
	for b in buttons(m.page): if t in b.text: return b
	return null
func _ready() -> void:
	Prefs.read(); Prefs.save_off = true; m = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.full = false; DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.show_car: await get_tree().process_frame
	await key(KEY_F24); Prefs.d.rivals = 3; Wallet.owned = Garage.SPECS.keys(); Prefs.d.car = "e36"
	ok("starts on play alone", m.page_name == "main" and f() == find("العب لوحدك"))
	await key(KEY_LEFT); ok("left", f() == find("العب مع صحابك")); await key(KEY_DOWN); ok("down", f() == find("عالم أكتوبر")); await key(KEY_DOWN); ok("down to the row", f() != null and f().get_parent() is HBoxContainer); await key(KEY_UP); await key(KEY_UP); m._menu(); await key(KEY_F24); await key(KEY_ENTER); ok("enter asks how to drive", m.page_name == "way" and f() == m._tiles()[Prefs.d.handling]); await key(KEY_ENTER); ok("enter opens rules", m.page_name == "solo")
	await key(KEY_DOWN); await key(KEY_DOWN); await key(KEY_LEFT); ok("left raises rivals", Prefs.d.rivals == 4); await key(KEY_RIGHT); await key(KEY_RIGHT); ok("right lowers", Prefs.d.rivals == 2)
	for i in 12: if f() != find("ابدأ السباق"): await key(KEY_DOWN)
	ok("reaches start", f() == find("ابدأ السباق")); await key(KEY_ESCAPE); await key(KEY_ESCAPE); ok("esc back", m.page_name == "main")
	await click(find("الجراج")); ok("mouse opens garage", m.page_name == "garage"); await key(KEY_LEFT); await get_tree().process_frame; ok("next car shown, not taken", Prefs.d.car == "e36" and m.seen[0] != "e36"); var want: String = m.seen[0]; await key(KEY_UP); ok("up leaves the strip", f() is PanelContainer)
	await key(KEY_UP); await key(KEY_UP); await key(KEY_UP); var pt: int = Prefs.d.paint; await key(KEY_LEFT); ok("colour changes", Prefs.d.paint != pt); await key(KEY_ESCAPE); ok("esc keeps old car", Prefs.d.car == "e36" and m.page_name == "main" and m.seen[0] == "e36")
	m._garage(m._menu); await key(KEY_F24); await key(KEY_LEFT); await key(KEY_ENTER); ok("enter takes the car", Prefs.d.car == want and m.page_name == "main")
	Prefs.d.car = "e36"; m._garage(m._menu); for i in 5: await get_tree().process_frame
	await key(KEY_TAB); ok("tab: the next model, focus stays", m.seen[0] == "f30" and Prefs.d.car == "e36" and f() is Button); await pad(JOY_BUTTON_LEFT_SHOULDER); ok("shoulder: back", m.seen[0] == "e36"); await key(KEY_TAB); await key(KEY_ENTER); ok("enter takes the model on show", Prefs.d.car == "f30" and m.page_name == "main"); Prefs.d.car = want
	await click(find("الإعدادات")); ok("settings", m.page_name == "set" and m.tab_now == 3); await key(KEY_TAB); ok("tab", m.tab_now == 1); await pad(JOY_BUTTON_RIGHT_SHOULDER); ok("pad shoulder", m.tab_now == 0); await pad(JOY_BUTTON_LEFT_SHOULDER); ok("pad other shoulder", m.tab_now == 1); await pad(JOY_BUTTON_B); ok("pad B back", m.page_name == "main")
	await pad(JOY_BUTTON_DPAD_LEFT); await pad(JOY_BUTTON_A); ok("pad A friends", m.page_name == "friends"); await pad(JOY_BUTTON_A); await pad(JOY_BUTTON_A); ok("pad A online", m.page_name == "lobby" and not m.net.on); await key(KEY_ESCAPE); ok("back to friends", m.page_name == "friends")
	for t in ["شاشة مقسومة", "إنتوا الاتنين في عربية"]: await click(find(t)); await click(find("واقعية")); ok("rules " + t, m.page_name == "solo" and Prefs.d.handling == 1); await click(find("رجوع")); await click(find("رجوع")); ok("back", m.page_name == "friends")
	m.lobby = true; m.net.open(); m._lobby(); for i in 5: await get_tree().process_frame
	ok("room open", m.net.on and find("ابدأ") != null); var fo := f(); for i in 3: await key(KEY_UP)
	m._lobby(); await get_tree().process_frame; await get_tree().process_frame; ok("focus kept when the room redraws", f() != null and f().get_meta("id", "") != "go"); await key(KEY_ESCAPE); ok("leaving closes it", not m.net.on)
	m._menu(); await key(KEY_ENTER); await key(KEY_ENTER); await click(find("ابدأ السباق"))
	for i in 40: await get_tree().process_frame
	ok("race starts", m.race != null); await key(KEY_ESCAPE); ok("pause", get_tree().paused and find("كمّل") != null and f() == find("كمّل"))
	await key(KEY_LEFT); ok("next sign", f() != null and f() != find("كمّل") and f().get_parent() == m.page); await click(find("الإعدادات")); ok("settings in a race", m.page_name == "set" and get_tree().paused and m._tabs().size() == 2 and m.race.huds.values()[0].modulate.a == 0.0); await key(KEY_DOWN); await key(KEY_F24); ok("down shows the pad", m.device == 1); await key(KEY_TAB); ok("tab in a race", m.tab_now == 1); var vol: float = Prefs.d.volume; await key(KEY_LEFT); ok("left is quieter", Prefs.d.volume < vol); await key(KEY_RIGHT); ok("right is louder", is_equal_approx(Prefs.d.volume, vol)); await key(KEY_ESCAPE); ok("esc goes back to the signs", m.page_name == "" and find("كمّل") != null and get_tree().paused)
	if DisplayServer.get_name() != "headless": get_viewport().get_texture().get_image().save_png("user://mp_90_pause.png")
	await key(KEY_ESCAPE); ok("resume", not get_tree().paused and m.race.huds.values()[0].modulate.a == 1.0); await key(KEY_ESCAPE); await click(find("الرئيسية")); await get_tree().process_frame; ok("back to menu", m.race == null and m.page_name == "main")
	# what the menu repair of 2026-12-29 is about
	await click(find("الإعدادات")); m._settings(2); await get_tree().process_frame; var e: LineEdit = m.page.find_children("*", "LineEdit", true, false)[0]; e.grab_focus(); e.text = "اسم جديد"; e.text_changed.emit(e.text); await click(find("الصوت")); ok("a name typed is kept when another page is clicked", Prefs.d.name == "اسم جديد" and m.tab_now == 1); m._menu()
	m.lobby = true; m.net.on = true; m.net.host = true; m.net.id = 1; m.net.people = {1: m.net._me(), 2: {"name": "ب", "car": "e36", "paint": 1, "ride": 0, "look": "sport", "ok": true}}; m._lobby(); await key(KEY_F24)
	var seen_ := {}; for i in 20: seen_[f()] = true; await key(KEY_UP)
	var all: Array = m.page.find_children("*", "PanelContainer", true, false).filter(func(x): return x.has_method("to")); ok("up from start reaches all %d rules" % all.size(), all.size() == 12 and all.all(func(x): return seen_.has(x)))
	m.net.on = false; m.net.host = false; m.net.people = {}; m.lobby = false; m._ready_to("solo"); await key(KEY_DOWN); await key(KEY_DOWN); var was: String = f().name_l.text
	for z in [Vector2i(1280, 720), Vector2i(1024, 768)]:
		DisplayServer.window_set_size(z); for i in 4: await get_tree().process_frame
		var full := get_viewport().get_visible_rect(); var fits := func() -> bool: return buttons(m.page).all(func(b): return full.grow(2).encloses(b.get_global_rect()))
		ok("page follows the window at once %s" % z, fits.call()); await get_tree().create_timer(0.7).timeout; ok("and is laid out again", m.page.scale == Vector2.ONE and fits.call() and f() != null and f().name_l.text == was)
	m._menu(); await m.club.home(); m.club.visit(0); await m._walk(5); await key(KEY_ESCAPE); ok("the walk goes back to the places", m.page_name == "visits"); await key(KEY_ESCAPE); ok("and then the club", m.page_name == "club")
	print("DONE bad=", bad); get_tree().quit()
