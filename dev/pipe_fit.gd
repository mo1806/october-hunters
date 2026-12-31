extends SceneTree
# Tailpipes of the models into metres. IN= json {id: {"at": [[x, y]…] in hundredths of a picture of dev/car_story view x, "r": radius in hundredths of its width, …}}, OUT= the same with [x, y, z] and r in metres for data/exhaust.json
func _init() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("IN"))); var out := {}
	for id: String in t:
		var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); var z: Vector3 = n.get_meta("size"); var from := Vector3(0.5, 0.55, z.z * 0.5 + 2.2); var tri := PackedVector3Array(); var m: Mesh = n.get_node("Body").mesh
		var b := Basis.looking_at(Vector3(0.12, 0.38, z.z * 0.5 - 0.2) - from); var f := tan(deg_to_rad(17.0))
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[0]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, ix.size(), 3): if v[ix[i]].z > z.z * 0.5 - 0.7 and v[ix[i]].y < 0.75: for h in 3: tri.append(v[ix[i + h]])
		var o: Dictionary = t[id].duplicate(); var at := []; var r: float = t[id].r / 100.0 * 2.0 * 2.25 * f * 1200.0 / 720.0
		for q: Array in t[id].at:
			var d := (b * Vector3((q[0] / 50.0 - 1.0) * f * 1200.0 / 720.0, (1.0 - q[1] / 50.0) * f, -1.0)).normalized(); var zs := []
			for k in 16:
				var g := TAU * k / 16.0; var p := from + (Vector3(0, 1, 0) * sin(g) + Vector3(1, 0, 0) * cos(g)) * r * 0.97; var best := 9.0
				for i in range(0, tri.size(), 3): var h: Variant = Geometry3D.ray_intersects_triangle(p, d, tri[i], tri[i + 1], tri[i + 2]); best = minf(best, (h - p).length()) if h != null else best
				if best < 8.0: zs.append((p + d * best).z)
			zs.sort(); var ze: float = zs[int(zs.size() * 0.7)] if zs.size() > 3 else z.z * 0.5 - 0.06; var c := from + d * ((ze - from.z) / d.z)
			at.append([snappedf(c.x, 0.001), snappedf(c.y, 0.001), snappedf(ze, 0.001)])
		o.at = at; o.r = snappedf(r, 0.001); out[id] = o; print("PIPE ", id, " half ", snappedf(z.z * 0.5, 0.001), " ", o); n.free()
	var w := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE); w.store_string(JSON.stringify(out)); w.close(); quit()
