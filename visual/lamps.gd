extends RefCounted
# Where the lamps of every car really are (data/lamps.json, measured with dev/lamp_ruler) and the glow that sits on them.
const RING := ["carens", "cerato", "evo9", "e36", "f30", "f80"]        # their lamps are drawn lit already: only a small bulb on top
const LIT := ["carens", "cerato", "evo9", "f30", "f80"]                # and so are their red ones
# what is inside the glass, by the year of the car: a halogen bulb in a fluted mirror when not named here
const LENS := ["amggt", "astra", "e90", "elantra", "f30", "f80", "gclass", "jact5", "jacs3", "lancermid", "lc200", "mazda3", "p3008", "sentra", "sportage", "trackhawk", "tucson", "w204", "w212", "w222", "x5m", "xlv", "fortuner"]   # a round lens in a ring of light
const CELLS := ["formentor", "leon", "oct24", "octpro", "octrs", "id6", "tiggo8", "k4", "corolla22", "p508", "p508gt"]   # LED blocks side by side
const BARS := ["p508", "p508gt", "p3008", "x5m", "f30", "f80", "e90", "w212", "w222", "amggt", "id6", "tiggo8", "trackhawk", "gclass", "tucson"]   # behind: glowing bars,
const RIM := ["corolla22", "k4", "formentor", "leon", "oct24", "octpro", "octrs", "mazda3"]                                                    # a bright outline,
const DOTS := ["w204", "elantra", "sportage", "lc200", "fortuner", "sentra", "jact5", "jacs3", "astra", "lancermid", "xlv"]                              # or rows of single LEDs; bulbs behind ribs for the rest
static func inside(id: String) -> float: return 2.0 if id in CELLS else 1.0 if id in LENS else 0.0
static func behind(id: String) -> float: return 3.0 if id in RIM else 2.0 if id in BARS else 1.0 if id in DOTS else 0.0
static var table := {}
static var made := {}
static var mat: ShaderMaterial
static func at(id: String, z: Vector3) -> Dictionary:   # {"f": [[x, y, z, radius]..], "r": [x, y, z, half width, half height, middle]}
	if table.is_empty(): table = JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json"))
	return table.get(id, {"f": [[z.x * 0.34, minf(z.y * 0.46, 1.05), -z.z * 0.5 + 0.10, 0.055]], "r": [z.x * 0.33, minf(z.y * 0.55, 1.05), z.z * 0.5 - 0.05, 0.13, 0.07, 0.0]})
# one square: kind 0 lies on the road, 1 = bulb, 2 = the red glass, 3 = the shine around a lamp, 4 = headlight with its inside (half.y = which), 5 = red lamp with its inside (red of the colour = which / 4, green = brake), 6 = one small LED
static func _put(st: SurfaceTool, kind: int, c: Vector3, n: Vector3, half: Vector2, col: Color) -> void:
	for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		st.set_color(col); st.set_normal(n); st.set_uv(Vector2(q.x + 4.0 * kind, q.y)); st.set_uv2(half); st.add_vertex(c + Vector3(q.x * half.x, 0, -q.y * half.y) if kind == 0 else c)
static func _piece(key: String, far: float, fill: Callable) -> MeshInstance3D:
	if not mat: mat = Build.shader("res://shaders/beam.gdshader", {})
	if not made.has(key): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); fill.call(st); made[key] = st.commit()
	var m := MeshInstance3D.new(); m.mesh = made[key]; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.extra_cull_margin = 0.5; m.visibility_range_end = far; return m
