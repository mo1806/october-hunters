extends Node3D
# The rule "when you hit a car": 0 it flies, 1 it slows for five seconds in its lane, 2 nothing. Rear, side and standing-across blows,
# the same with a message from another computer, and what happens to the one who hits.
var bad := 0
func ok(n: String, b: bool) -> void:
	if not b: bad += 1
	print("   ", "ok    " if b else "WRONG ", n)
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	for mode in 3:
		for how in ["rear", "side", "across", "corner", "message"]:
			var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 6, "damage": true, "throws": false, "rough": false, "radar": false, "bump": mode}, [{"name": "R", "human": true, "car": "evo9", "paint": 1}]); r.start(); r.state = "go"
			await get_tree().physics_frame
			for q in r.traffic.cars: q.rest(); q.process_mode = PROCESS_MODE_DISABLED
			var n: Npc = r.traffic.cars[0]; for q in r.traffic.cars: if q.size.y < 1.8: n = q; break
			var c: Car = r.racers[0].car; var L := r.lane; var s0 := r.racers[0].s + 150.0
			r.racers[0].brain.queue_free(); r.racers[0].brain = null; c.easy = true
			var ln := 1 if how != "corner" else 0; n.enter(L, 0, ln, s0); n.want = 18.0; n.v = 18.0; n.stop_in = 1e9
			var off := L.lane_off(ln); var out := signf(off)
			match how:
				"rear": c.put(L.frame(s0 - 22.0, off + 0.3), 40.0)
				"side": c.put(L.frame(s0 - 2.0, off + 3.4).rotated_local(Vector3.UP, 0.35 * (1 if L.frame(s0, off + 1).origin.distance_to(L.frame(s0, off).origin + L.frame(s0, off).basis.x) < 0.1 else -1)), 32.0)
				"across": c.put(L.frame(s0 + 11.0, off).rotated_local(Vector3.UP, PI / 2), 0.0)
				"corner": c.put(L.frame(s0 + 14.0, off + out * 0.5).rotated_local(Vector3.UP, PI / 2), 0.0)
				"message": c.put(L.frame(s0 - 120.0, L.lane_off(3)), 5.0)
			c.position.y += 0.05; c.throttle = 0.0; c.brake = 0.0
			var hit := [-1.0]; c.crashed.connect(func(_s, _a, o, _d): if o == n and hit[0] < 0: hit[0] = 0.0)
			if how == "message": n.knock(Vector3(6, 0, -8), n.global_position + Vector3(0.5, 0.5, 1)); hit[0] = 0.0
			var flew := false; var early := 99.0; var side := 0.0; var up := 0.0; var low := 99.0; var slow_end := -1.0; var cup := 0.0; var cspin := 0.0; var cspeed := 0.0; var rail := 0.0
			for f in 720:
				await get_tree().physics_frame
				if hit[0] < 0.0: continue
				hit[0] += 1.0 / 60; flew = flew or n.loose; var p := L.find(n.global_position, n.s)
				if hit[0] < 9.0: side = maxf(side, absf(p.y - n.off)); up = maxf(up, absf(n.global_position.y - L.rise(p.x) - (n.path.y - L.y)))
				low = minf(low, n.v); if hit[0] < 0.2: early = minf(early, n.v)
				if n.slow_t > 0: slow_end = hit[0]
				cup = maxf(cup, c.global_position.y - L.rise(r.racers[0].s)); cspin = maxf(cspin, c.angular_velocity.length()); cspeed = maxf(cspeed, c.linear_velocity.length()); rail = maxf(rail, absf(r.racers[0].off))
			print("mode %d %-8s hit %s loose %s side %.2f up %.2f lowest %.1f slow until %.1f end v %.1f | me up %.2f spin %.1f fastest %.1f off %.1f dents %d" % [mode, how, hit[0] >= 0, flew, side, up, low, slow_end, n.v, cup, cspin, cspeed, rail, n.dents.size()])
			ok("hit", hit[0] >= 0)
			if mode == 0: ok("knocked loose", flew)
			else:
				ok("stays in its lane", not flew and side < 0.25 and up < 0.25); ok("I am not thrown", cup < 0.8 and rail < 9.0)
				if mode == 1: ok("slows for 5 s, then goes on", low < 10.0 and absf(slow_end - 5.0) < 0.2 and (n.v > 12.0 or how in ["across", "corner", "rear"]))
				elif not how in ["across", "corner"]: ok("keeps its speed", early > 16.0 and n.dents.is_empty())
			r.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	print("BUMP bad ", bad); get_tree().quit()
