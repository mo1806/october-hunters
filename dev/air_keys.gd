extends Node
# U and I in a real race of one's own: the keys themselves. Headless, --fixed-fps 60, HOME of its own. Ends with "KEYS bad=0".
var bad := 0
func ok(w: String, y: bool, x: Variant = "") -> void: bad += int(not y); print("ok    " if y else "WRONG ", w, "" if y else "  got: %s" % [x])
func hold(k: Key, n: int) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e)
		for i in (n if d else 5): await get_tree().process_frame
func _ready() -> void:
	Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	Prefs.d.merge({"car": "f80", "trims": {"f80": {"kit": {"air": 1}}}, "kind": 0, "rivals": 0, "traffic": 3, "stage": 0, "quality": 0}, true); Wallet.owned = Garage.SPECS.keys(); m._go("solo")
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var c: Car = m.race.racers[0].car; ok("fitted", c.air > 0.0 and c.air_set == 0.0); await hold(KEY_U, 20); var u := c.air_set; ok("one line says it", m.race.huds[m.race.racers[0]].lines.filter(func(q): return str(q[0]).begins_with("الارتفاع")).size() == 1, m.race.huds[m.race.racers[0]].lines); ok("U lifts while held", u < -0.005 and u > -0.06, u); for i in 40: await get_tree().process_frame
	ok("stays where it was let go", c.air_set == u, c.air_set); await hold(KEY_I, 45); var w := c.air_set; ok("I lowers while held", w > u + 0.02 and w < c.air, w); await hold(KEY_I, 400); ok("down to the ground", is_equal_approx(c.air_set, c.air), c.air_set); await hold(KEY_U, 600); ok("up to the top", is_equal_approx(c.air_set, -Car.AIR_UP), c.air_set); print("KEYS bad=", bad); get_tree().quit()
