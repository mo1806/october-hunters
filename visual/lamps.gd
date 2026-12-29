extends RefCounted
# Where the lamps of every car really are (data/lamps.json, measured with dev/lamp_ruler) and the glow that sits on them.
const RING := ["carens", "cerato", "evo9", "e36"]        # their lamps are drawn lit already: only a small bulb on top
const LIT := ["carens", "cerato", "evo9"]                # and so are their red ones
static var table := {}
static var made := {}
static var mat: ShaderMaterial
static func at(id: String, z: Vector3) -> Dictionary:   # {"f": [[x, y, z, radius]..], "r": [x, y, z, half width, half height, middle]}
	if table.is_empty(): table = JSON.parse_string(FileAccess.get_file_as_string("res://data/lamps.json"))
	return table.get(id, {"f": [[z.x * 0.34, minf(z.y * 0.46, 1.05), -z.z * 0.5 + 0.10, 0.055]], "r": [z.x * 0.33, minf(z.y * 0.55, 1.05), z.z * 0.5 - 0.05, 0.13, 0.07, 0.0]})
# one square: kind 0 lies on the road, 1 = bulb, 2 = the red glass, 3 = the shine around a lamp
static func _put(st: SurfaceTool, kind: int, c: Vector3, n: Vector3, half: Vector2, col: Color) -> void:
	for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
		st.set_color(col); st.set_normal(n); st.set_uv(Vector2(q.x + 4.0 * kind, q.y)); st.set_uv2(half); st.add_vertex(c + Vector3(q.x * half.x, 0, -q.y * half.y) if kind == 0 else c)
static func _piece(key: String, far: float, fill: Callable) -> MeshInstance3D:
	if not mat: mat = Build.shader("res://shaders/beam.gdshader", {})
	if not made.has(key): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); fill.call(st); made[key] = st.commit()
	var m := MeshInstance3D.new(); m.mesh = made[key]; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.extra_cull_margin = 0.5; m.visibility_range_end = far; return m
static func beam(id: String, z: Vector3) -> MeshInstance3D:   # by night: white in front, red behind, a patch on the road
	return _piece("beam%s%s" % [id, z], 700.0, func(st: SurfaceTool) -> void:
		var a := at(id, z); var r: Array = a.r
		for s in [-1.0, 1.0]:
			for i in a.f.size():
				var f: Array = a.f[i]; var c := Vector3(s * f[0], f[1], f[2] - 0.02)
				_put(st, 1, c, Vector3.FORWARD, Vector2(f[3], f[3]), Color(1.0, 0.95, 0.86, 1.0))
				if i == 0: _put(st, 3, c, Vector3.FORWARD, Vector2(0.34, 0.34), Color(1.0, 0.92, 0.78, 0.30 if id in RING else 0.55))
			var b := Vector3(r[5] + s * r[0], r[1], r[2] + 0.02)
			if not id in LIT: _put(st, 2, b, Vector3.BACK, Vector2(r[3], r[4]), Color(1.0, 0.02, 0.012, 0.35))
			_put(st, 3, b, Vector3.BACK, Vector2(r[3] + 0.10, r[4] + 0.10), Color(1.0, 0.03, 0.015, 0.4))
		_put(st, 0, Vector3(0, 0.07, -z.z * 0.5 - 8.0), Vector3.UP, Vector2(2.7, 8.5), Color(1.0, 0.90, 0.74, 0.085)))
static func brake(id: String, z: Vector3) -> MeshInstance3D:
	return _piece("brake%s%s" % [id, z], 350.0, func(st: SurfaceTool) -> void:
		var r: Array = at(id, z).r
		for s in [-1.0, 1.0]:
			var b := Vector3(r[5] + s * r[0], r[1], r[2] + 0.03)
			if not id in LIT: _put(st, 2, b, Vector3.BACK, Vector2(r[3], r[4]), Color(1.0, 0.10, 0.05, 1.0))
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