static func beam(id: String, z: Vector3, tint := Color.WHITE) -> MeshInstance3D:   # tint: lamps of another colour. By night: white in front, red behind, a patch on the road
	return _piece("beam%s%s%s" % [id, z, tint], 700.0, func(st: SurfaceTool) -> void:
		var a := at(id, z); var r: Array = a.r
		for s in [-1.0, 1.0]:
			for i in a.f.size():
				var f: Array = a.f[i]; var c := Vector3(s * f[0], f[1], f[2] - 0.02)
				if id in RING: _put(st, 1, c, Vector3.FORWARD, Vector2(f[3], f[3]), Color(1.0, 0.95, 0.86, 1.0) * tint)
				else: _put(st, 4, c, Vector3.FORWARD, Vector2(f[3] * 1.12, inside(id)), Color(1.0, 0.95, 0.86, 1.0) if inside(id) == 0.0 else Color(0.90, 0.95, 1.0, 1.0))
				if i == 0: _put(st, 3, c, Vector3.FORWARD, Vector2(0.34, 0.34), Color(1.0, 0.92, 0.78, 0.30 if id in RING else 0.55) * tint)
			if inside(id) > 0.0 and a.f.size() > 1:   # the row of small day lights that follows the lamp
				var p := Vector3(s * a.f[0][0], a.f[0][1], a.f[0][2] - 0.02); var q := Vector3(s * a.f[1][0], a.f[1][1], a.f[1][2] - 0.02); var up := 0.066 if id in ["f30", "f80", "e90", "x5m", "w212", "w204", "lc200", "sportage", "tiggo8", "fortuner"] else -0.066
				for i in 13: _put(st, 6, p.lerp(q, -0.28 + 1.56 * i / 12.0) + Vector3(0, up * (1.0 - 0.35 * absf(i / 6.0 - 1.0)), 0), Vector3.FORWARD, Vector2(0.0085, 0.0085), Color(0.88, 0.95, 1.0, 1.0))
			var b := Vector3(r[5] + s * r[0], r[1], r[2] + 0.02)
			if not id in LIT: _put(st, 5, b, Vector3.BACK, Vector2(r[3], r[4]), Color(behind(id) * 0.25, 0.0, 0.0, 0.35))
			_put(st, 3, b, Vector3.BACK, Vector2(r[3] + 0.10, r[4] + 0.10), Color(1.0, 0.03, 0.015, 0.4))
		_put(st, 0, Vector3(0, 0.07, -z.z * 0.5 - 8.0), Vector3.UP, Vector2(2.7, 8.5), Color(1.0, 0.90, 0.74, 0.085) * tint.lerp(Color.WHITE, 0.35)))
static func brake(id: String, z: Vector3) -> MeshInstance3D:
	return _piece("brake%s%s" % [id, z], 350.0, func(st: SurfaceTool) -> void:
		var r: Array = at(id, z).r
		for s in [-1.0, 1.0]:
			var b := Vector3(r[5] + s * r[0], r[1], r[2] + 0.03)
			if not id in LIT: _put(st, 5, b, Vector3.BACK, Vector2(r[3], r[4]), Color(behind(id) * 0.25, 1.0, 0.0, 1.0))
			_put(st, 3, b, Vector3.BACK, Vector2(r[3] + 0.16, r[4] + 0.16), Color(1.0, 0.07, 0.03, 1.0)))
static func sides(id: String, z: Vector3) -> Array[MeshInstance3D]:   # the yellow ones that blink: [right, left], front and back
	var out: Array[MeshInstance3D] = []
	for x: float in [1.0, -1.0]:
		var m := _piece("side%s%s%s" % [id, z, x], 260.0, func(st: SurfaceTool) -> void:
			var a := at(id, z); var f: Array = a.f[0]; var r: Array = a.r
			for q in [[Vector3(x * (f[0] + 0.05), f[1], f[2] - 0.02), Vector3.FORWARD], [Vector3(r[5] + x * (r[0] + r[3] * 0.4), r[1], r[2] + 0.04), Vector3.BACK]]:
				_put(st, 1, q[0], q[1], Vector2(0.06, 0.06), Color(1.0, 0.45, 0.05, 1.0)); _put(st, 3, q[0], q[1], Vector2(0.26, 0.26), Color(1.0, 0.36, 0.02, 1.0)))
		m.visible = false; out.append(m)
	return out
