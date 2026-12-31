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
	player.freeze = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.collision_layer = 0
	var bad := 0
	var space := player.get_world_3d().space
	traffic.simplify_distant = true
	traffic.sparse_opposite = true
	player.global_transform = traffic.streams[0].frame(7000, 1.8)
	traffic.place[player] = [7000, 1.8]
	seed(23)
	traffic.begin()
	for i in 24: await physics_frame
	var far := 0
	var candidate: Npc
	for n in traffic.cars:
		if not n.live: continue
		if n.lane_only:
			far += 1
			if PhysicsServer3D.body_get_space(n.get_rid()).is_valid(): bad += 1
			if not n.freeze or n.collision_layer or n.collision_mask or not n.visible: bad += 1
			if n.global_position.distance_to(player.global_position) < 225: bad += 1
			if n.stream == 0 and n.v > 5: candidate = n
		elif n.freeze or n.collision_layer != 4 or n.collision_mask != 2: bad += 1
	if not candidate:
		push_error("No distant car")
		quit(1)
		return
	var pos := candidate.global_position
	for i in 8:
		await physics_frame
		var delta := pos.distance_to(candidate.global_position)
		if delta <= 0.001 or delta > 3: bad += 1
		pos = candidate.global_position
	Npc.eyes.append(pos)
	for i in 5: await physics_frame
	if candidate.freeze or candidate.lane_only or candidate.collision_layer != 4 or candidate.collision_mask != 2: bad += 1
	if PhysicsServer3D.body_get_space(candidate.get_rid()) != space: bad += 1
	Npc.eyes.clear()
	for i in 6: await physics_frame
	if not candidate.lane_only: bad += 1
	player.global_transform = candidate.path.frame(candidate.s - 180, 1.8)
	for i in 6: await physics_frame
	if candidate.lane_only or candidate.freeze or not candidate.live: bad += 1
	traffic.set_physics_process(false)
	candidate.set_lane_only(true)
	candidate.knock(Vector3.RIGHT, candidate.global_position)
	if not candidate.loose or candidate.freeze or candidate.collision_mask != 7: bad += 1
	candidate.rest()
	candidate.enter(traffic.streams[0], 0, 0, 7100)
	candidate.set_lane_only(true)
	candidate.rest()
	candidate.enter(traffic.streams[0], 0, 0, 7100)
	if candidate.lane_only or candidate.freeze or candidate.collision_layer != 4 or candidate.collision_mask != 2: bad += 1
	if PhysicsServer3D.body_get_space(candidate.get_rid()) != space: bad += 1
	print("DISTANCE CHECKS bad=",bad," far=",far)
	quit(int(bad > 0))
