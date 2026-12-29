extends SceneTree
# Adds to data/doors.json how far out the skin of the car stands along every line. Run after dev/door_cut.py: godot --headless --script res://dev/door_rim.gd
func _init() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/doors.json")); var ends: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/parts.json"))
	for id: String in all:
		var n: Node3D = (load("res://assets/cars/%s.scn" % id) as PackedScene).instantiate(); var b: MeshInstance3D = n.get_node("Body"); var most: float = ends.get(id, {}).get("mirror", [9.0])[0]; var cells := {}; var tops := []; tops.resize(110); tops.fill(0.0)   # and how high the middle of the car stands, every 5 cm
		for i in b.mesh.get_surface_count():
			var a := b.mesh.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):   # corners and points between: big flat faces have few corners
				var q := [v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]]; var m := maxi(1, ceili(maxf(q[0].distance_to(q[1]), maxf(q[1].distance_to(q[2]), q[2].distance_to(q[0]))) / 0.03))
				for j in m + 1: for k in m + 1 - j:
					var p: Vector3 = q[0] + (q[1] - q[0]) * j / m + (q[2] - q[0]) * k / m
					if absf(p.x) < 0.25: var g := clampi(roundi((p.z + 2.7) / 0.05), 0, 109); tops[g] = maxf(tops[g], snappedf(p.y, 0.001))
					if absf(p.x) < most: var c := Vector2i(roundi(p.z / 0.03), roundi(p.y / 0.03)); cells[c] = maxf(cells.get(c, 0.0), absf(p.x))
		for part: String in ["front", "rear"]:
			if not all[id].has(part): continue
			var o: Array = all[id][part].side; var rim := []
			for i in o.size():
				var a := Vector2(o[i][0], o[i][1]); var z := Vector2(o[(i + 1) % o.size()][0], o[(i + 1) % o.size()][1]); var m := maxi(1, ceili(a.distance_to(z) / 0.07))
				for j in m:
					var p := a.lerp(z, float(j) / m); var c := Vector2i(roundi(p.x / 0.03), roundi(p.y / 0.03)); var x := 0.0
					for dx in range(-1, 2): for dy in range(-1, 2): x = maxf(x, cells.get(c + Vector2i(dx, dy), 0.0))
					rim.append([snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(x, 0.001)])
			for i in rim.size(): if rim[i][2] < 0.4: rim[i][2] = maxf(rim[i - 1][2], rim[(i + 1) % rim.size()][2])
			for r in 2:   # one stray point must not make a spike
				var was := rim.duplicate(true)
				for i in rim.size(): var f := [was[i - 1][2], was[i][2], was[(i + 1) % rim.size()][2]]; f.sort(); rim[i][2] = f[1]
			all[id][part]["rim"] = rim; print("RIM ", id, " ", part, " ", rim.size(), " from ", rim.map(func(q): return q[2]).min(), " to ", rim.map(func(q): return q[2]).max())
		all[id]["tops"] = tops; n.free()
	var w := FileAccess.open("res://data/doors.json", FileAccess.WRITE); w.store_string(JSON.stringify(all)); w.close(); quit()
