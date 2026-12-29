extends Node
# Places from close by, in the real game world. Args: numbers of data/places.json, and --sky k. Run with --go solo
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Prefs.save_off = true; Wallet.loaded = true; Prefs.d.sky = int(a[a.find("--sky") + 1]) if a.has("--sky") else 0; var sky: int = Prefs.d.sky; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720)); Prefs.d.full = false; Prefs.d.traffic = 0; Prefs.d.rivals = 0; Prefs.d.sky = sky; Prefs.d.quality = 1
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var r: Race = m.race; var P: Array = Places.data().places; var cam := Camera3D.new(); add_child(cam); cam.fov = 55; r.racers[0].car.freeze = true; r.views.hide(); var base := 0.0
	for x in a:
		if not x.is_valid_int() or a.find(x) > 0 and a[a.find(x) - 1].begins_with("--"): continue
		var q: Dictionary = P[int(x)]; var s: float = r.START - 135.0 + q.s; r.racers[0].car.put(r.lane.frame(s, 0.0)); r.racers[0].s = s; await get_tree().create_timer(2.5).timeout
		var side := signf(q.off); var c: Vector3 = r.lane.at(s, absf(q.off) * side); var o: Vector3 = r.lane.at(s, (absf(q.off) - 14.0) * side); var along: Vector3 = r.lane.dir(s)
		cam.global_position = o - along * 7.0 + Vector3.UP * 1.9; cam.look_at(c + Vector3.UP * 1.6); cam.make_current()
		for i in 8: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("user://cafe_%s.jpg" % x, 0.9); print("shot ", x, " ", q.name)
	get_tree().quit()
