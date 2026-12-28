extends Node
# How the handling feels in numbers, both modes, on a flat plane. Args: car ids.
var c: Car; var easy := true
func fresh(id: String, v: float) -> void:
	if c: c.queue_free()
	c = Car.make(id, Color.WHITE); c.easy = easy; add_child(c); c.put(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)), v); c.throttle = 0.0; c.wheels.map(func(w): w.spin = v / w.r)
	for g in 5:
		if v * c.ratio(c.gear + 1) / 0.31 * 9.55 > c.spec.redline * 0.55 and c.gear < c.spec.gears.size(): c.gear += 1
	c.throttle = 1.0 if v > 0 else 0.0; await run(0.5)
func run(t: float, each := Callable()) -> void:
	for i in int(t * 60):
		await get_tree().physics_frame
		if each.is_valid(): each.call()
func ang() -> float: var l := c.global_basis.inverse() * c.linear_velocity; return rad_to_deg(atan2(l.x, maxf(-l.z, 0.01)))
func _ready() -> void:
	Engine.time_scale = 8; Engine.physics_ticks_per_second = 480; Engine.max_physics_steps_per_frame = 64
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); b.add_child(cs); add_child(b); var a := OS.get_cmdline_user_args(); var ids := a if a.size() else PackedStringArray(["evo9", "sunny16", "vaz2104", "e36", "gclass"])
	print("car mode | lane change 100: t, overshoot deg | 150 | hold turn 100 for 2s: max slide, yaw/s, speed kept | handbrake: angle, recover s | shove: recover s, swing | 0-100 s | 100-0 m")
	for id in ids:
		for e in [false, true]:
			easy = e; var o := "%-9s %s |" % [id, "arcade" if e else "real  "]
			for v in [27.8, 41.7]:   # tap one way until half a lane is done, then the other way until straight: like a key
				await fresh(id, v); var x0 := c.position.x; var t := 0.0; var st := 0; var over := 0.0
				while t < 5:
					await get_tree().physics_frame; t += 1 / 60.0; var h := rad_to_deg(c.global_rotation.y); var x := c.position.x - x0
					if st == 0:
						c.steer = 1.0
						if x > 1.0: st = 1
					elif st == 1:
						c.steer = -1.0
						if h > -0.6: st = 2; o += " %.2fs" % t
					else:
						c.steer = 0.0; over = maxf(over, absf(h))
						if t > 4: break
				o += " %.0f x%.1f |" % [over, c.position.x - x0]
			await fresh(id, 27.8); var mx := [0.0]; var v0 := c.speed; c.steer = 1.0; await run(2.0, func(): mx[0] = maxf(mx[0], absf(ang()))); o += " %.0f %.0f %.0f%% |" % [mx[0], rad_to_deg(absf(c.angular_velocity.y)), 100 * c.linear_velocity.length() / v0]
			await fresh(id, 25.0); c.steer = 1.0; c.handbrake = true; await run(1.2); var an := ang(); c.handbrake = false; c.steer = 0.0; var t2 := 0.0
			while t2 < 5 and (absf(ang()) > 3 or absf(c.angular_velocity.y) > 0.1): await get_tree().physics_frame; t2 += 1 / 60.0
			o += " %.0f %.1fs |" % [an, t2]
			await fresh(id, 27.8); c.angular_velocity.y = 2.2; c.linear_velocity.x += 4; t2 = 0.0; mx[0] = 0.0
			while t2 < 5 and (absf(ang()) > 3 or absf(c.angular_velocity.y) > 0.1): await get_tree().physics_frame; t2 += 1 / 60.0; mx[0] = maxf(mx[0], absf(rad_to_deg(c.global_rotation.y)))
			o += " %.1fs %.0f |" % [t2, mx[0]]
			await fresh(id, 0.0); c.throttle = 1.0; t2 = 0.0
			while c.speed < 27.8 and t2 < 25: await get_tree().physics_frame; t2 += 1 / 60.0
			o += " %.1f |" % t2; var z := c.position.z; c.throttle = 0.0; c.brake = 1.0
			while c.speed > 0.5: await get_tree().physics_frame
			print(o + " %.0f" % (z - c.position.z))
	get_tree().quit()
