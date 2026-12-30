extends Node
# The garage under a finger: drag the row, tap a car, swipe over the car, arrows, buy, take. Args: --phone. Prints TOUCH bad n.
var bad := 0
func ok(what: String, yes: bool) -> void: print("TOUCH %s %s" % ["ok " if yes else "BAD", what]); bad += int(not yes)
func say(e: InputEvent) -> void: Input.parse_input_event(e); Input.flush_buffered_events(); await get_tree().process_frame
func press(at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down; await say(e)
func drag(a: Vector2, b: Vector2) -> void:
	await press(a, true)
	for i in 12: var e := InputEventScreenDrag.new(); e.position = a.lerp(b, (i + 1) / 12.0); e.relative = (b - a) / 12.0; e.screen_relative = e.relative; await say(e)
	await press(b, false); for i in 30: await get_tree().process_frame
func tap(c: Control) -> void: var at := c.get_global_rect().get_center(); await press(at, true); await press(at, false); for i in 30: await get_tree().process_frame
func _ready() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1280, 576)); Prefs.d.full = false
	while not m.show_car: await get_tree().process_frame
	Wallet.owned = ["corolla22", "aveo"]; Wallet.coins = 3000; Prefs.d.car = "corolla22"; m._garage(m._menu); for i in 60: await get_tree().process_frame
	var sc: ScrollContainer = m.page.find_children("*", "ScrollContainer", true, false)[0]; var row := sc.get_child(0); var W := get_viewport().get_visible_rect().size; var title: Label = m.page.find_children("*", "Label", true, false).filter(func(l): return l.text == Garage.SPECS.corolla22.title)[0]
	var get_: Button = m.page.find_children("*", "Button", true, false).filter(func(b): return b.text == "سوق دي")[0]
	var s0 := sc.scroll_horizontal; await drag(sc.get_global_rect().get_center(), sc.get_global_rect().get_center() + Vector2(W.x * 0.3, 0)); ok("drag moves the row %d -> %d" % [s0, sc.scroll_horizontal], absi(sc.scroll_horizontal - s0) > W.x * 0.15); ok("a drag chooses nothing", title.text == Garage.SPECS.corolla22.title)
	var ids := Wallet.kinds().map(func(q): return Wallet.best(q[0]) if Wallet.best(q[0]) != "" else q[0]); var seen: Control = null; var at := -1
	for i in row.get_child_count(): if at < 0 and i > 1 and sc.get_global_rect().encloses(row.get_child(i).get_global_rect()): at = i; seen = row.get_child(i)
	await tap(seen); ok("tap shows %s, not taken" % ids[at], title.text == Garage.SPECS[ids[at]].title and Prefs.d.car == "corolla22")
	var mid := Vector2(W.x * 0.3, W.y * 0.4); await drag(mid, mid + Vector2(W.x * 0.15, 0)); ok("swipe right: the next", title.text == Garage.SPECS[ids[at + 1]].title); await drag(mid, mid - Vector2(W.x * 0.15, 0)); ok("swipe left: back", title.text == Garage.SPECS[ids[at]].title)
	for q in [["‹", 1], ["›", 0]]: await tap(m.page.find_children("*", "Button", true, false).filter(func(b): return b.text == q[0] and b.size.y > 60)[0]); ok("arrow " + q[0], title.text == Garage.SPECS[ids[at + q[1]]].title)
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT") + "/garage_phone.jpg", 0.92)
	await tap(row.get_child(2)); for i in 20: await get_tree().process_frame
	if title.text != Garage.SPECS[ids[2]].title: sc.scroll_horizontal = 100000 if row.get_child(2).get_global_rect().position.x > W.x else 0; for i in 5: await get_tree().process_frame; 
	print("PRICE ", ids[2], " ", Wallet.price(ids[2]), " button ", get_.text)
	Wallet.coins = 1000000; await tap(get_); ok("first tap asks", not Wallet.has(ids[at]) and Prefs.d.car == "corolla22"); var want: String = ids[ids.find(ids[at])] if title.text == Garage.SPECS[ids[at]].title else ids[2]
	await tap(get_); ok("second tap buys and takes " + want, Wallet.has(want) and Prefs.d.car == want); ok("back in the menu", m.page_name == "main")
	# another model of a car that is already the player's: only the difference
	Wallet.owned = ["corolla22", "aveo", "f30"]; Wallet.coins = 100000; Prefs.d.car = "f30"; m._garage(m._menu); for i in 60: await get_tree().process_frame
	var chip := func(id: String) -> Button: return m.page.find_children("*", "Button", true, false).filter(func(b): return b.get_meta("car", "") == id)[0]
	var due := Wallet.value("f80") - Wallet.value("f30"); await tap(chip.call("f80")); var pay: Button = m.page.find_children("*", "Button", true, false).filter(func(b): return b.text == "ادفع الفرق " + m._n(due))[0]
	ok("the model shows, not taken", m.seen[0] == "f80" and Prefs.d.car == "f30"); await tap(pay); ok("asks first", Wallet.coins == 100000 and not Wallet.has("f80")); await tap(pay); ok("the difference is paid, both are his", Wallet.coins == 100000 - due and Wallet.has("f80") and Wallet.has("f30") and Prefs.d.car == "f80")
	print("TOUCH bad ", bad); get_tree().quit()
