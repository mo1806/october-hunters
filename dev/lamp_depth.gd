extends SceneTree
# dev/lamps.txt (what was read off the pictures of dev/lamp_ruler) -> data/lamps.json, with how far out each lamp stands
# F x,y ..  = the front lamps of one side, the big one first; R x,y,width,height[,middle] = the red glass
const ROUND := {"carens": 0.030, "cerato": 0.028, "evo9": 0.032, "e36": 0.034, "p930": 0.085, "hiace": 0.075, "gclass": 0.080, "kamaz": 0.085, "vaz2104": 0.070, "golf4": 0.042}
func _init() -> void:
	var out := {}
	for l in FileAccess.get_file_as_string("res://dev/lamps.txt").split("\n", false):
		var w := l.split(" ", false); var n: Node3D = load("res://assets/cars/%s.scn" % w[0]).instantiate(); var tri := PackedVector3Array(); var side := ""; var o := {"f": [], "r": []}
		for m in n.get_children(): if m is MeshInstance3D and not m.name in ["FL", "FR", "RL", "RR", "Shade", "Far"]: tri.append_array(m.transform * m.mesh.get_faces())
		for q in w.slice(1):
			if q in ["F", "R"]: side = q; continue
			var v := Array(q.split(",")).map(func(x): return float(x)); var mid: float = v[4] if v.size() > 4 else 0.0
			var z: float = (hit(tri, mid + v[0], v[1], side == "F") + hit(tri, mid - v[0], v[1], side == "F")) * 0.5
			if absf(z) > 90: push_error("%s: nothing at %s" % [w[0], q])
			if side == "F": o.f.append([v[0], v[1], snappedf(z, 0.001), ROUND.get(w[0], 0.055)])
			else: o.r = [v[0], v[1], snappedf(z, 0.001), v[2] * 0.5, v[3] * 0.5, mid]
		out[w[0]] = o; print(w[0], " ", o, " size ", n.get_meta("size").z * 0.5); n.free()
	var f := FileAccess.open("res://data/lamps.json", FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); quit()
func hit(t: PackedVector3Array, x: float, y: float, front: bool) -> float:
	var best := 99.0; var p := Vector2(x, y)
	for i in range(0, t.size(), 3):
		var a := t[i]; var b := t[i + 1]; var c := t[i + 2]
		if minf(a.x, minf(b.x, c.x)) > x or maxf(a.x, maxf(b.x, c.x)) < x or minf(a.y, minf(b.y, c.y)) > y or maxf(a.y, maxf(b.y, c.y)) < y: continue
		var A := Vector2(a.x, a.y); var e := Vector2(b.x, b.y) - A; var g := Vector2(c.x, c.y) - A; var d := e.cross(g)
		if absf(d) < 1e-9: continue
		var r := p - A; var u := r.cross(g) / d; var v := e.cross(r) / d
		if u < 0 or v < 0 or u + v > 1: continue
		var z := a.z + u * (b.z - a.z) + v * (c.z - a.z); best = minf(best, z if front else -z)
	return best if front else -best
