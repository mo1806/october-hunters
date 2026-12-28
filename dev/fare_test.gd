extends Node
# The microbus job driven by the computer, stopping at every stop. Pictures: menu, stop, HUD, results. Args: --fast (headless, no pictures)
var m: Node
func _ready() -> void:
	m = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); var fast := OS.get_cmdline_user_args().has("--fast")
	if not fast: DisplayServer.window_set_size(Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.quality = 1; Prefs.d.traffic = 1; Prefs.d.kind = 4; Prefs.d.view = 0; Prefs.d.tips = 2; Wallet.coins = 0; Prefs.apply(m.world, get_viewport()); m._ready_to("solo")
	for i in 20: await get_tree().process_frame
	pic("menu"); m._go("solo", true); while not m.race or m.race.state != "go": await get_tree().process_frame
	var race: Race = m.race; var r: Racer = race.racers[0]; var f := race.fare; var c := r.car; var b: Node = r.brain; print("stops ", f.stops.map(func(q): return "%d %s %d" % [q.s, q.name, q.wait.size()])); m.last.cfg.auto = false
	var shot := 0; var was := 0; var said := -9.0
	while race.state != "done" and race.clock < 700:
		await get_tree().physics_frame
		var g: float = f.left_to(f.at) if f.at < f.stops.size() - 1 else 9999.0; var need: bool = g < 150 and (f.getting_off(f.at) > 0 or not f.stops[f.at].wait.is_empty()); b.set_physics_process(not need)
		if need:
			var goal := -5.55; var lead := race.lane.at(r.s + 9.0 + c.speed * 0.7, goal); var l := c.to_local(lead); c.steer = clampf(atan2(l.x, -l.z) * 2.2, -1, 1); var free := 99.0
			for n in race.traffic.cars:
				if n.live and n.s > r.s and absf(n.off - r.off) < 2.2: free = minf(free, n.s - r.s - 6.0)
			var v := minf(sqrt(maxf(0, 2 * 4.0 * (g - 1.0))), sqrt(maxf(0.0, 2 * 5.0 * free))); v = minf(v, 24.0); c.throttle = clampf((v - c.speed) * 0.4, 0, 1); c.brake = clampf((c.speed - v) * 0.3, 0, 1); c.nitro_on = false; c.handbrake = v < 0.6 and c.speed < 1.5
			if shot == 0 and g < 60: shot = 1; pic("near")
			if shot == 1 and f.park > 1.1: shot = 2; pic("board")
		else: c.handbrake = false
		if shot == 2 and f.at == 2: shot = 3; pic("drive")
		if f.at != was: was = f.at; print("fps %.0f script %.1f physics %.1f draws %d | " % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)], "%5.1fs stop %d done: aboard %d money %d tips %d lost %d missed %d hurry %.0f" % [race.clock, f.at, f.aboard(), f.money, f.tips, f.lost, f.missed, f.hurry()])
	for i in 20: await get_tree().process_frame
	pic("end"); print("coins ", Wallet.coins, " time ", r.time, " crashes ", r.crashes); get_tree().quit()
func pic(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; var g := get_viewport().get_texture().get_image(); g.resize(1280, 720); g.save_png("user://fare_%s.png" % n)
