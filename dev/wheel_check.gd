extends Node
# Measures every wheel of the cars people drive: does it turn round its own middle, straight, and does something turn with it that should stand still.
# headless: dev/gd.sh 600 LOG --headless res://dev/wheel_check.tscn -- [ids…] [--light] [--pieces]. Lines: WHEEL id wheel | faults
const N := 48
func _ready() -> void:
	var arg := Array(OS.get_cmdline_user_args()); var ids := arg.filter(func(a): return Garage.SPECS.has(a)); var bad := 0; var cars := {}
	if ids.is_empty(): ids = Garage.SPECS.keys()
	for id: String in ids:
		var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); var W: Array = n.get_meta("wheels")
		for i in 4:
			var k: String = ["FL", "FR", "RL", "RR"][i]; var m := n.get_node_or_null(k) as MeshInstance3D
			if not m: print("WHEEL ", id, " ", k, " | MISSING"); bad += 1; cars[id] = 1; continue
			var mesh: Mesh = m.mesh
			if "--light" in arg:
				var p := "res://assets/light/%s_%s.res" % [id, k.to_lower()]
				if not ResourceLoader.exists(p): continue
				mesh = load(p)
			var q := look(mesh, W[i][1], signf(W[i][0].x)); var f := PackedStringArray()
			if q.off > 0.004: f.append("OFF %.1fmm (y %.1f z %.1f)" % [q.off * 1000, q.cy * 1000, q.cz * 1000])
			if q.tilt > 0.6: f.append("TILT %.1f°" % q.tilt)
			if absf(q.r - W[i][1]) > 0.012: f.append("SIZE %.3f told %.3f" % [q.r, W[i][1]])
			if q.wave > 0.006: f.append("UNROUND %.1fmm" % (q.wave * 1000))
			if absf(W[i][0].y - q.r) > 0.015: f.append("GROUND %.1fmm" % ((W[i][0].y - q.r) * 1000))
			if m.position.distance_to(W[i][0]) > 0.003: f.append("PLACE")
			if q.still.size(): f.append("STILL %d pieces %d tris" % [q.still.size(), q.stris])
			if q.gaps: f.append("NO OUTLINE %d" % q.gaps)
			if q.tilt < 0: f.append("NO TYRE")
			if f.size(): bad += 1; cars[id] = 1
			print("WHEEL ", id, " ", k, " r %.3f x %.3f..%.3f pcs %d tris %d | " % [q.r, q.x0, q.x1, q.count, q.tris], ", ".join(f) if f.size() else "ok")
			if "--pieces" in arg: for s in q.still: print("    ", s)
		n.free()
	print("WHEELS bad=", bad, " cars=", cars.size(), " ", cars.keys()); get_tree().quit()
# corners at one place are one; pieces = what hangs together
static func pieces(mesh: Mesh) -> Array:
	var at := {}; var pos := PackedVector3Array(); var up := PackedInt32Array(); var tri := []
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s); var v: PackedVector3Array = a[0]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size())); var to := PackedInt32Array(); to.resize(v.size())
		for j in v.size():
			var c := Vector3i((v[j] * 4000.0).round())
			if not at.has(c): at[c] = pos.size(); pos.append(v[j]); up.append(up.size())
			to[j] = at[c]
		for t in range(0, ix.size() - 2, 3):
			var g := [to[ix[t]], to[ix[t + 1]], to[ix[t + 2]]]; tri.append([s, t, g[0]])
			var r0 := root(up, g[0]); for z in [1, 2]: up[root(up, g[z])] = r0
	var out := {}
	for t in tri: out.get_or_add(root(up, t[2]), []).append(t)
	var all := []
	var pts := {}
	for j in pos.size(): pts.get_or_add(root(up, j), []).append(pos[j])
	for r in out: all.append({"tri": out[r], "v": PackedVector3Array(pts[r])})
	return all
static func root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i: up[i] = up[up[i]]; i = up[i]
	return i
static func measure(p: Dictionary) -> void:
	var a := AABB(p.v[0], Vector3.ZERO); var lo := 9.0; var hi := 0.0; var bins := {}
	for q: Vector3 in p.v: a = a.expand(q); var r := Vector2(q.y, q.z).length(); lo = minf(lo, r); hi = maxf(hi, r); bins[int(fposmod(atan2(q.z, q.y), TAU) / TAU * N)] = 1
	var gap := 0; var run := 0
	for i in N * 2:
		run = 0 if bins.has(i % N) else run + 1
		gap = maxi(gap, run)
	var c := a.get_center(); p.box = a; p.lo = lo; p.hi = hi; p.arc = 360.0 * (N - mini(gap, N)) / N; p.ang = atan2(c.z, c.y); p.cr = Vector2(c.y, c.z).length()
