extends Node3D
# Every car with every kind of tailpipe: something of a proper size is there, level with a mouth, not above the bumper's place, nothing for the electric one. Prints PIPES bad=
func _ready() -> void:
	Prefs.save_off = true; var X := preload("res://visual/exhaust.gd"); var bad := 0
	for id: String in Garage.SPECS.keys() + ["hiace"]:
		var n: Node3D = Car.model(id, Color.RED).node; add_child(n); var e: bool = Garage.spec(id).get("kind", "") == "e"; var z: Vector3 = n.get_meta("size")
		for s in 5:
			if s: X.tuned(n, id, s, false) if not e else null
			var t: Array = n.get_meta("exhaust_tips"); var k := n.get_children().filter(func(q): return q.has_meta("tailpipe"))
			var why := ""
			if e: why = "" if t.is_empty() and k.is_empty() else "a pipe on an electric car"
			elif t.is_empty(): why = "no mouth"
			elif s and k.size() != [0, 1, 2, 4, 2][s] and not (s < 3 and k.size() == [0, 2, 4][s]): why = "%d pipes" % k.size()
			for q in k: var r: float = q.scale.y; if r < 0.015 or r > 0.08: why = "radius %.3f" % r
			for m: Vector3 in t: if absf(m.x) > z.x * 0.5 or m.y < 0.08 or m.y > 0.75 or m.z < z.z * 0.5 - 0.6 or m.z > z.z * 0.5 + 0.15: why = "mouth at %s, car %s" % [m, z]
			if why: bad += 1; print("PIPE ", id, " style ", s, ": ", why)
		n.free()
	print("PIPES bad=", bad); get_tree().quit()
