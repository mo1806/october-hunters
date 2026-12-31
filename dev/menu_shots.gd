extends Node
# Every menu page as a picture. Args: width height, pages…
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.name = "صقر 42"; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); get_window().size = Vector2i(int(a[0]), int(a[1])); Prefs.d.full = false
	while not m.show_car: await get_tree().process_frame
	get_window().size = Vector2i(int(a[0]), int(a[1]))
	var pages := {"fresh": m._fresh, "main": m._menu, "friends": m._friends, "solo": func(): m._ready_to("solo"), "split": func(): m._ready_to("split"), "garage": func(): m._garage(m._menu), "set0": func(): m._settings(0), "set1": func(): m._settings(1), "set2": func(): m._settings(2), "set3": func(): m._settings(3), "join": func(): m.lobby = true; m._lobby(), "room": _room.bind(m), "guest": func(): m.net.host = false; m.net.id = 3; m._lobby()}
	for k in (a.slice(2) if a.size() > 2 else pages.keys()):
		pages[k].call()
		for i in 70: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://mp_%02d_%s.png" % [pages.keys().find(k), k]); print("page ", k)
	get_tree().quit()
func _room(m: Node) -> void:
	m.lobby = true; m.net.open(); m.net._routed("41.32.8.9", null)
	for i in 3: m.net.people[i + 2] = {"name": ["ديب 17", "نمس 63", "فهد 88"][i], "car": ["e36", "e36", "carens"][i], "paint": i + 1, "ride": 2 if i == 1 else 0, "look": "sport", "ok": i < 2}
	m._lobby()
