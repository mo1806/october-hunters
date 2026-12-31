extends SceneTree
# Where the number plates sit: looks along the car from both ends and finds a flat upright patch as big as a plate -> data/plates.json
# Hand made corrections: height in metres for [front, back]; 0 = none on that end.
const FIX := {"elantra10": [0.475, 0.845], "fiesta": [0.49, 0.83], "corolla20": [0.41, 0.775], "sunny13": [0.41, 0.745], "jacs3": [-1, 0.83], "f30": [0.46, -1], "p508": [-1, 0.50], "id6": [-1, 0.68], "mazda3": [0.43, -1], "p3008": [-1, 0.85], "lada2107b": [0.46, -1], "sentra": [0.37, -1], "sportage": [0.49, -1], "elantra": [0.41, -1], "xlv": [0.63, 0.77], "aveo": [0.41, -1], "cerato": [0.55, 0.73], "corolla80": [0.43, -1], "hilux": [0.61, 0.63], "logan": [0.45, 0.45], "swift": [-1, 0.53], "e36": [0.39, 0.76], "gclass": [0.61, 0.55], "carens": [-1, 0.85], "vaz2104": [0.45, -1], "evo9": [0.55, 0.51], "w222": [0.45, -1], "passatb3": [0.45, -1], "w124": [-1, 0.75], "fortuner": [0.59, -1], "duster": [-1, 0.97], "golf4": [0.41, 0.51], "lc200": [-1, 0.93], "punto": [-1, 0.81], "sunny17": [0.51, -1]}
const WIDE := {"id6": 1.3, "sentra": 1.15, "sportage": 1.3, "xlv": 1.15, "cerato": 1.42, "logan": 1.45, "hilux": 1.45, "swift": 1.3, "vaz2104": 1.4, "carens": 1.15}   # covers the plate that came with the model
const W := 0.40
const H := 0.17
func _init() -> void:
	var out := {}; var a := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at("res://assets/cars"):
		if not f.ends_with(".scn") or f == "etalon.scn": continue
		var id := f.get_basename()
		if a.size() and not a.has(id): continue
		var n: Node3D = (load("res://assets/cars/" + f) as PackedScene).instantiate(); var size: Vector3 = n.get_meta("size"); var o := []
		for e in 2: o.append(find(n, -1.0 if e == 0 else 1.0, size, FIX.get(id, [-1.0, -1.0])[e]))
		for q in o:
			if q.size(): q.append(WIDE.get(id, 1.0))
		out[id] = o; print(id, " ", o); n.free()
	if a.size(): var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/plates.json")); was.merge(out, true); out = was
	FileAccess.open("res://data/plates.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
func find(n: Node3D, s: float, size: Vector3, fix: float) -> Array:
	if fix == 0.0: return []
	var nx := 13; var ny := 60; var g := PackedFloat32Array(); g.resize(nx * ny); g.fill(-99.0); var dx := W / (nx - 1); var y0 := 0.22; var dy := 0.02
	for m in n.get_children():
		if not m is MeshInstance3D or m.name in ["Far", "Shade"] or m.position.length() > 0.2: continue
		for i in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(i); var v: PackedVector3Array = arr[0]; var ix: PackedInt32Array = arr[12] if arr[12] else PackedInt32Array(range(v.size()))
			for t in range(0, ix.size() - 2, 3):
				var p: Vector3 = m.transform * v[ix[t]]; var q: Vector3 = m.transform * v[ix[t + 1]]; var r: Vector3 = m.transform * v[ix[t + 2]]
				if p.z * s < size.z * 0.3: continue
				var lx := minf(p.x, minf(q.x, r.x)); var hx := maxf(p.x, maxf(q.x, r.x)); if lx > W * 0.5 or hx < -W * 0.5: continue
				var d := (q.x - p.x) * (r.y - p.y) - (r.x - p.x) * (q.y - p.y); if absf(d) < 1e-9: continue
				var ly := minf(p.y, minf(q.y, r.y)); var hy := maxf(p.y, maxf(q.y, r.y))
				for iy in range(maxi(0, ceili((ly - y0) / dy)), mini(ny - 1, floori((hy - y0) / dy)) + 1):
					for jx in range(maxi(0, ceili((lx + W * 0.5) / dx)), mini(nx - 1, floori((hx + W * 0.5) / dx)) + 1):
						var x := -W * 0.5 + jx * dx; var y := y0 + iy * dy; var b := ((x - p.x) * (r.y - p.y) - (r.x - p.x) * (y - p.y)) / d; var c := ((q.x - p.x) * (y - p.y) - (x - p.x) * (q.y - p.y)) / d
						if b < -0.001 or c < -0.001 or b + c > 1.001: continue
						g[iy * nx + jx] = maxf(g[iy * nx + jx], s * (p.z + (q.z - p.z) * b + (r.z - p.z) * c))
	var best := INF; var res := []; var k := roundi(H / dy)
	for iy in ny - k:
		var y := y0 + (iy + k * 0.5) * dy
		if fix > 0.0 and absf(y - fix) > 0.012: continue
		var hi := -99.0; var hole := 0; var top := 0.0; var bot := 0.0
		for q in range(iy * nx, (iy + k + 1) * nx):
			hi = maxf(hi, g[q]); hole += int(g[q] < -90.0)
		if hole > 40 or hi < 0: continue
		for x in nx:
			top += maxf(g[(iy + k) * nx + x], hi - 0.25) / nx; bot += maxf(g[iy * nx + x], hi - 0.25) / nx
		var lean := clampf((top - bot) / (k * dy), -0.5, 0.5); var sum := 0.0; var off := -99.0
		for q in range(iy * nx, (iy + k + 1) * nx):
			var up := (q / nx - iy) * dy; sum += minf(absf(maxf(g[q], hi - 0.2) - bot - lean * up), 0.1); off = maxf(off, g[q] - lean * (up - k * 0.5 * dy))
		var cost := sum / (nx * (k + 1)) * 40.0 + absf(lean) * 0.5 + absf(y - (0.52 if s < 0 else 0.78)) * 1.2 + size.z * 0.5 - hi
		if cost < best: best = cost; res = [snappedf(y, 0.001), snappedf(s * (off + 0.006), 0.001), snappedf(lean, 0.001)]
	return res
