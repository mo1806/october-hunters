extends Node
# Pictures of everything about the place where friends meet, with three made-up friends. Args: --phone, and which: room, places, play, cards (writes the pictures of the places for the menu)
var m: Node
var out := OS.get_environment("OUT")
var tag := "p" if OS.get_cmdline_user_args().has("--phone") else "w"
func want(w: String) -> bool: return OS.get_cmdline_user_args().has(w)
func rest(n := 12) -> void: for i in n: await get_tree().process_frame
func shot(f: String, n := 12) -> void:
	print("# ", f, " ", Time.get_ticks_msec(), " fps ", Engine.get_frames_per_second()); await rest(n); RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, tag, f], 0.9); await get_tree().process_frame
func ok(w: String, y: bool) -> void: print("ok   " if y else "FAIL ", w)
func _ready() -> void:
	load("res://net/talk.gd").fake = true; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true; DisplayServer.window_set_size(Vector2i(1280, 720 if tag == "w" else 576))
	while not m.show_car: await get_tree().process_frame
	Prefs.save_off = true; Prefs.d.name = "أحمد"; Prefs.d.car = "evo9"; Prefs.d.quality = 1; Prefs.d.meet_at = 0; Prefs.d.meet_sky = 1; Prefs.d.view = 0; var n: Net = m.net
	if want("room"): m._friends(); await shot("friends", 40)
	m._gather(); if want("room"): await shot("join")
	n.open(); n.code = "K7M2X"; n.code_note = "ابعت الكود لأصحابك. شغال من أي مكان"
	for q in [[2, "سارة", "corolla22", 4, "hijab"], [3, "كريم", "e36", 1, "tee"], [4, "منة", "id6" if Garage.SPECS.has("id6") else "optra", 6, "white"]]: n.people[q[0]] = {"name": q[1], "car": q[2], "paint": q[3], "trim": {}, "ride": 0, "look": q[4], "ok": true}
	m._lobby(); if want("room"): await shot("room", 40)
	m.Gather.set_out(m); while not m.race or not m.race.glass: await get_tree().process_frame
	var r = m.race
	if r.racers.size() < 4: for p in [2, 3, 4]: r.admit(p - 1, n.entry(p, r.guests()))
	for q in r.racers: if q.gone: ok("everybody has a car", false)
	n.talk.them[2] = {"open": true, "hear": 0}; n.talk.them[3] = {"open": false, "hear": 0}; n.talk.them[4] = {"open": true, "hear": 0}; if not n.talk.open: n.talk.start()
	await rest(30)
	if want("empty"): await empty(r)
	if want("play"): await play(r, n)
	if want("places"):
		for k in 5: r.move(k, 1); await rest(30); await shot("at_%s" % r.Yard.LIST[k].id)
	if want("cards"): await cards(r)
	print("ALLDONE"); OS.kill(OS.get_process_id())
func empty(r) -> void:   # nothing solid and nothing to see inside the three yards in front of real buildings but what belongs to them
	for k in 3:
		r.move(k, 0); await rest(20); var y: Node3D = r.yard; var f := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(y.half.x * 2 - 0.4, 3.0, y.half.y * 2 - 0.4); f.shape = b; f.transform = y.global_transform.translated_local(Vector3(0, 1.75, 0)); f.collision_mask = 0xFFFFFFFF; f.exclude = r.racers.map(func(q): return q.car.get_rid()) + y.bodies.values().map(func(q): return q.get_rid())
		var hit := get_viewport().world_3d.direct_space_state.intersect_shape(f, 40); ok("%s: nothing solid inside (%d)" % [y.LIST[k].id, hit.size()], hit.is_empty())
		for h in hit.slice(0, 6): var o: Object = h.collider; var sh: Node3D = o; var tr: Transform3D = PhysicsServer3D.body_get_shape_transform(h.rid, h.shape); print("     ", o.get_meta("kind", "?"), " ", (y.global_transform.affine_inverse() * sh.global_transform * tr.origin).snappedf(0.1))
		var inv := y.global_transform.affine_inverse(); var seen := {}
		for g in r.world.parts():
			if not g is MultiMeshInstance3D or not g.is_visible_in_tree(): continue
			for i in g.multimesh.instance_count:
				var p: Vector3 = inv * (g.global_transform * g.multimesh.get_instance_transform(i)).origin
				if absf(p.x) < y.half.x and absf(p.z) < y.half.y and p.y > -0.35 and p.y < 9.0:
					var a: AABB = g.multimesh.mesh.get_aabb(); if a.end.y * g.multimesh.get_instance_transform(i).basis.y.length() + p.y > 0.05: var id := "%s %s" % [g.get_parent().name, a.size.snappedf(0.1)]; seen[id] = seen.get(id, []) + [p.snappedf(0.1)]
		ok("%s: nothing standing inside" % y.LIST[k].id, seen.is_empty()); for s in seen: print("     ", s, " ", seen[s].slice(0, 4))
