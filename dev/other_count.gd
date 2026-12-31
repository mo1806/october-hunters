extends SceneTree
# How many cars drive against us along the whole road: before (service road full) and now. --headless --script res://dev/other_count.gd
func _init() -> void: call_deferred("run")
func run() -> void:
	Prefs.save_off = true; Prefs.d.quality = 1; var road := preload("res://dev/crowd_test.gd").Road.new(); root.add_child(road); var t := Traffic.new(); root.add_child(t); t.setup(road, 170, 7, 1)
	var p := Car.make("evo9", Color.RED, 0.1); root.add_child(p); t.humans.append(p); t.racers.append(p); p.freeze = true; p.process_mode = Node.PROCESS_MODE_DISABLED; print("STREAMS ", t.streams.map(func(q): return [int(q.length), q.lanes]), " cars ", t.cars.size())
	var L: Lane = t.streams[0]; var at := 600.0
	while at < L.length - 900.0:
		t.sparse_opposite = false; for c in t.cars: c.away = false
		p.global_transform = L.frame(at, 1.8); t.place[p] = [at, 1.8]; t.rng.seed = 5; seed(9); t.begin(); var h: Vector3 = t._heading(p); var main := 0; var side := 0; var us := 0
		for c in t.cars:
			if not c.live: continue
			if c.path.dir(clampf(c.s, 0, c.path.length)).dot(h) > 0: us += 1
			elif c.stream == 1: main += 1
			else: side += 1
		print("AT %d  with us %d  other side %d  its service road %d" % [at, us, main, side]); at += 1500.0
	quit()
