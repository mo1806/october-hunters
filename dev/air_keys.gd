extends Node
# U and I in a real race of one's own: the keys themselves. Headless, --fixed-fps 60, HOME of its own. Ends with "KEYS bad=0".
var bad := 0
func ok(w: String, y: bool, x: Variant = "") -> void: bad += int(not y); print("ok    " if y else "WRONG ", w, "" if y else "  got: %s" % [x])
func tap(k: Key) -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e); for i in 6: await get_tree().process_frame
func _ready() -> void:
	Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	Prefs.d.merge({"car": "f80", "trims": {"f80": {"kit": {"air": 1}}}, "kind": 0, "rivals": 0, "traffic": 3, "stage": 0, "quality": 0}, true); Wallet.owned = Garage.SPECS.keys(); m._go("solo")
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var c: Car = m.race.racers[0].car; ok("fitted", c.air > 0.0 and c.air_at == 1); await tap(KEY_U); ok("U lifts", c.air_at == 2, c.air_at); await tap(KEY_U); ok("not higher", c.air_at == 2, c.air_at)
	await tap(KEY_I); await tap(KEY_I); ok("I lowers twice", c.air_at == 0, c.air_at); await tap(KEY_I); ok("not lower", c.air_at == 0, c.air_at); await tap(KEY_U); ok("U back to driving", c.air_at == 1, c.air_at); print("KEYS bad=", bad); get_tree().quit()
