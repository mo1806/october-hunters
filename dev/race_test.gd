extends Node3D
# A whole race with nobody at the wheel. Args: rivals, traffic, seconds. Prints how it went.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[0]) if a.size() else 5; var tr := int(a[1]) if a.size() > 1 else 70; var lim := float(a[2]) if a.size() > 2 else 260.0
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	var num := func(k: String, d: float) -> float: return float(a[a.find(k) + 1]) if a.has(k) else d
	var stage := int(num.call("--stage", 0)); if stage: await w.show_stage(stage)
	for i in 5: await get_tree().process_frame
	var ids: Array = Array(a[a.find("--cars") + 1].split(",")) if a.has("--cars") else Garage.SPECS.keys(); var list := []
	for i in n + 1: list.append({"name": "R%d" % i, "human": i == 0, "car": ids[i % ids.size()], "paint": i % 9})
	var chase := a.has("--chase")
	if chase:
		for i in 3: list.append({"name": "COP%d" % i, "human": false, "cop": true, "car": ["corolla22", "logan", "lancermid"][i], "paint": 1})
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	if a.has("--rain"): Weather.apply(w, 4)
	var r := Race.new(); add_child(r); r.setup(w, {"seed": int(a[3]) if a.size() > 3 and a[3].is_valid_int() else 7, "traffic": tr, "auto": true, "chase": chase, "stage": stage, "from": num.call("--from", 135.0), "throws": not a.has("--nothrow"), "bump": int(num.call("--bump", 0))}, list); r.start()
	if a.has("--hurt"):
		for q in r.racers: q.car.health = 0.4
	var t0 := Time.get_ticks_msec(); var f0 := Engine.get_physics_frames(); var knocks := [0]; r.traffic.knocked.connect(func(_n): knocks[0] += 1)
	for q in r.racers:
		q.car.crashed.connect(func(sp, _a, o, _d): if sp > 2.0: print("  hit %.1fs %s %s s%.0f o%.1f %.0fkm/h dv%.1f with %s goal %.1f free %.0f" % [r.clock, q.name, q.info.car, q.s, q.off, q.car.speed * 3.6, sp, o.name if o else "?", q.brain.goal, q.brain.free]))
	var seen := {}; var idle := {}
	r.over.connect(func(): r.clock = 1e6); var say := 20.0
	while r.clock < lim:
		await get_tree().physics_frame
		for q in r.racers:
			if q.resets != seen.get(q.name, 0): seen[q.name] = q.resets; print("  RESET %.1fs %s s%.0f o%.1f" % [r.clock, q.name, q.s, q.off])
		for q in r.racers:   # who stands still, and what is in the way
			idle[q.name] = idle.get(q.name, 0.0) + 1.0 / 60 if absf(q.car.speed) < 1.5 and r.clock > 5 and q.time == 0 else 0.0
			if idle[q.name] > 2.0:
				idle[q.name] = -6.0; var near := []
				for n2 in r.traffic.cars + r.racers.map(func(z): return z.car):
					if n2 != q.car and n2.visible and n2.global_position.distance_to(q.car.global_position) < 9.0: var l: Vector3 = q.car.to_local(n2.global_position); near.append("%s ahead %.1f side %.1f v%.1f%s" % [n2.name, -l.z, l.x, n2.linear_velocity.length() if n2 is Car or n2.loose else n2.v, " loose" if n2 is Npc and n2.loose else ""])
				print("  STOPPED %.0fs %s %s s%.0f o%.1f stuck%.1f thr%.2f br%.2f free%.1f goal%.1f back%.1f touch%d fx%s | " % [r.clock, q.name, q.info.car, q.s, q.off, q.stuck, q.car.throttle, q.car.brake, q.brain.free, q.brain.goal, q.brain.back_t, q.car.touching, q.fx.keys()], near)
		if int(r.clock * 60) in [60, 180, 420]:
			for q in r.racers: print("  @%.1f %s %s s%.0f v%.1f thr%.2f br%.2f hb%s gear%d rpm%.0f free%.0f lead%.1f goal%.1f y%.2f cut%.2f back%.1f" % [r.clock, q.name, q.info.car, q.s, q.car.speed, q.car.throttle, q.car.brake, q.car.handbrake, q.car.gear, q.car.rpm, q.brain.free, q.brain.lead_v, q.brain.goal, q.car.position.y, q.car.power_cut, q.brain.back_t])
		if r.clock > say:
			say += 20.0; var live := 0; var loose := 0
			for q in r.traffic.cars: live += int(q.live); loose += int(q.loose)
			print("t %3.0f  live %d loose %d  " % [r.clock, live, loose], r.racers.map(func(q): return "%s s%.0f o%.1f %.0fkm/h h%.2f r%d%s" % [q.name, q.s, q.off, q.car.speed * 3.6, q.car.health, q.resets, " T%.1f" % q.time if q.time > 0 else " HELD%.1f" % q.held if q.held > 0 else ""]))
	var ms := Time.get_ticks_msec() - t0; var fr := Engine.get_physics_frames() - f0
	print("lifted %d" % r.sunk); print("lane changes %d" % r.traffic.moves); print("END knocks %d  %.2f ms per physics step" % [knocks[0], float(ms) / fr])
	for q in r.racers: print("%s %s place %d time %.1f s %.0f crashes %d resets %d best combo %d score %d" % [q.name, q.info.car, q.place, q.time, q.s, q.crashes, q.resets, q.best, q.score])
	get_tree().quit()