func play(r, n: Net) -> void:
	await shot("drive"); r.step(); await rest(10); r.turn = Vector2(r.turn.x + 0.5, -0.1); var w = r.foot(); var g: Transform3D = r.yard.global_transform
	for q in [[2, Vector3(1.2, 0.03, -3.0), 3], [3, Vector3(2.4, 0.03, -2.2), 1], [4, Vector3(3.2, 0.03, -3.4), 4]]: r.walks(r.racers[q[0] - 1], [true, g * q[1], 0.6, Vector3.ZERO, q[2]])
	w.stand(g * Vector3(0.3, 0.05, -1.4), 0.0); r.turn = Vector2(g.basis.get_euler().y - 0.25, -0.08); await shot("foot", 30)
	var t := 0.0
	for k in 3: w.wish = Vector3.ZERO; r.set_physics_process(false); w.wish = g.basis * Vector3(0.3, 0, 1).normalized() * (4.4 if k else 1.7); await rest(24); r.turn = Vector2(w.facing + 1.2, -0.05); await shot("walk%d" % k, 5)
	r.set_physics_process(true); w.stand(g * Vector3(0.3, 0.05, -1.4), 0.0); r.turn = Vector2(g.basis.get_euler().y - 0.25, -0.08)
	n.race_key(); n.call_["in"].append(3); await shot("call", 20); n.call_ = {}
	r.photo(); await rest(5); r.next_target(); r.next_target(); r.spin = Vector2(g.basis.get_euler().y + 0.5, 0.15); r.far = 5.5; r.eye.fov = 45; await shot("booth", 20); r.capture(); await shot("booth_saved", 6); r.leave_photo(); m._pause(); await shot("pause", 20); m._resume(); m.Gather.places(m); await shot("places", 20); m._resume(); r.reset(r.me); r.step(); await rest(10)
	Prefs.d.traffic = 3; Prefs.d.rivals = 0; n.racing_ = [1, 2, 3, 4]; n.playing = false; m._go("net"); while m.race == r or m.race == null: await get_tree().process_frame
	await rest(30); var c = m.race; for i in c.racers.size(): c.racers[i].car.put(c.lane.frame(c.racers[i].s + (0 if i == 0 else 7 + i * 5), c.lane.lane_off(i % 4)))
	await shot("race", 30)
func cards(r) -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/ui/meet"); r.set_process(false); r.views.hide(); r.names(false); for x in r.get_children(): if x is Sprite3D: x.set_process(false); x.hide()
	var c: Camera3D = r.eye; c.make_current(); DisplayServer.window_set_size(Vector2i(960, 600))
	for q in [[0, 1, Vector3(-9, 1.9, 13), Vector3(4, 4.0, -20), 58], [1, 1, Vector3(-4, 1.8, 14), Vector3(-6, 5.0, -20), 58], [2, 1, Vector3(-6, 1.8, 13), Vector3(-7, 6.0, -17), 60], [3, 1, Vector3(-10, 1.6, 8.5), Vector3(6, 1.2, -9), 62], [4, 5, Vector3(7, 2.4, 19), Vector3(-5, 5.0, -20), 60]]:
		r.move(q[0], q[1]); c.environment = r.yard.env; await rest(8); var g: Transform3D = r.yard.global_transform
		for i in 4: r.racers[i].car.put(g * Transform3D(Basis(Vector3.UP, [0.5, -0.4, 2.6, 3.6][i]), [Vector3(-2.5, 0.05, 1), Vector3(3.5, 0.05, 0), Vector3(-8.5, 0.05, -3), Vector3(9, 0.05, -4.5)][i]))
		c.fov = q[4]; c.look_at_from_position(g * q[2], g * q[3]); await rest(50); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(480, 300, Image.INTERPOLATE_LANCZOS); im.save_webp(ProjectSettings.globalize_path("res://assets/ui/meet/%s.webp" % r.yard.LIST[q[0]].id), true, 0.88); im.save_jpg(out + "/card_%d.jpg" % q[0])
