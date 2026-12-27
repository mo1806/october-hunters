extends Node3D
# Every driveable car thrown at both barriers: 4 angles, 4 speeds. Nobody may get out or stay stuck. Then the 3-second rule, then the no-damage rule.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); while await w.built < 1.0: pass
	for i in 5: await get_tree().process_frame
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars"); var ids := Garage.SPECS.keys(); var bad := 0; var n := 0; var worst := 0.0; var L := Lane.make(Array(w.rt), 4, 0.1); var cars := []
	for k in ids.size() * 16:
		var c := Car.make(ids[k % ids.size()], Color.RED); c.collision_mask = 1; c.collision_layer = 0; add_child(c); var side := 1.0 if k % 2 else -1.0; var ang: float = deg_to_rad([8.0, 25.0, 50.0, 85.0][(k / ids.size()) % 4]); var v: float = [15.0, 30.0, 45.0, 56.0][(k / ids.size()) / 4]
		var s := 200.0 + (k * 37) % 5400; var f := L.frame(s, side * 2.0); f.origin.y = 0.16; f.basis = Basis(Vector3.UP, side * ang) * f.basis; c.put(f, v); c.throttle = 1.0; c.crashed.connect(func(_a, _b, _c, _d): pass); cars.append([c, s, v, ang, 0.0])
	for i in 240:
		await get_tree().physics_frame
		for q in cars:
			var p := L.find(q[0].global_position, q[1]); q[1] = p.x; q[4] = maxf(q[4], absf(p.y)); q[0].steer = clampf(-p.y * 0.0, -1, 1)
	for q in cars:
		n += 1; worst = maxf(worst, q[4])
		if q[4] > 9.0 or q[0].global_position.y > 3.0 or q[0].global_position.y < -0.5: bad += 1; print("RAIL OUT ", q[0].id, " v%.0f a%.0f off %.1f y %.1f" % [q[2], rad_to_deg(q[3]), q[4], q[0].global_position.y])
		elif q[3] < 0.5 and q[2] > 20 and q[0].linear_velocity.length() < q[2] * 0.45: print("RAIL SLOW ", q[0].id, " v%.0f a%.0f now %.1f" % [q[2], rad_to_deg(q[3]), q[0].linear_velocity.length()])
		q[0].queue_free()
	print("RAILS hits %d out %d furthest %.2f" % [n, bad, worst])
	var r := Race.new(); add_child(r); var list := []
	for i in 2: list.append({"name": "R%d" % i, "human": i == 0, "car": ids[i], "paint": i})
	r.setup(w, {"seed": 7, "traffic": 0, "damage": false}, list); r.start()
	while r.state != "go": await get_tree().physics_frame
	var me: Racer = r.racers[0]; me.brain.set_physics_process(false); me.brain.set_process(false)
	for why in ["against", "out"]:
		var f := L.frame(1500.0, 0.0 if why == "against" else 30.0); f.origin.y = 0.3
		if why == "against": f.basis = Basis(Vector3.UP, PI) * f.basis
		me.s = 1500.0; me.car.put(f, 14.0 if why == "against" else 0.0); var c0 := me.resets; var t0 := r.clock
		while me.resets == c0 and r.clock < t0 + 8:
			await get_tree().physics_frame
			if why == "against": me.car.linear_velocity = -L.dir(me.s) * 14.0; me.car.steer = 0
		print("AWAY %s: back after %.2f s, now off %.1f facing %.2f" % [why, r.clock - t0, me.off, -me.car.global_basis.z.dot(L.dir(me.s))])
	for i in 20: me.car.hit(me.car.to_global(Vector3(0.8, 0.5, -2)), me.car.global_basis * Vector3(-4, 0, 12.0), null)
	print("TOUGH health %.2f dents %d pull %.3f" % [me.car.health, me.car.dents.size(), me.car.pull]); get_tree().quit()
