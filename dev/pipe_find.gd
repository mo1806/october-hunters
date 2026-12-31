extends SceneTree
# Where a tailpipe of the model is: give the place in a picture of dev/car_story, view x, as id:x:y (in shares of the picture). Prints the points of the body round that line of sight.
func _init() -> void:
	for q in OS.get_cmdline_user_args():
		var a := q.split(":"); var n: Node3D = load("res://assets/cars/%s.scn" % a[0]).instantiate(); var z: Vector3 = n.get_meta("size"); var from := Vector3(0.5, 0.55, z.z * 0.5 + 2.2)
		var b := Basis.looking_at(Vector3(0.12, 0.38, z.z * 0.5 - 0.2) - from); var t := tan(deg_to_rad(17.0)); var d := (b * Vector3((float(a[1]) * 2.0 - 1.0) * t * 1200.0 / 720.0, (1.0 - float(a[2]) * 2.0) * t, -1.0)).normalized()
		var m: Mesh = n.get_node("Body").mesh; var near := {}
		for s in m.get_surface_count():
			var v: PackedVector3Array = m.surface_get_arrays(s)[0]
			for p in v:
				if p.y > 0.6 or p.z < z.z * 0.5 - 0.6: continue
				var c := from + d * (p - from).dot(d)
				if c.distance_to(p) < 0.055: var k := snappedf(p.z, 0.02); near.get_or_add(k, []).append(p)
		print("PIPE ", q); var ks := near.keys(); ks.sort(); ks.reverse()
		for k in ks.slice(0, 9):
			var lo := Vector3.INF; var hi := -Vector3.INF
			for p in near[k]: lo = lo.min(p); hi = hi.max(p)
			print("  z %.2f n %d x %.3f..%.3f y %.3f..%.3f" % [k, near[k].size(), lo.x, hi.x, lo.y, hi.y])
	quit()
