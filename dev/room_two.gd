extends Node
# Two copies in one room on this computer: the guest sees the host's rules, sees them change, rides along and gets ready. Args: --first | --second
var m: Node
func until(f: Callable, s := 25.0) -> bool:
	var t := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t > s * 1000: return false
		await get_tree().process_frame
	return true
func ok(w: String, y: bool) -> void: print("ok   " if y else "FAIL ", w)
func has(t: String) -> bool: return m.page.find_children("*", "Label", true, false).any(func(l): return t in l.text)
func _ready() -> void:
	var host := OS.get_cmdline_user_args().has("--first"); Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.name = "صاحب الأوضة" if host else "الضيف"; Prefs.d.rivals = 3; Prefs.d.stage = 1 if host else 4; Prefs.d.kind = 0
	m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true; DisplayServer.window_set_size(Vector2i(960, 540))
	while not m.show_car: await get_tree().process_frame
	m.lobby = true; m._lobby(); var n: Net = m.net
	if host:
		n.open(); ok("host: guest came", await until(func(): return n.people.size() == 2, 50)); await get_tree().create_timer(1.5).timeout
		var r: Array = m.page.find_children("*", "PanelContainer", true, false).filter(func(x): return x.has_method("to") and x.name_l.text == "المنافسين"); r[0].to(6)
		ok("host: page not laid out again by its own change", is_instance_valid(r[0]) and not r[0].is_queued_for_deletion()); ok("host: guest rides with us", await until(func(): return n.people.values().any(func(q): return q.ride == 1))); ok("host: all ready", await until(func(): return has("2 جاهزين")))
		await get_tree().create_timer(1.5).timeout
	else:
		while not n.on or n.people.is_empty(): n.join("127.0.0.1"); await until(func(): return not n.people.is_empty(), 3)
		ok("guest: sees the host's road", await until(func(): return n.on and has("أكتوبر - مول العرب"))); ok("guest: sees the change", await until(func(): return n.people.get(1, {}).get("rules", []).any(func(q): return q[1] == "6") and has("6")))
		for b in m.page.find_children("*", "Button", true, false): if b.text == "اركب معاه": b.pressed.emit(); break
		ok("guest: rides, may go back", await until(func(): return n.ride == 1 and m.page.find_children("*", "Button", true, false).any(func(b): return b.text == "ارجع سواق")))
		n.ok = true; n.update(); ok("guest: ready", await until(func(): return has("2 جاهزين"))); if DisplayServer.get_name() != "headless": get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/two_guest.webp", true, 0.85)
	print("DONE bad=?"); get_tree().quit()
