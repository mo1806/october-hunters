extends Node3D
# Drives a box along every lane of the race road and says what is in the way, and where the asphalt is missing. Args: from, to (metres)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var s := float(a[0]); var end := float(a[1]); var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	w.stage = 5; await w.show_stage(5); var L: Lane = w.lane(); var sp := get_world_3d().direct_space_state; var b := BoxShape3D.new(); b.size = Vector3(1.9, 1.1, 2.6); var q := PhysicsShapeQueryParameters3D.new(); q.shape = b; q.collision_mask = 1; var bad := {}; var n := 0
	while s < minf(end, L.length - 60.0):
		if n % 100 == 0:
			w.eyes = [L.at(s + 100.0)]; w.beat = 19
			for i in 3: await get_tree().process_frame
			while w.making or w.wanted.any(func(k): return not w.pieces.has(k)): await get_tree().process_frame
			for i in 2: await get_tree().physics_frame
		n += 1
		for k in 4:
			var t := L.frame(s, L.lane_off(k)); t.origin += t.basis.y * 0.95; q.transform = t
			for h in sp.intersect_shape(q, 3): note(bad, "%s %s lane %d" % [h.collider.get_meta("kind", "?"), h.collider.get_parent().name, k], s)
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t.origin, t.origin + Vector3.DOWN * 3.0, 1)); var gap: float = t.origin.y - r.position.y - 0.95 if r else 99.0
			if absf(gap) > 0.06: note(bad, "road %+.2f lane %d" % [snappedf(gap, 0.1), k], s)
		s += 2.0
	for k in bad: print("BAD ", k, "  ", bad[k].map(func(x): return "%.0f-%.0f" % x))
	print("CLEAR checked %d places, %d kinds of trouble" % [n, bad.size()]); get_tree().quit()
func note(bad: Dictionary, key: String, s: float) -> void:
	if not bad.has(key): bad[key] = []
	if bad[key].is_empty() or s - bad[key][-1][1] > 8.0: bad[key].append([s, s])
	else: bad[key][-1][1] = s
