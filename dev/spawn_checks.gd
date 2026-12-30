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
	var player := Car.make("evo9", Color.RED, 0.1)
	root.add_child(player)
	traffic.humans.append(player)
	traffic.racers.append(player)
	var times := []
	var signatures := []
	var bad := 0
	for i in 15:
		var at := 1500.0 + (i % 5) * 800
		player.global_transform = traffic.streams[0].frame(at, 1.8)
		traffic.place[player] = [at, 1.8]
		traffic.rng.seed = 7 + i % 5
		seed(23 + i % 5)
		var start := Time.get_ticks_usec()
		traffic.begin()
		times.append(Time.get_ticks_usec() - start)
		var layout := []
		for car in traffic.cars:
			if car.live: layout.append([car.index, car.stream, car.lane, car.s, car.v])
		var signature := hash([layout, traffic.rng.state])
		if layout.is_empty() or (i >= 5 and signature != signatures[i % 5]): bad += 1
		signatures.append(signature)
	times.sort()
	print("SPAWN median_us=", times[7], " layouts=", signatures.slice(0, 5), " bad=", bad)
	traffic.free()
	player.free()
	road.free()
	quit(int(bad > 0))
