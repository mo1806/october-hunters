extends "res://dev/meet_net.gd"
# The strip of each place under real wheels: the fastest car goes the quarter mile, stops before the end and comes back. Args: the numbers of the places "Nothing standing" needs a window: headless every instance reads as zero.
func _ready() -> void:
	Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; load("res://net/talk.gd").fake = true; m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true
	while not m.show_car: await get_tree().process_frame
	var best := "evo9"; for id in Garage.SPECS: if Garage.SPECS[id].get("torque", 0.0) / Garage.SPECS[id].mass > Garage.SPECS[best].torque / Garage.SPECS[best].mass and not Garage.SPECS[id].get("closed", false): best = id
	var a := OS.get_cmdline_user_args(); if a.has("--car"): best = a[a.find("--car") + 1]
	Prefs.d.name = "أحمد"; Prefs.d.car = best; Prefs.d.handling = 0 if a.has("--easy") else 1; Prefs.d.meet_sky = 0; Prefs.d.meet_at = 0; var n: Net = m.net; m._gather(); n.open(); n.people[2] = {"name": "سارة", "car": "corolla22", "paint": 4, "trim": {}, "ride": 0, "look": "sport", "ok": true}; m.Gather.set_out(m); await until(meet); var r = m.race; await rest(1.0); if r.here() < 2: r.admit(1, n.entry(2, r.guests()))
	print("car ", best)
	for k in 5:
		if not a.has(str(k)): continue
		var id: String = r.Yard.LIST[k].id; n.meet_to(k, 0); await rest(0.8); var y: Node3D = r.yard.strip; r.me.car.health = 1.0
		# nothing in the way
		var f := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); var L: float = y.LONG[0] + y.REST; b.size = Vector3(y.HALF * 2 - 0.2, 3.0, L + y.BACK - 1.0); f.shape = b; f.collision_mask = 0xFFFFFFFF; f.transform = y.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.75, -(L - y.BACK) / 2)); f.exclude = r.racers.map(func(q): return q.car.get_rid())
		var hit := get_viewport().world_3d.direct_space_state.intersect_shape(f, 40).filter(func(h): return not r.yard.is_ancestor_of(h.collider) or h.collider.collision_layer == 1); hit = hit.filter(func(h): return not r.yard.is_ancestor_of(h.collider)); ok("%s: nothing solid on the strip (%d)" % [id, hit.size()], hit.is_empty())
		for h in hit.slice(0, 5): print("     ", h.collider.get_meta("kind", "?"), " ", y.where((h.collider as Node3D).global_transform * PhysicsServer3D.body_get_shape_transform(h.rid, h.shape).origin))
		var inv := y.global_transform.affine_inverse(); var seen := {}; var how := {}
		for g in m.world.parts():
			if not g is MultiMeshInstance3D or not g.is_visible_in_tree() or g.visibility_range_begin > 0.0: continue   # not what only stands in for far away
			for i in g.multimesh.instance_count:
				var p: Vector3 = inv * (g.global_transform * g.multimesh.get_instance_transform(i)).origin
				if absf(p.x) < y.WIDE and p.z < y.BACK and p.z > -L and p.y > -0.4 and p.y < 9.0 and g.multimesh.mesh.get_aabb().end.y * g.multimesh.get_instance_transform(i).basis.y.length() + p.y > 0.06: var w := "%s %s" % [g.get_parent().name, g.multimesh.mesh.get_aabb().size.snappedf(0.1)]; seen[w] = seen.get(w, []) + [Vector2(-p.z, p.x).snappedf(0.1)]; how[w] = [g.multimesh.instance_count, g.multimesh.visible_instance_count, p.y, g.multimesh.get_instance_transform(i).basis.get_scale(), g.visibility_range_begin, g.visibility_range_end, g.get_meta_list(), g.name, g.multimesh.get_instance_transform(i).origin]
		ok("%s: nothing standing on it" % id, seen.is_empty()); for s in seen: print("     ", s, " ", seen[s].slice(0, 5), " ", how.get(s))
		n._duel_ask(1, 2, 402.0); n._duel_answer(2, true); n.duel.res[2] = [0.3, 30.0, 100.0, false]; await until(func(): return n.duel.t > n.duel.go + 0.1, 12); press(KEY_W, true); press(KEY_SHIFT, true); var top := 0.0; var low := 9.0; var wide := 0.0; var c = r.me.car
		var t0 := Time.get_ticks_msec()
		while n.duel.get("st", "") == "run" and Time.get_ticks_msec() - t0 < 30000: await get_tree().physics_frame; top = maxf(top, c.speed * 3.6); low = minf(low, c.global_basis.y.y); _trace(c, y); wide = maxf(wide, absf(y.where(c.global_position).y - y.LANE * -1))
		press(KEY_W, false); press(KEY_SHIFT, false); ok("%s: arrives %s, top %.0f, off its lane %.2f m" % [id, str(n.duel.get("res", {}).get(1)), top, wide], n.duel.get("st") == "end" and n.duel.res[1][1] < 30.0 and wide < 1.6 and low > 0.95)
		await until(func(): return c.speed < 0.5, 7); ok("%s: stands %.0f m behind the line" % [id, y.where(c.global_position).x - 402.0], c.speed < 0.6 and y.where(c.global_position).x < L - 8.0); n.duel.t = 6.9; await rest(0.6); ok("%s: back" % id, r.yard.holds(c.global_position) and n.duel.is_empty() and c.health > 0.99)
	print("DONE bad=", bad); OS.kill(OS.get_process_id())
var t_ := 0
func _trace(c, y) -> void:
	t_ += 1
	if OS.get_cmdline_user_args().has("--trace") and t_ % 25 == 0: print("     s %.1f off %.2f yaw %.3f road %.3f steer %.3f now %.3f v %.1f side %.2f ground %d" % [y.where(c.global_position).x, y.where(c.global_position).y, c.global_rotation.y, c.road_yaw, c.steer, c.steer_now, c.speed, c.linear_velocity.dot(c.global_basis.x), c.touching], " ", c.wheels.map(func(w): return snappedf(w.load, 1)))
