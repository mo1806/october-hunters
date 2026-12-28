extends Node3D
# Is the way through every petrol station free, and is the barrier shut in other races? Args: [--look] [--night] (pictures into OUT)
func _process(_dt):
	if not DisplayServer.window_can_draw() and DisplayServer.get_name()!="headless": RenderingServer.force_draw(false)
func _ready() -> void:
	if OS.get_environment("OH_CHECK")!="1": get_tree().quit(2); return
	var a := OS.get_cmdline_user_args(); var stage := 5
	var failures:=0
	Prefs.read()
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); get_window().size = Vector2i(1280, 720); Prefs.save_off = true; Prefs.d.quality = 1; Prefs.d.full = false; Prefs.d.vsync = false
	while not w.pieces.has(2): await get_tree().process_frame
	w.showcase=true
	w.hold=true
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	if a.has("--look"): Prefs.apply(w, get_viewport())
	if a.has("--night"): Weather.apply(w, 1)
	for q: Dictionary in Pit.SITES:
		if q.s < w.STAGES[stage].a or q.s > w.STAGES[stage].b: continue
		var piece=w.piece_at(q.s)
		w.wanted.assign([piece])
		w._start()
		while not w.pieces.has(piece):
			await get_tree().process_frame
			w._step(true)
		for broken in [true, false]:
			var r := Race.new(); add_child(r); r.setup(w, {"from":q.s-230., "seed": 7, "traffic": 0, "auto": true, "stage": stage, "damage": broken}, [{"name": "R", "human": true, "car": "logan", "paint": 1}])
			for i in 30: await get_tree().physics_frame
			if a.has("--look") and broken: await _look(w,r,q)
			var seen := {}; var sh := BoxShape3D.new(); sh.size = Vector3(8.6, 1.2, 1.0); var hits := 0
			var L := Pit.ends(q); var s: float = q.s - L
			while s < q.s + L:
				var x := PhysicsShapeQueryParameters3D.new(); x.shape = sh; x.collision_mask = 1; var p: Vector3 = r.lane.at(s, Pit.path(q, s)); var d: Vector3 = r.lane.at(s + 1.0, Pit.path(q, s + 1.0)) - p; x.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), p + Vector3.UP * 1.1)
				for h in get_world_3d().direct_space_state.intersect_shape(x):
					hits += 1; var k := "%s %s" % [h.collider.get_meta("kind", "?"), h.collider.name]
					if not seen.has(k): var o: CollisionShape3D = h.collider.get_child(h.shape) if h.shape < h.collider.get_child_count() else null; seen[k] = "s %.0f off %.1f %s at %s" % [s, Pit.path(q, s), o.shape.get("size") if o else "", r.lane.find(o.global_position) if o else ""]
				s += 1.0
			print("PIT %s %.0f  breaks %s  things in the way %d %s" % [q.name, q.s, broken, hits, seen])
			if (hits>0)==broken: failures+=1
			if broken and not a.has("--look"):
				var car=r.racers[0]
				car.car.health=.42
				r.state="go"
				var entered=false
				var repaired=false
				while r.clock<28 and car.s<q.s+Pit.ends(q)+42.:
					await get_tree().physics_frame
					if absf(car.s-q.s)<9 and absf(car.off-q.off)<4.6: entered=true
					if entered and car.car.health>.99: repaired=true
				print("PASSAGE ",q.s," entered ",entered," repaired ",repaired," resets ",car.resets," end ",car.s," clock ",r.clock)
				if not repaired or car.resets or car.s<q.s+Pit.ends(q): failures+=1
			r.queue_free()
			await get_tree().physics_frame
	print("PIT FAILURES ",failures)
	get_tree().quit(1 if failures else 0)
func _look(w: Node3D, r: Race, q: Dictionary) -> void:
	r.views.hide(); r.racers[0].car.hide(); var c := Camera3D.new(); add_child(c); c.far = 5000; c.near = 0.1; c.fov = 64; c.make_current(); var L := Pit.ends(q); var n := 0
	for v in [[q.s - L - 25.0, -4.5, 1.7, q.s - L + 30.0, -8.0, 1.5], [q.s - L + 45.0, -11.5, 1.7, q.s - 20.0, q.off + 1.0, 2.0], [q.s - 26.0, q.off, 1.6, q.s + 20.0, q.off, 2.2], [q.s + 26.0, q.off, 1.6, q.s + L, -5.0, 1.5], [q.s - 80.0, 25.0, 38.0, q.s, q.off * 0.7, 0.0], [q.s - 45.0, -5.0, 2.0, q.s + 5.0, q.off, 4.0]]:
		c.position = r.lane.at(v[0], v[1]) + Vector3.UP * v[2]; c.look_at(r.lane.at(v[3], v[4]) + Vector3.UP * v[5])
		for f in 6: await get_tree().process_frame
		while w.making: await get_tree().process_frame
		for f in 4: await get_tree().process_frame
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT") + "/pit%d_%d.jpg" % [int(q.s), n]); n += 1
	c.queue_free()
