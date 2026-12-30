extends "res://ui/main.gd"
# The real menu pages over a still picture, without building the road: every page as a picture and a check of its layout, in seconds.
# Args: [--phone] [--size W H] [names…]. Pictures go to $OUT.
class Still extends Node3D:
	var STAGES: Array = load("res://world/whole.gd").STAGES
	var showcase := false
	var ready_for := 0
	func spot() -> float: return 0.0
	func lane_frame(_a: float, _b: float) -> Transform3D: return Transform3D.IDENTITY
var wrong := 0
func _process(_d: float) -> void: pass
func _studio(_on: bool) -> void: pass
func _preview(_id := "", _force := false) -> void: pass
func _shine() -> void: pass
func _lens() -> void: pass
func _ready() -> void:
	OS.set_environment("OH_CHECK", "1"); var a := OS.get_cmdline_user_args(); var z := Vector2i(1920, 1080)
	if a.has("--size"): var i := a.find("--size"); z = Vector2i(int(a[i + 1]), int(a[i + 2])); for k in 3: a.remove_at(i)
	if a.has("--phone"): a.remove_at(a.find("--phone"))
	get_window().size = z; _pads(); club.m = self; add_child(club); add_child(reports)
	Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.name = "صقر 42"; Prefs.d.car = "carens"; Prefs.d.sky = 5; Prefs.d.kind = 0; Weather.kind = 5; Wallet.coins = 12500; Wallet.loaded = true
	font = FontVariation.new(); font.base_font = load("res://assets/fonts/Cairo.ttf"); font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}; heavy = FontVariation.new(); heavy.base_font = font.base_font; heavy.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	net.name = "Net"; add_child(net); add_child(ui); ui.layer = 5; world = Still.new(); add_child(world)
	var back := CanvasLayer.new(); back.layer = 0; add_child(back); var p := TextureRect.new(); p.texture = load("res://assets/icon/loading.png"); p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; back.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	race = Race.new(); race.cfg = {"mode": "solo"}; var run := race; race = null
	var pages := {"main": _menu, "friends": _friends, "way": _choose.bind("solo"), "solo": _ready_to.bind("solo"), "set0": _settings.bind(0), "set1": _settings.bind(1), "set2": _settings.bind(2), "set3": func(): device = 0; _settings(3), "pad": func(): device = 1; _settings(3), "rider": func(): device = 2; _settings(3), "account": _account, "room": _room, "pause": func(): race = run; _pause(), "rules": func(): race = run; _pause_rules(), "touch": func(): race = run; _pause_touch(), "talk": func(): race = run; net.on = true; net.host = true; _pause_talk(), "pause_net": func(): race = run; net.on = true; _pause()}
	for k: String in pages:
		if not a.is_empty() and not a.has(k): continue
		race = null; net.on = false; pages[k].call()
		for i in 30: await get_tree().process_frame
		_audit(k); get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/%s.webp" % k, true, 0.88); print("page ", k); get_tree().paused = false
	print("LAB bad=", wrong); get_tree().quit()
func _room() -> void:
	lobby = true; net.on = true; net.host = true; net.id = 1; net.code = "KX7Q2"; net.people = {1: net._me()}
	for i in 3: net.people[i + 2] = {"name": ["ديب 17", "نمس 63", "فهد 88"][i], "car": ["e36", "evo9", "aveo"][i], "paint": i + 1, "ride": 0, "look": "sport", "ok": i < 2}
	_lobby()
func _audit(n: String) -> void:
	var full := get_viewport().get_visible_rect()
	for c: Control in page.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree(): continue
		var r := c.get_global_rect(); var s := false; var q: Node = c.get_parent()
		while q and q != page: s = s or q is ScrollContainer; q = q.get_parent()
		if not s and (c is Label or c is BaseButton or c is PanelContainer) and r.size.x > 1 and not full.grow(1).encloses(r): wrong += 1; print("BAD %s past the edge %s %s" % [n, str(c.get("text")).left(30), r])
