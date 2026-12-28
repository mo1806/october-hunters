extends Node3D
# The monorail from the road, from a street crossing and close to the beams. Args: seconds between two pictures (to see trains move).
func _ready() -> void:
	get_window().size = Vector2i(1280, 720); var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); await w.built
	while not w.has_node("Mono"): await get_tree().process_frame
	for i in 5: await get_tree().process_frame
	Prefs.d.quality = 1; Prefs.save_off = true; Prefs.apply(w, get_viewport()); var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; c.near = 0.1; var n := 0
	var mo: Mono = w.get_node("Mono"); var tr := mo.trains[0]
	for q in [["road", 60.0], ["close", 0], ["front", 0], ["gap", 0], ["station", 0], ["far", 0]]:
		tr.s = 2700.0 if q[0] != "station" else tr.stops[0]; mo._process(0.0); mo.set_process(false); var a := tr.cars[0].global_transform; var s0 := tr.s - 320.0; c.fov = 50
		match q[0]:
			"road": c.position = w.lane_frame(s0 - 45, 3.0).origin + Vector3.UP * 1.5; c.look_at(a * Vector3(0, 1, 10))
			"close": c.position = a * Vector3(-13 if (a.basis.x.dot(w.lane_frame(s0, 0).origin - a.origin)) < 0 else 13, 2.0, -13); c.look_at(a * Vector3(0, 0.5, 4))
			"front": c.position = a * Vector3(2.4, 3.2, -22); c.look_at(a * Vector3(0, 0, 0)); c.fov = 40
			"gap": c.position = a * Vector3(6, 4.5, 58); c.look_at(a * Vector3(0, -1, 38))
			"station": c.position = w.lane_frame(s0 - 75, 3.0).origin + Vector3.UP * 1.5; c.look_at(tr.cars[1].global_position)
			"far": c.position = w.lane_frame(s0 - 260, 0.0).origin + Vector3.UP * 1.5; c.look_at(w.lane_frame(s0, 6.0).origin + Vector3.UP * 7); c.fov = 45
		for i in 6: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://mono%d.png" % n); n += 1
	# a whole trip in fast time: every train has to stop at the stations, turn back and stay on its beam
	for t in mo.trains:
		t.set_meta("n", [0, 0, INF])
	for i in 60 * 900:
		for t in mo.trains:
			var s1 := t.s; var w1 := t.wait; t.step(1.0 / 60.0); var n1: Array = t.get_meta("n"); n1[0] += int(t.wait > 0 and w1 <= 0); n1[1] += int(absf(t.s - s1) > 100)
			if (t.s - s1) * t.way < -0.001 and absf(t.s - s1) < 100: print("TRAIN went backwards")
			if t.ahead and absf(t.ahead.s - t.s) < n1[2]: n1[2] = absf(t.ahead.s - t.s)
	for t in mo.trains: print("TRAIN way %d: halts %d, trips %d, nearest other %.0f m" % [t.way, t.get_meta("n")[0], t.get_meta("n")[1], t.get_meta("n")[2]])
	get_tree().quit()
