extends Node
# After a race on a phone: the best moments with a finger, and out of them again. Run with --phone. Picture to OUT.
func _ready() -> void:
	Prefs.save_off = true; Wallet.loaded = true; var m = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.full = false
	while not m.show_car: await get_tree().process_frame
	Prefs.d.rivals = 0; Prefs.d.traffic = 0; Prefs.d.kind = 0; Prefs.d.stage = 0; m._go("solo", true)
	while not m.race or m.race.clock < 4.0: await get_tree().process_frame
	m.race._finish(m.race.racers[0], m.race.clock); while m.race.state != "done": await get_tree().process_frame
	for how in ["button", "back"]:
		m._again(); await get_tree().create_timer(5.5).timeout; var f: Replay = m.race.film
		if how == "button" and OS.get_environment("OUT") != "": get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT") + "/replay.jpg")
		print("REPLAY held ", f.held, " pads hidden ", not m.pads.visible)
		if how == "button":
			var b: Button = f.layer.find_children("*", "Button", true, false).filter(func(x): return x.text == "رجوع" and x.is_visible_in_tree())[-1]; var p := b.get_global_rect().get_center()
			for d in [true, false]: var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = d; Input.parse_input_event(e); await get_tree().create_timer(0.1).timeout
		else: m.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await get_tree().process_frame; await get_tree().process_frame; print("REPLAY ", "ok   " if m.page and m.page.visible and not f.is_processing() else "FAIL ", how)
	m._close()
