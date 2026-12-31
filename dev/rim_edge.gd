extends Node
# Where rim and tyre meet in every car: the round pieces of a front and a back wheel, as shares of the tyre. headless
func _ready() -> void:
	var C := preload("res://dev/wheel_check.gd"); var ids := Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = Garage.SPECS.keys() + ["hiace"]
	for id: String in ids:
		var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); var W: Array = n.get_meta("wheels")
		for i in [0, 2]:
			var m := n.get_node(["FL", "FR", "RL", "RR"][i]) as MeshInstance3D; var r: float = W[i][1]; var sd := signf(W[i][0].x); var ps: Array = C.pieces(m.mesh); var l := []; var a := []
			for p in ps:
				C.measure(p); if p.arc < 340.0 or p.hi < r * 0.55: continue
				var ms := {}; for t in p.tri: ms[t[0]] = ms.get(t[0], 0) + 1
				l.append([p.hi / r, "%.3f-%.3f x%+.3f..%+.3f s%s" % [p.lo / r, p.hi / r, minf(p.box.position.x * sd, p.box.end.x * sd), maxf(p.box.position.x * sd, p.box.end.x * sd), str(ms).replace(" ", "")]])
			l.sort_custom(func(x, y): return x[0] > y[0]); print("EDGE ", id, " ", "FR"[int(i > 0)], " ", " | ".join(l.slice(0, 6).map(func(x): return x[1])))
		n.free()
	get_tree().quit()
