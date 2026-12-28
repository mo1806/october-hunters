extends Node
# What each part of the game's own thinking costs, in microseconds a frame: every part is called by hand 60 times in the middle of a race.
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); var a := OS.get_cmdline_user_args(); Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; Prefs.d.quality = 1; Prefs.d.rivals = 5; Prefs.d.traffic = 1; Prefs.d.kind = 0
	while not m.show_car: await get_tree().process_frame
	m._go("solo", true)
	while not m.race: await get_tree().process_frame
	if a.has("--hitch"): await hitch(m)
	while m.race.clock < 12: await get_tree().process_frame
	var r: Race = m.race; var q := {}
	q["race physics"] = [r._physics_process]; q["traffic physics"] = [r.traffic._physics_process]; q["items physics"] = [r.items._physics_process]; q["cars physics"] = r.racers.map(func(x): return x.car._physics_process); q["brains physics"] = r.racers.map(func(x): return x.brain._physics_process)
	q["race process"] = [r._process]; q["items process"] = [r.items._process]; q["people"] = []; q["npc process"] = r.traffic.cars.filter(func(n): return n.live).map(func(n): return n._process); q["voices"] = r.voices.values().map(func(v): return v._process); q["hud"] = [r.huds.values()[0]._process]; q["camera"] = [r.cams.values()[0]._process]
	for x in r.racers:
		for p in [x.car.pilot, x.car.mate]:
			if p: q.people.append(p._process)
	for w in m.world.find_children("*", "", true, false):
		if w.has_method("_process") and w.get_script(): q["world " + w.name.left(18)] = [w._process]
		if w.has_method("_physics_process") and w.get_script(): q["world ph " + w.name.left(18)] = [w._physics_process]
	for w in r.get_children():
		if w is Rear: q["mirror"] = [w._process]
		if w is Steady: q["steady"] = [w._process]
	for k in q:
		await get_tree().physics_frame; var sum := 0
		for i in 20:
			await get_tree().process_frame; var t := Time.get_ticks_usec()
			for f: Callable in q[k]: f.call(1.0 / 60)
			sum += Time.get_ticks_usec() - t
		print("COST %-22s %6d us  (%d)" % [k, sum / 20, q[k].size()])
	get_tree().quit()
func hitch(m: Node) -> void:   # what was going on in every slow frame
	var last := Time.get_ticks_usec()
	while m.race.clock < 1: await get_tree().process_frame
	while m.race.clock < 60 and m.race.state != "done":
		await get_tree().process_frame; var n := Time.get_ticks_usec(); var ms := (n - last) / 1000.0; last = n
		if ms > 40: print("HITCH %.0f ms at %.2f s%.0f  ph %.1f  lines %s  boxes %s fx %s shots %d slicks %d pipelines %s" % [ms, m.race.clock, m.race.racers[0].s, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, m.race.huds.values()[0].lines.map(func(l): return l[0]), m.race.racers.map(func(r): return r.item), m.race.racers.map(func(r): return r.fx.keys()), m.race.items.shots.size(), m.race.items.slicks.size(), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)])
