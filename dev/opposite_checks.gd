extends SceneTree
# Fixed traffic batches, independent of rendering and real time.
func _init() -> void:
	call_deferred("run")

func run() -> void:
	Prefs.save_off = true
	Prefs.d.quality = 1
	var road := preload("res://dev/crowd_test.gd").Road.new()
	root.add_child(road)
	var traffic := Traffic.new()
	root.add_child(traffic)
	traffic.setup(road, 170, 7, 1)
	traffic.one_in = 0 if OS.get_cmdline_user_args().has("--none") else 10   # the game itself runs with none
	var player := Car.make("evo9", Color.RED, 0.1)
	root.add_child(player)
	traffic.humans.append(player)
	traffic.racers.append(player)
	player.freeze = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.collision_layer = 0
	var compare_distance := OS.get_cmdline_user_args().has("--distance")
	var expected := []
	var bad := 0
	var normal := []
	var sparse := []
	for trial in 12:
		var thin: bool = [false,true,true,false][trial % 4]
		var at := 7000.0 + (trial / 4) * 650
		traffic.sparse_opposite = thin or compare_distance
		traffic.simplify_distant = thin and compare_distance
		for car in traffic.cars: car.away = false
		traffic.by.clear()
		traffic.tick = 1
		player.global_transform = traffic.streams[0].frame(at, 1.8)
		traffic.place[player] = [at, 1.8]
		traffic.rng.seed = 12 + trial / 4
		seed(23 + trial / 4)
		traffic.begin()
		var layout := []
		var opposing := 0
		for car in traffic.cars:
			if not car.live: continue
			if car.path.dir(clampf(car.s, 0, car.path.length)).dot(traffic._heading(player)) < 0: opposing += 1
			else: layout.append([car.index, car.stream, car.lane, car.s, car.v])
		if trial % 4 == 0: expected = [layout, opposing]
		if layout != expected[0] or opposing != ((ceili(expected[1] / 10.0) if traffic.one_in else 0) if thin and not compare_distance else expected[1]): bad += 1
		for car in traffic.reserved:
			if car.live or car.visible or not car.freeze: bad += 1
		for i in 16: await physics_frame
		var times := []
		for i in 90:
			var t := Time.get_ticks_usec()
			await physics_frame
			times.append(Time.get_ticks_usec() - t)
		times.sort()
		var group: Array = sparse if thin else normal
		group.append(times[45])
		print("CPU ",trial," ",thin," us=",times[45]," others=",layout.size()," opposite=",opposing)
	normal.sort()
	sparse.sort()
	print("DISTANCE CHECKS bad=" if compare_distance else "OPPOSITE CHECKS bad=",bad," normal_us=",(normal[2]+normal[3])*0.5," optimized_us=",(sparse[2]+sparse[3])*0.5)
	quit(int(bad > 0))
