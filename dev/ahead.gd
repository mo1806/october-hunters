extends Node3D
# How far in front of a fast car does the next piece of the road stand complete? Args: --v metres per second, --from s, --for seconds. Prints when each piece began and was ready.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var get_ := func(k: String, d: float) -> float: return float(a[a.find(k) + 1]) if a.has(k) else d
	Prefs.save_off = true; Prefs.set_grade(int(get_.call("--grade", 3.0))); var v: float = get_.call("--v", 65.0); var s: float = get_.call("--from", 7000.0); var time: float = get_.call("--for", 45.0)
	var w: Node3D = load("res://world/whole.tscn").instantiate() if ResourceLoader.exists("res://world/whole.tscn") else load("res://world/whole.gd").new(); add_child(w); await w.built
	while w.pieces.size() < 1 or w.hold: await get_tree().process_frame
	var c := Camera3D.new(); c.far = 5000; add_child(c); c.current = true; Prefs.apply(w, get_viewport()); var had: Array = w.pieces.keys(); var began := -1; var t0 := Time.get_ticks_msec(); var tb := 0; var bad := 0; var slow := 0.0
	print("starts with ", had)
	while Time.get_ticks_msec() - t0 < time * 1000.0:
		await get_tree().process_frame; var d := get_process_delta_time(); s += v * d; slow = maxf(slow, d); var p: Vector3 = w.at(s, 0, 1.4); c.look_at_from_position(p, w.at(s + 20, 0, 1.4)); Npc.eyes = PackedVector3Array([p])
		var now: int = w.making.number if w.making else -1
		if now != began and now >= 0: tb = Time.get_ticks_msec(); print("  piece %d begun, its start is %.0f m ahead" % [now, w.road().edge[now] - s])
		began = now
		for k in w.pieces: if not had.has(k):
			had.append(k); var ahead: float = w.road().edge[k] - s; print("AHEAD piece %d complete after %.1f s, its start is %.0f m ahead" % [k, (Time.get_ticks_msec() - tb) / 1000.0, ahead]); if ahead < 900: bad += 1
	print("slowest frame %.0f ms" % (slow * 1000)); print("DONE bad=", bad); get_tree().quit()
