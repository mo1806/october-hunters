extends Node
# Who holds the picture rate back: real frames on the screen while parts of the game's thinking are stopped.
func fps(sec := 2.5) -> String:
	for i in 10: await get_tree().process_frame
	var t := Time.get_ticks_usec(); var f := Engine.get_frames_drawn(); var pr := 0.0; var ph := 0.0; var n := 0
	while Time.get_ticks_usec() - t < sec * 1e6: await get_tree().process_frame; pr += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); n += 1
	return "%.1f ms a picture, process %.1f, physics tick %.1f" % [(Time.get_ticks_usec() - t) / 1000.0 / (Engine.get_frames_drawn() - f), pr / n * 1000, ph / n * 1000]
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.save_off = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); var a := OS.get_cmdline_user_args(); Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; Prefs.d.quality = int(a[a.find("--q") + 1]) if a.has("--q") else 1; Prefs.d.steady = false; DisplayServer.window_set_size(Vector2i(1920, 1080))
	for q in [["rivals", "--rivals"], ["traffic", "--crowd"], ["kind", "--kind"]]:
		if a.has(q[1]): Prefs.d[q[0]] = int(a[a.find(q[1]) + 1])
	while not m.race: await get_tree().process_frame
	while m.race.clock < 5: await get_tree().process_frame
	print("WHO focused %s window %s" % [DisplayServer.window_is_focused(), DisplayServer.window_get_size()])
	print("WHO playing            ", await fps())
	Rear.now.set_process(false); print("WHO no mirror           ", await fps()); Rear.now.set_process(true)
	get_tree().paused = true; print("WHO all stopped         ", await fps())
	get_viewport().disable_3d = true; print("WHO stopped, no 3D      ", await fps()); get_viewport().disable_3d = false
	get_tree().paused = false
	m.race.process_mode = PROCESS_MODE_DISABLED; print("WHO race stopped        ", await fps()); m.race.process_mode = PROCESS_MODE_INHERIT
	m.race.visible = false; print("WHO cars not drawn      ", await fps()); m.race.visible = true
	for r in m.race.racers.slice(1): r.car.visible = false
	print("WHO rivals hidden       ", await fps())
	for r in m.race.racers.slice(1): r.car.visible = true
	for r in m.race.racers.slice(1): r.car.set_physics_process(false)
	print("WHO rival wheels off    ", await fps())
	for r in m.race.racers.slice(1): r.car.set_physics_process(true); r.brain.set_physics_process(false)
	print("WHO rival brains off    ", await fps())
	for r in m.race.racers.slice(1): r.brain.set_physics_process(true); r.car.pilot.set_process(false); r.car.mate.set_process(false) if r.car.mate else null
	print("WHO rival people still  ", await fps())
	for r in m.race.racers.slice(1): r.car.pilot.set_process(true); r.car.mate.set_process(true) if r.car.mate else null
	for v in m.race.voices.values(): v.process_mode = PROCESS_MODE_DISABLED
	print("WHO voices off          ", await fps())
	print("WHO playing again       ", await fps())
	get_tree().quit()