static func look(mesh: Mesh, r: float, side: float) -> Dictionary:
	var ps := pieces(mesh); var v := PackedVector3Array(); var tris := 0
	for p in ps: measure(p); v.append_array(p.v); tris += p.tri.size()
	# the outline as it is seen when the wheel turns: the hull of all corners, looked at in 48 directions
	var flat := PackedVector2Array(); var x0 := 9.0; var x1 := -9.0
	for q in v:
		x0 = minf(x0, q.x * side); x1 = maxf(x1, q.x * side); if Vector2(q.y, q.z).length() > r * 0.6: flat.append(Vector2(q.y, q.z))
	var hull := Geometry2D.convex_hull(flat); var o := []; var gaps := 0
	for b in N:
		var d := Vector2.from_angle(TAU * b / N); var hit := 0.0
		for j in hull.size() - 1:
			var z: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, d * 2.0, hull[j], hull[j + 1])
			if z != null: hit = maxf(hit, (z as Vector2).length())
		if hit > r * 0.5: o.append(d * hit)
		else: gaps += 1
	var c := Vector2.ZERO; var rad := r
	for k in 12:   # Gauss-Newton on a circle
		var g := Vector2.ZERO; var m := 0.0
		for q in o: m += (q - c).length()
		rad = m / maxi(1, o.size())
		for q in o: var e: Vector2 = q - c; g += e.normalized() * (e.length() - rad)
		c += g * 2.0 / maxi(1, o.size())
	var wave := 0.0; for q in o: wave = maxf(wave, absf((q - c).length() - rad))
	# the lean: the tyre as a sheet of rubber, its own axle against the axle it turns round
	var big := {}; var tyre := 0.0
	for p in ps:
		if p.arc > 340.0 and p.hi > rad * 0.93:
			var ar := 0.0; var mid := Vector3.ZERO; var xx := 0.0; var yy := 0.0; var zz := 0.0; var xy := 0.0; var xz := 0.0; var arrs := {}
			for t in p.tri:
				if not arrs.has(t[0]): arrs[t[0]] = mesh.surface_get_arrays(t[0])
				var vs: PackedVector3Array = arrs[t[0]][0]; var ix: PackedInt32Array = arrs[t[0]][Mesh.ARRAY_INDEX] if arrs[t[0]][Mesh.ARRAY_INDEX] else PackedInt32Array(range(vs.size()))
				var A := vs[ix[t[1]]]; var B := vs[ix[t[1] + 1]]; var C := vs[ix[t[1] + 2]]; var m3 := (A + B + C) / 3.0; if Vector2(m3.y, m3.z).length() < rad * 0.72: continue
				var w := (B - A).cross(C - A).length(); ar += w; mid += m3 * w; xx += w * m3.x * m3.x; yy += w * m3.y * m3.y; zz += w * m3.z * m3.z; xy += w * m3.x * m3.y; xz += w * m3.x * m3.z
			if ar <= tyre: continue
			tyre = ar; mid /= ar; big = {"xy": xy / ar - mid.x * mid.y, "xz": xz / ar - mid.x * mid.z, "d": (yy + zz) * 0.5 / ar - xx / ar + mid.x * mid.x}
	var tilt := rad_to_deg(Vector2(big.xy, big.xz).length() / maxf(big.d, 0.001)) if big else -1.0
	var still := []; var st := 0
	for i in ps.size():
		if stands(ps, i, rad): var p: Dictionary = ps[i]; st += p.tri.size(); still.append("arc %.0f r %.3f..%.3f x %.3f..%.3f at %.0f° tris %d" % [p.arc, p.lo, p.hi, p.box.position.x * side, p.box.end.x * side, rad_to_deg(p.ang), p.tri.size()])
	return {"off": c.length(), "cy": c.x, "cz": c.y, "r": rad, "wave": wave, "tilt": tilt, "still": still, "stris": st, "count": ps.size(), "tris": tris, "x0": x0, "x1": x1, "gaps": gaps}
# a piece on one side of the axle only, bigger than a nut, with no twin elsewhere round the wheel: a caliper, an arm, a hose
static func stands(ps: Array, i: int, rad: float) -> bool:
	var p: Dictionary = ps[i]
	if p.arc > 170.0 or p.cr < rad * 0.12: return false
	var s: Vector3 = p.box.size; if s.length() < 0.07 or p.tri.size() < 12: return false
	for j in ps.size():
		if j == i: continue
		var q: Dictionary = ps[j]
		if absf(q.lo - p.lo) < 0.012 and absf(q.hi - p.hi) < 0.012 and absf(q.box.position.x - p.box.position.x) < 0.012 and absf(q.box.end.x - p.box.end.x) < 0.012 and absf(angle_difference(q.ang, p.ang)) > 0.25 and absf(q.arc - p.arc) < 16.0: return false
	return true
