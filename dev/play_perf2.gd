extends Node
# What costs script and physics time: switches parts of the running race off one by one.
func ms(n := 26) -> Array:
	for i in 6: await get_tree().process_frame
	var a := Time.get_ticks_usec(); var p0 := Engine.get_physics_frames(); var ph := 0.0
	for i in n: await get_tree().process_frame; ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return [(Time.get_ticks_usec() - a) / 1000.0 / n, float(Engine.get_physics_frames() - p0) / n, ph / n * 1000]
func say(t: String, a: Array) -> void: print("%-26s frame %.1f  steps/frame %.1f  physics-step %.1f" % [t, a[0], a[1], a[2]])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.d.full = false; Prefs.d.vsync = false; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	var r: Race = m.race
	while r.clock < 6: await get_tree().process_frame
	say("racing", await ms())
	var off := func(t: String, a: Array, f: Callable, g: Callable) -> void:
		for n in a: f.call(n)
		say(t, await ms())
		for n in a: g.call(n)
	await off.call("traffic script off", [r.traffic], func(n): n.set_physics_process(false), func(n): n.set_physics_process(true))
	await off.call("npc process off", r.traffic.cars, func(n): n.set_process(false), func(n): n.set_process(true))
	await off.call("car physics script off", r.racers.map(func(q): return q.car), func(n): n.set_physics_process(false), func(n): n.set_physics_process(true))
	await off.call("rivals off", r.racers.map(func(q): return q.brain), func(n): n.set_physics_process(false), func(n): n.set_physics_process(true))
	await off.call("items off", [r.items], func(n): n.set_physics_process(false); n.set_process(false), func(n): n.set_physics_process(true); n.set_process(true))
	await off.call("race off", [r], func(n): n.set_physics_process(false); n.set_process(false), func(n): n.set_physics_process(true); n.set_process(true))
	await off.call("voices off", r.voices.values(), func(n): n.set_process(false), func(n): n.set_process(true))
	await off.call("hud off", r.huds.values(), func(n): n.set_process(false), func(n): n.set_process(true))
	await off.call("world out", [m.world], func(n): n.visible = false, func(n): n.visible = true)
	await off.call("interpolation off", [0], func(_n): get_tree().physics_interpolation = false, func(_n): get_tree().physics_interpolation = true)
	await off.call("all disabled", [r], func(n): n.process_mode = PROCESS_MODE_DISABLED, func(n): n.process_mode = PROCESS_MODE_PAUSABLE)
	get_tree().quit()
