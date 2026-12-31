extends "res://dev/duel_net.gd"
# Pictures of two racing beside the place, with made-up friends. OUT=folder. Args: --phone, the numbers of the places, night
var out := OS.get_environment("OUT")
var tag := "p" if OS.get_cmdline_user_args().has("--phone") else "w"
func shot(f: String, n := 10) -> void:
	for i in n: await get_tree().process_frame
	RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, tag, f], 0.88)
func _ready() -> void:
	load("res://net/talk.gd").fake = true; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true; DisplayServer.window_set_size(Vector2i(1280, 720 if tag == "w" else 576))
	while not m.show_car: await get_tree().process_frame
	var a := OS.get_cmdline_user_args(); var sky := 1 if a.has("night") else 0; Prefs.d.name = "أحمد"; Prefs.d.car = "evo9"; Prefs.d.quality = 1; Prefs.d.meet_at = 0; Prefs.d.meet_sky = sky; Prefs.d.view = 0; Prefs.d.handling = 0; var n: Net = m.net; m._gather(); n.open()
	for q in [[2, "سارة", "corolla22", 4, "hijab"], [3, "كريم", "e36", 1, "tee"]]: n.people[q[0]] = {"name": q[1], "car": q[2], "paint": q[3], "trim": {}, "ride": 0, "look": q[4], "ok": true}
	m.Gather.set_out(m); await until(meet); var r = m.race; await rest(0.6)
	for p in [2, 3]: if not r.racers.any(func(q): return q.peer == p): r.admit(r.racers.size(), n.entry(p, r.guests()))
	var first := true
	for k in 5:
		if not a.has(str(k)): continue
		n.meet_to(k, sky); await rest(1.0); var id: String = r.Yard.LIST[k].id; var y: Node3D = r.yard.strip; r.step(); await rest(0.2); r.turn = Vector2(y.global_rotation.y - 0.5 * y.WHERE[id].way, -0.08); await shot("%s_1yard" % id)
		if k in [1, 2, 4]: var c := Camera3D.new(); add_child(c); c.environment = r.yard.env; c.look_at_from_position(y.at(450.0, 0.0, 3.0), y.at(500.0, 0.0, 0.5)); c.make_current(); await shot("%s_0end" % id); c.look_at_from_position(y.at(-60.0, -30.0, 38.0), y.at(120.0, 0.0, 0.0)); await shot("%s_0above" % id); c.queue_free(); r.stand.make_current()
		if first:
			m.Gather.duel(m); await shot("page"); m._resume(); n._duel_ask(1, 2, 402.0); await shot("ask_by"); n._duel_answer(1, false); await rest(0.1); n._duel_ask(2, 1, 402.0); await shot("ask_to"); n._duel_answer(1, false); await rest(0.1)
		r.step(); await rest(0.1); await shot("%s_1car" % id); n._duel_ask(1, 2, 402.0); n._duel_answer(2, true); await rest(0.3); n.duel.go = 4.0; await until(func(): return n.duel.t > 3.3); await shot("%s_2line" % id, 1); await until(func(): return n.duel.t > 4.05); press(KEY_W, true); await shot("%s_3green" % id, 1)
		await until(func(): return n.duel.t > 7.5); r.racers[1].car.unpack([y.at(45.0, y.LANE, 0.4), Basis(Vector3.UP, y.yaw()).get_rotation_quaternion(), -y.global_basis.z * 25.0, Vector3.ZERO, 0.0, 5000.0, 0.0, 0.0, false, 1.0, 1.0, 0]); await shot("%s_4drive" % id, 1); n._duel_done(2, [0.31, 17.204, 141.0, false]); await until(func(): return n.duel.get("st") == "end", 25); press(KEY_W, false)
		await until(func(): return y.where(r.me.car.global_position).x > 415.0, 3); await shot("%s_5result" % id, 1); n.duel.t = 6.95; await rest(0.5)
		if first or k == 3:   # and as somebody who looks on
			n._duel_ask(2, 3, 402.0); n._duel_answer(3, true); r.step(); await rest(0.2); r.turn = Vector2(y.global_rotation.y - 0.35 * y.WHERE[id].way, -0.06); n.duel.go = 0.5
			for q in [[1, 60.0], [2, 47.0]]: r.racers[q[0]].car.unpack([y.at(q[1], y.LANE * (1 if q[0] == 2 else -1), 0.4), Basis(Vector3.UP, y.yaw()).get_rotation_quaternion(), -y.global_basis.z * 22.0, Vector3.ZERO, 0.0, 5000.0, 0.0, 0.0, false, 1.0, 1.0, 0])
			await shot("%s_6seen" % id, 6); await tap(KEY_Z); await shot("%s_7beside" % id, 4); n._duel_say({}); await rest(0.2)
		if r.foot(): r.foot().stand(r.me.car.global_position + Vector3(2.2, 0.1, 0), 0.0); r.step(); await rest(0.1)
		first = false
	print("DONE bad=", bad); OS.kill(OS.get_process_id())
