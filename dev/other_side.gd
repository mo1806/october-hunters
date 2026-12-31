extends SceneTree
# What the cars of the other side cost: all of them, every tenth, none. Same places, taken in turns so that other work on the computer hits all three alike.
# headless --fixed-fps 60 --script res://dev/other_side.gd
func _init() -> void: call_deferred("run")
func run() -> void:
	Prefs.save_off = true; Prefs.d.quality = 1; var road := preload("res://dev/crowd_test.gd").Road.new(); root.add_child(road); var t := Traffic.new(); root.add_child(t); t.setup(road, 170, 7, 1)
	var p := Car.make("evo9", Color.RED, 0.1); root.add_child(p); t.humans.append(p); t.racers.append(p); p.freeze = true; p.process_mode = Node.PROCESS_MODE_DISABLED; p.collision_layer = 0; t.simplify_distant = true
	var got := {0: [], 10: [], 99: []}; var n := {0: 0, 10: 0, 99: 0}; var ours := {0: 0, 10: 0, 99: 0}
	for round_ in 6:
		var turn := [99, 10, 0]; if round_ % 2: turn.reverse()
		for k: int in turn:
			var at := 7000.0 + (round_ / 2) * 650; t.sparse_opposite = k != 99; t.one_in = k; for c in t.cars: c.away = false
			t.by.clear(); t.tick = 1; p.global_transform = t.streams[0].frame(at, 1.8); t.place[p] = [at, 1.8]; t.rng.seed = 12 + round_ / 2; seed(23 + round_ / 2); t.begin(); var h: Vector3 = t._heading(p)
			for c in t.cars: if c.live: var with: bool = c.path.dir(clampf(c.s, 0, c.path.length)).dot(h) > 0; n[k] += int(not with); ours[k] += int(with)
			for i in 16: await physics_frame
			var ms := []
			for i in 80: var u := Time.get_ticks_usec(); await physics_frame; ms.append(Time.get_ticks_usec() - u)
			ms.sort(); got[k].append(ms[40])
	for k in [99, 10, 0]: got[k].sort(); print("SIDE one_in=%d  against us %d  with us %d  ms %.2f" % [k, n[k] / 6, ours[k] / 6, (got[k][2] + got[k][3]) / 2000.0])
	quit()
