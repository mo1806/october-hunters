extends Node
# Presses real keys and checks that the game answers.
func key(k: int, on: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e)
func wait(s: float) -> void: await get_tree().create_timer(s, true, true).timeout
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.traffic = 0; Prefs.d.rivals = 1; Prefs.d.mate = false; Prefs.d.car = "evo9"; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.race: await get_tree().process_frame
	var r: Race = m.race; var q := r.racers[0]
	while r.clock < 0.1: await get_tree().process_frame
	key(KEY_W, true); await wait(2.5); print("gas: %.0f km/h, gear %d" % [q.car.speed * 3.6, q.car.gear])
	var o := q.off; key(KEY_A, true); await wait(0.45); key(KEY_A, false); await wait(0.3); print("left: moved %.2f m to the left" % (q.off - o)); o = q.off; key(KEY_D, true); await wait(0.9); key(KEY_D, false); await wait(0.2); print("right: moved %.2f m to the left" % (q.off - o))
	key(KEY_W, false); r.items.give(q, "tomato"); key(KEY_E, true); await wait(0.1); key(KEY_E, false); print("throw: left %d of 3, flying %d" % [q.left, r.items.shots.size()])
	var n := q.car.nitro; key(KEY_W, true); key(KEY_SHIFT, true); await wait(1.0); key(KEY_SHIFT, false); key(KEY_W, false); print("nitro: %.2f -> %.2f" % [n, q.car.nitro])
	var v := q.car.speed; key(KEY_S, true); await wait(1.0); key(KEY_S, false); print("brake: %.0f -> %.0f km/h" % [v * 3.6, q.car.speed * 3.6])
	key(KEY_C, true); await wait(0.1); key(KEY_C, false); print("camera view ", q.brain.view); key(KEY_R, true); await wait(0.1); key(KEY_R, false); print("reset: count %d speed %.0f" % [q.resets, q.car.speed * 3.6])
	key(KEY_ESCAPE, true); await wait(0.1); key(KEY_ESCAPE, false); print("pause: ", get_tree().paused); await wait(0.1); key(KEY_ESCAPE, true); await wait(0.1); key(KEY_ESCAPE, false); print("resumed: ", not get_tree().paused); get_tree().quit()
