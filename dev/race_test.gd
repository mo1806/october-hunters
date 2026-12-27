extends Node3D
# A whole race with nobody at the wheel. Args: rivals, traffic, seconds. Prints how it went.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[0]) if a.size() else 5; var tr := int(a[1]) if a.size() > 1 else 70; var lim := float(a[2]) if a.size() > 2 else 260.0
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); await w.built
	while w.get_child_count() < 200: await w.built
	for i in 5: await get_tree().process_frame
	var ids := Garage.SPECS.keys(); var list := []
	for i in n + 1: list.append({"name": "R%d" % i, "human": i == 0, "car": ids[i % ids.size()], "paint": i % 9})
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": tr, "auto": true}, list); r.start(); var t0 := Time.get_ticks_msec(); var f0 := Engine.get_physics_frames(); var knocks := [0]; r.traffic.knocked.connect(func(_n): knocks[0] += 1)
	for q in r.racers:
		q.car.crashed.connect(func(sp, _a, o, _d): if sp > 2.0: print("  hit %.1fs %s %s s%.0f o%.1f %.0fkm/h dv%.1f with %s goal %.1f free %.0f" % [r.clock, q.name, q.info.car, q.s, q.off, q.car.speed * 3.6, sp, o.name if o else "?", q.brain.goal, q.brain.free]))
	var seen := {}
	r.over.connect(func(): r.clock = 1e6); var say := 20.0
	while r.clock < lim:
		await get_tree().physics_frame
		for q in r.racers:
			if q.resets != seen.get(q.name, 0): seen[q.name] = q.resets; print("  RESET %.1fs %s s%.0f o%.1f" % [r.clock, q.name, q.s, q.off])
		if int(r.clock * 60) in [60, 180, 420]:
			for q in r.racers: print("  @%.1f %s %s s%.0f v%.1f thr%.2f br%.2f hb%s gear%d rpm%.0f free%.0f lead%.1f goal%.1f y%.2f cut%.2f back%.1f" % [r.clock, q.name, q.info.car, q.s, q.car.speed, q.car.throttle, q.car.brake, q.car.handbrake, q.car.gear, q.car.rpm, q.brain.free, q.brain.lead_v, q.brain.goal, q.car.position.y, q.car.power_cut, q.brain.back_t])
		if r.clock > say:
			say += 20.0; var live := 0; var loose := 0
			for q in r.traffic.cars: live += int(q.live); loose += int(q.loose)
			print("t %3.0f  live %d loose %d  " % [r.clock, live, loose], r.racers.map(func(q): return "%s s%.0f o%.1f %.0fkm/h h%.2f r%d%s" % [q.name, q.s, q.off, q.car.speed * 3.6, q.car.health, q.resets, " T%.1f" % q.time if q.time > 0 else ""]))
	var ms := Time.get_ticks_msec() - t0; var fr := Engine.get_physics_frames() - f0
	print("lifted %d" % r.sunk); print("END knocks %d  %.2f ms per physics step" % [knocks[0], float(ms) / fr])
	for q in r.racers: print("%s %s place %d time %.1f s %.0f crashes %d resets %d best combo %d score %d" % [q.name, q.info.car, q.place, q.time, q.s, q.crashes, q.resets, q.best, q.score])
	get_tree().quit()
