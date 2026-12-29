extends Node3D
# Potholes and speed bumps of one race. They stand where the number of the race puts them, the same for everybody who plays it.
# A wheel that rolls over one is pushed by its spring (Car.Wheel.jolt), so the car jumps, dips and sounds as it should; nothing is lost.
const CELL := 360.0
const LONG := 1.5               # a bump, metres along
const HIGH := 0.055
var race: Race
var list: Array = []            # [s, off, radius (0 = bump), place], in order along the road
var at := {}                    # racer -> last thing felt, so that each one is heard once
func setup(r: Race) -> void:
	race = r; var rng := RandomNumberGenerator.new(); rng.seed = int(r.cfg.get("seed", 1)) * 31 + 11; var L := r.lane; var a := r.START + 160.0; var b := minf(r.FINISH, L.length - 60.0) - 120.0; var s := a; var next := a + rng.randf_range(300, 900)
	while s < b:
		s += rng.randf_range(55, 210); var off := L.lane_off(rng.randi() % L.lanes) + (0.78 if rng.randf() < 0.5 else -0.78) + rng.randf_range(-0.25, 0.25)
		for k in (2 if rng.randf() < 0.22 else 1): list.append([s + k * 1.7, off + k * 0.5, rng.randf_range(0.34, 0.58), Vector3.ZERO])
		if s > next:
			next = s + rng.randf_range(1300, 2300)
			if L.rise(s + 25.0) < 0.3 and absf(L.slope(s + 25.0)) < 0.004: s += 25.0; list.append([s, 0.0, 0.0, Vector3.ZERO]); s += 20.0
	list = list.filter(func(q): return q[0] < b); list.sort_custom(func(x, y): return x[0] < y[0])
	var cells := {}
	for q in list: q[3] = L.at(q[0], q[1]); var c := int(q[0] / CELL); cells.get_or_add(c, []).append(q)
	var quad := PlaneMesh.new(); quad.size = Vector2(2, 2); quad.material = Build.shader("res://shaders/hole.gdshader", {})
	for c in cells:
		var holes: Array = cells[c].filter(func(q): return q[2] > 0.0); var mid := L.at(c * CELL + CELL * 0.5)
		if holes.size():
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = quad; mm.instance_count = holes.size()
			for i in holes.size(): var q: Array = holes[i]; var f := L.frame(q[0], q[1]); mm.set_instance_transform(i, Transform3D(f.basis.scaled_local(Vector3(q[2] * 1.5, 1, q[2] * 1.9)), f.origin + Vector3.UP * 0.014 - mid)); mm.set_instance_custom_data(i, Color(fposmod(q[0] * 0.137, 1.0), 0, 0))
			_put(mm, mid, null, CELL * 0.5 + 90.0)
		for q in cells[c]: if q[2] == 0.0: _put(null, q[3], _hump(L, q[0]), 420.0)
func _put(mm: MultiMesh, p: Vector3, mesh: Mesh, far: float) -> void:
	var n: GeometryInstance3D
	if mm: var x := MultiMeshInstance3D.new(); x.multimesh = mm; n = x
	else: var x := MeshInstance3D.new(); x.mesh = mesh; n = x
	n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.visibility_range_end = far; add_child(n)
func _hump(L: Lane, s: float) -> Mesh:   # follows the bend of the road
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var o := L.at(s); var w := L.lanes * 1.8 + 0.1; var rows := []
	for i in 9:
		var t := i / 8.0; var z := (t - 0.5) * LONG; var row := []
		for k in 9: var x := lerpf(-w, w, k / 8.0); row.append([L.at(s + z, x) - o + Vector3.UP * (0.012 + HIGH * _bell(z)), Vector2(x, z)])
		rows.append(row)
	for i in 8:
		for k in 8:
			for v in [rows[i][k], rows[i + 1][k + 1], rows[i + 1][k], rows[i][k], rows[i][k + 1], rows[i + 1][k + 1]]: st.set_smooth_group(0); st.set_uv(v[1]); st.add_vertex(v[0])
	st.index(); st.generate_normals(); var m := Build.shader("res://shaders/hump.gdshader", {}); st.set_material(m); return st.commit()
static func _bell(z: float) -> float: return 0.5 + 0.5 * cos(PI * clampf(z / (LONG * 0.5), -1.0, 1.0))
func from(s: float) -> int:   # the first one not yet behind `s`
	var a := 0; var b := list.size()
	while a < b:
		var m := (a + b) / 2
		if list[m][0] < s: a = m + 1
		else: b = m
	return a
func feel(r: Racer) -> void:   # once a step, before the car reads its wheels
	var c := r.car; var i := from(r.s - 4.0); var hit := 0.0; var which := -1
	for w in c.wheels: w.jolt = 0.0
	while i < list.size() and list[i][0] < r.s + 4.0:
		var q: Array = list[i]
		for w in c.wheels:
			if not w.ground: continue
			var d: Vector3 = w.pos - q[3]; var h := 0.0
			if q[2] == 0.0:
				if absf(r.off) < race.lane.lanes * 1.8 + 0.6: h = HIGH * _bell(d.dot(race.lane.dir(q[0])))
			else: h = -0.075 * smoothstep(q[2] * 1.05, q[2] * 0.45, Vector2(d.x, d.z).length())
			if absf(h) > absf(w.jolt): w.jolt = h
			if absf(h) > hit: hit = absf(h); which = i
		i += 1
	if hit > 0.018 and at.get(r, -1) != which and absf(c.speed) > 4.0:
		at[r] = which; race.snd("crash0", null, c.global_position, clampf(absf(c.speed) / 90.0, 0.06, 0.30))
		if race.cams.has(r): race.cams[r].kick = maxf(race.cams[r].kick, clampf(absf(c.speed) / 70.0, 0.1, 0.55))
