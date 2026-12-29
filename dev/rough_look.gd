extends Node
# Pictures of a pothole and a speed bump, then a car driven over both: how far it jumps. Run with --go solo
func shot(n: String) -> void:
	for i in 6:
		await get_tree().process_frame
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("user://rough_%s.png" % n)
func _ready() -> void:
	Prefs.save_off = true; Wallet.loaded = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720)); Prefs.d.full = false; Prefs.d.traffic = 0; Prefs.d.rivals = 0; Prefs.d.sky = 0; Prefs.d.quality = 1; var a := OS.get_cmdline_user_args()
	if a.has("--sky"): Prefs.d.sky = int(a[a.find("--sky") + 1])
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var r: Race = m.race; var me := r.racers[0]; var cam := Camera3D.new(); add_child(cam); cam.fov = 55; me.brain.set_physics_process(false); var hole: Array; var hump: Array
	for q in r.rough.list:
		if q[2] > 0.42 and absf(q[1]) < 3.4 and hole.is_empty(): hole = q
		if q[2] == 0.0 and hump.is_empty(): hump = q
	print("ROUGH ", r.rough.list.size(), " bumps ", r.rough.list.filter(func(q): return q[2] == 0.0).size())
	for q in [["hole", hole, 2.6, 1.5], ["hump", hump, 9.0, 2.2]]:
		if q[1].is_empty(): print("none ", q[0]); continue
		me.car.freeze = true; me.car.put(r.lane.frame(q[1][0] - 60.0, 0)); await get_tree().create_timer(1.5).timeout; var f: Transform3D = r.lane.frame(q[1][0], q[1][1]); cam.global_position = f * Vector3(0.7, q[3], q[2]); cam.look_at(f.origin); cam.make_current(); await shot(q[0]); r.cams[me].make_current(); me.car.freeze = false
		for v in [15.0, 45.0]:
			var g := r.lane.frame(q[1][0] - v * 0.6, q[1][1] + (0.0 if q[1][2] == 0.0 else 0.75)); g.origin.y += 0.02; me.car.put(g, v); me.s = q[1][0] - v * 0.6; var top := 0.0; var y0 := 0.0; var tilt := 0.0; var off0 := me.off
			for i in 80:
				await get_tree().physics_frame; me.car.throttle = 0.4
				if i == 20: y0 = me.car.global_position.y; off0 = me.off
				if i > 20: top = maxf(top, absf(me.car.global_position.y - y0)); tilt = maxf(tilt, absf(me.car.global_basis.y.angle_to(Vector3.UP)))
			print("ROUGH %s at %.0f km/h: body moves %.3f m, tilt %.1f deg, speed after %.0f, sideways %.2f" % [q[0], v * 3.6, top, rad_to_deg(tilt), me.car.speed * 3.6, absf(me.off - off0)])
	print("ROUGH done"); get_tree().quit()
