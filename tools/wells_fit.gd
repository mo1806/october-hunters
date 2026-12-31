extends Node
# How far out the body stands round every wheel, so that the black inner wings (Car._house) never look out of it. Writes OUT= json. Args: ids…   All into data/wells.json with tools/wells_join.py
# per car: front then back: at the outer radius (1.42 of the wheel) and at the inner one (1.14), 23 angles from -0.42 to PI + 0.42; 0 = no body there
const N := 22
func _ready() -> void:
	var out := {}
	for id: String in OS.get_cmdline_user_args():
		var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); var W: Array = n.get_meta("wheels"); var pts := []
		for w in 4:
			for k: float in [1.42, 1.14]:
				for i in N + 1: var a := lerpf(-0.42, PI + 0.42, float(i) / N); pts.append([W[w][0].y + sin(a) * W[w][1] * k, W[w][0].z + cos(a) * W[w][1] * k, signf(W[w][0].x), 0.0])
		for m in n.get_children():
			if not m is MeshInstance3D or String(m.name) in ["FL", "FR", "RL", "RR", "Far", "Shade"]: continue
			for s in m.mesh.get_surface_count():
				var arr: Array = m.mesh.surface_get_arrays(s); var v: PackedVector3Array = arr[0]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var near := PackedInt32Array(); near.resize(v.size())
				for i in v.size():   # which wheel a corner is near: the rest of the car is not looked at
					near[i] = -1
					for w in 4:
						if signf(W[w][0].x) == signf(v[i].x) and absf(v[i].x) > 0.45 and Vector2(v[i].y - W[w][0].y, v[i].z - W[w][0].z).length() < W[w][1] * 1.75: near[i] = w; break
				for t in range(0, ix.size(), 3):
					var w := near[ix[t]]
					if w < 0: w = near[ix[t + 1]]
					if w < 0: w = near[ix[t + 2]]
					if w < 0: continue
					var a := v[ix[t]]; var b := v[ix[t + 1]]; var c := v[ix[t + 2]]; var y0 := minf(a.y, minf(b.y, c.y)); var y1 := maxf(a.y, maxf(b.y, c.y)); var z0 := minf(a.z, minf(b.z, c.z)); var z1 := maxf(a.z, maxf(b.z, c.z))
					for j in range(w * (N + 1) * 2, (w + 1) * (N + 1) * 2):
						var q: Array = pts[j]
						if q[0] < y0 or q[0] > y1 or q[1] < z0 or q[1] > z1: continue
						var d := (b.y - a.y) * (c.z - a.z) - (b.z - a.z) * (c.y - a.y)
						if absf(d) < 1e-12: continue
						var u: float = ((q[0] - a.y) * (c.z - a.z) - (q[1] - a.z) * (c.y - a.y)) / d; var e: float = ((b.y - a.y) * (q[1] - a.z) - (b.z - a.z) * (q[0] - a.y)) / d
						if u >= 0.0 and e >= 0.0 and u + e <= 1.0: q[3] = maxf(q[3], absf(a.x + (b.x - a.x) * u + (c.x - a.x) * e))
		var row := []
		for w: int in [0, 2]:
			for k in 2:
				var l := []; for i in N + 1: var j := (w * 2 + k) * (N + 1) + i; var o := j + (N + 1) * 2; l.append(snappedf(minf(pts[j][3], pts[o][3]), 0.001))
				row.append(l)
		out[id] = row; print("WELL ", id); n.free()
	var f := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); get_tree().quit()
