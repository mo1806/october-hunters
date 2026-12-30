extends Node
# Closing our own microphone in every place the player can: real B key events, doubled as an Arabic keyboard sends them (لا), in the lobby, in the car, on foot, and the switch of the pause page. The real microphone is used. Headless or not. Ends with "MIC bad=0".
var m: Node; var bad := 0
func ok(w: String, y: bool) -> void: print("ok   " if y else "FAIL ", w); bad += int(not y)
func rest(n := 10) -> void: for i in n: await get_tree().process_frame
func key(k: int) -> void:
	for down in [true, true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); if not down: await rest(8)
func both(where: String) -> void:   # closes and opens again
	var t: Node = m.net.talk; if not t.open: t.start(); await rest()
	print("     ", where, " open=", t.open, " device=", AudioServer.get_input_device_list().size())
	if not t.open: ok(where + ": the microphone opens at all", false); return
	await key(KEY_B); ok(where + ": B closes", not t.open); var a := AudioServer.get_input_frames_available(); await get_tree().create_timer(0.4).timeout; var b := AudioServer.get_input_frames_available(); ok(where + ": nothing is recorded any more", a == b)
	await key(KEY_B); ok(where + ": B opens", t.open)
func _ready() -> void:
	OS.set_environment("OH_CHECK", "1"); Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true
	while not m.show_car: await get_tree().process_frame
	m._gather(); m.net.open(); await rest(20); await both("lobby"); m.net.talk.shut(); m.Gather.set_out(m)
	while not m.race or not m.race.glass: await get_tree().process_frame
	await rest(30); await both("car"); m.race.press("step"); await rest(20); ok("on foot", m.race.foot() != null); await both("foot")
	m._pause(); await rest(); m._pause_talk(); await rest(); var r: Array = m.page.find_children("*", "PanelContainer", true, false).filter(func(x): return x.has_method("to") and x.name_l.text == "المايك بتاعك"); ok("row", r.size() == 1)
	if r.size(): r[0].to(r[0].at + 1); await rest(); ok("pause: the switch closes", not m.net.talk.open); r[0].to(r[0].at + 1); await rest(); ok("pause: the switch opens", m.net.talk.open)
	await both("pause page"); print("MIC bad=", bad); get_tree().quit()
