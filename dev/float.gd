extends Node3D
# How planted each car is: hands off at 150 km/h (or 92% of its top speed), then a lane change and hands off again. "-- 0/4" = every fourth car, --easy = arcade.
# wander: metres it leaves its line by itself; swing: degrees the nose goes past straight after the lane change; settle: seconds until quiet; lean: degrees of body roll
func _ready() -> void:
	var g := StaticBody3D.new(); var c := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(30000, 10, 30000); c.shape = gb; g.add_child(c); add_child(g); g.position.y = -5; var a := OS.get_cmdline_user_args(); var ids: Array = Garage.SPECS.keys(); var kit := {}
	for q in a:
		if q.contains("/"): var part := int(q.get_slice("/", 0)); var of := int(q.get_slice("/", 1)); ids = range(ids.size()).filter(func(i): return i % of == part).map(func(i): return ids[i])
		if q.begins_with("kit="): for w in q.substr(4).split(","): kit[w.get_slice(":", 0)] = int(w.get_slice(":", 1))
	var cars := []; var o := []
	for i in ids.size():
		var k := Car.make(ids[i], Color.RED); k.easy = a.has("--easy"); k.road_yaw = 0.0 if k.easy else NAN; add_child(k); var v := minf(41.7, k.spec.top / 3.6 * 0.92)
		if kit.size(): var C := preload("res://visual/custom.gd"); C.apply(k, C.normalize(kit), 100)
		k.put(Transform3D(Basis(), Vector3(i * 200, 0.08, 9000)), v); cars.append([k, v]); o.append({"wander": 0.0, "swing": 0.0, "settle": 0.0, "lean": 0.0, "st": 0, "x": 0.0, "bad": false})
	for n in 60 * 26:
		await get_tree().physics_frame
		for i in cars.size():
			var k: Car = cars[i][0]; var q: Dictionary = o[i]; k.throttle = clampf((cars[i][1] - k.speed) * 0.8 + 0.3, 0, 1); var h := rad_to_deg(k.global_rotation.y)
			if n < 60 * 12: q.wander = maxf(q.wander, absf(k.position.x - i * 200)); q.x = k.position.x; continue
			q.lean = maxf(q.lean, absf(rad_to_deg(k.global_rotation.z)))
			if k.global_basis.y.y < 0.5: q.bad = true
			if q.st == 0:
				k.steer = 1.0
				if k.position.x - q.x > 1.2: q.st = 1
			elif q.st == 1:
				k.steer = -1.0
				if h > -0.5: q.st = 2; q.t = n; k.steer = 0.0
			else:
				if n - q.t < 180: q.swing = maxf(q.swing, h)
				if (k.easy and absf(h) > 1.0) or absf(k.angular_velocity.y) > 0.06: q.settle = (n - q.t) / 60.0
	for i in ids.size(): var q: Dictionary = o[i]; print("FL %-10s calm %.2f  wander %4.1f m  swing %4.1f  settle %4.1f s  lean %.1f %s" % [ids[i], cars[i][0].calm, q.wander, q.swing, q.settle, q.lean, "ROLLED" if q.bad else ""])
	get_tree().quit()
