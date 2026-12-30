extends RefCounted
# The club's logo on the rear window. The window of each car is measured beforehand (dev/rear_glass.gd -> data/rear_glass.json); the sticker follows its curve.
# In the kit: logo 0 none, 1 white, 2 white with the plane and the words in red; logo_at 0 middle, 1 top left, 2 top right, both leaning 45 degrees; logo_size 0..8
const HULL := [Vector2(-0.445, -0.277), Vector2(-0.113, -0.473), Vector2(0.1, -0.477), Vector2(0.44, -0.27), Vector2(0.443, -0.255), Vector2(0.24, 0.305), Vector2(0.0, 0.477), Vector2(-0.366, 0.245), Vector2(0.366, 0.245)]   # outline of the picture, from tools/logo/make.py
const EDGE := 0.02      # glass left free around it in the middle
const TIGHT := 0.004    # and in a corner, where it sits right against the frame
const N := 14           # squares along each side
static var table := {}
static var spots := {}
static func of(id: String) -> Dictionary:
	if table.is_empty(): table = JSON.parse_string(FileAccess.get_file_as_string("res://data/rear_glass.json"))
	return table.get(id, {})
static func _half(q: Dictionary, v: float) -> float:   # half the width of the window at this height, less than nothing outside it
	var k: float = (v - q.from) / 0.02; var w: Array = q.wide
	if k < 0.0 or k > w.size() - 1: return -1.0
	var i := mini(int(k), w.size() - 2); return lerpf(w[i], w[i + 1], k - i)
static func _run(q: Dictionary, v: float) -> Vector2:   # free glass beside the middle at this height: from, to
	var k: float = (v - q.low) / 0.02; var w: Array = q.runs
	if k < 0.0 or k > w.size() - 1: return Vector2(9.0, -9.0)
	var i := mini(int(k), w.size() - 2); return Vector2(maxf(w[i][0], w[i + 1][0]), lerpf(w[i][1], w[i + 1][1], k - i))
static func _fits(q: Dictionary, h: Array, c: Vector2, s: float, side: int) -> bool:
	for p: Vector2 in h:
		var a := c + p * s
		if side:   # a corner sticker stays on its own half
			var r := _run(q, a.y + (TIGHT if p.y > 0.0 else -TIGHT))
			if a.x * side < r.x or a.x * side + TIGHT > r.y: return false
			continue
		if absf(a.x) + EDGE > _half(q, a.y + (EDGE if p.y > 0.0 else -EDGE)): return false
	return true
static func _place(q: Dictionary, h: Array, s: float, side: int) -> Vector2:   # INF = too big. A corner: as far up and out as it goes
	var lo: float = q.low if side else q.from; var hi: float = lo + ((q.runs if side else q.wide).size() - 1) * 0.02; var best := Vector2.INF; var most := -INF; var mid := (lo + hi) * 0.5
	for i in 81:
		var v := lerpf(lo, hi, i / 80.0)
		for j in (91 if side else 1):
			var c := Vector2(j * 0.01 * side, v); var good := v + absf(c.x) if side else -absf(v - mid)
			if good > most and _fits(q, h, c, s, side): most = good; best = c
	return best
static func spot(id: String, at: int, size: int) -> Array:   # [middle, width, turn]: size 8 is the largest that fits
	var key := "%s %d %d" % [id, at, size]
	if spots.has(key): return spots[key]
	var q := of(id); var side: int = [0, -1, 1][at]; var turn := -side * PI / 4.0; var h := HULL.map(func(p): return p.rotated(turn)); var a := 0.05; var b := 1.0
	for i in 9:
		var m := (a + b) * 0.5
		if _place(q, h, m, side) == Vector2.INF: b = m
		else: a = m
	var s := a * (0.2 + 0.1 * size); spots[key] = [_place(q, h, s, side), s, turn]; return spots[key]
static func bulge(q: Dictionary, p: Vector2) -> float:
	var o := 0.0; var u := p.x * p.x * 2.25; var v := p.y * 2.5; var b: Array = q.bow; var a := 1.0
	for i in 4: o += a * (b[i * 4] + v * (b[i * 4 + 1] + v * (b[i * 4 + 2] + v * b[i * 4 + 3]))); a *= u
	return o
static func pane(n: Node3D, id: String) -> void:   # the X5's model has a hole where its rear window should be
	var q := of(id); var body := n.get_node_or_null("Body") as MeshInstance3D
	if not q.has("pane") or not body: return
	var mat: Material = null
	for i in body.mesh.get_surface_count(): var a := body.get_active_material(i); if a and a.get_meta("kind", "") == "glass": mat = a
	var up := Vector3(0, q.up[0], q.up[1]); var out := Vector3(0, -up.z, up.y); var o := Vector3(0, q.at[0], q.at[1]); var w: Array = q.wide; var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_smooth_group(0)
	for r in range(-1, w.size() + 1):
		var half: float = w[clampi(r, 0, w.size() - 1)] + 0.025; var v: float = q.from + r * 0.02
		for x in 17: var p := Vector2((x / 8.0 - 1.0) * half, v); t.add_vertex(o + Vector3.RIGHT * p.x + up * p.y + out * (bulge(q, p) + q.lift - 0.004))
	for r in w.size() + 1: for x in 16: var i := r * 17 + x; for k in [i, i + 17, i + 1, i + 1, i + 17, i + 18]: t.add_index(k)
	t.generate_normals(); var m := MeshInstance3D.new(); m.name = "Pane"; m.mesh = t.commit(); m.material_override = mat; m.visibility_range_end = body.visibility_range_end; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = body.gi_mode; n.add_child(m)
static func fit(n: Node3D, ms: Array, id: String, a: Dictionary) -> void:
	var m := n.get_node_or_null("Logo") as MeshInstance3D
	if m: ms.erase(m.material_override); m.name = "Gone"; m.queue_free()
	var q := of(id)
	if not a.get("logo", 0) or q.is_empty(): return
	var sp := spot(id, a.logo_at, a.logo_size); var up := Vector3(0, q.up[0], q.up[1]); var out := Vector3(0, -up.z, up.y); var o := Vector3(0, q.at[0], q.at[1])
	var at := func(p: Vector2) -> Vector3: return o + Vector3.RIGHT * p.x + up * p.y + out * (bulge(q, p) + q.lift)
	var V := PackedVector3Array(); var W := PackedVector3Array(); var T := PackedVector2Array(); var I := PackedInt32Array()
	for y in N + 1: for x in N + 1:
		var t := Vector2(x, y) / N; var p: Vector2 = sp[0] + (Vector2(t.x - 0.5, 0.5 - t.y) * sp[1]).rotated(sp[2]); var c: Vector3 = at.call(p)
		V.append(c); T.append(t); W.append((at.call(p + Vector2(0.01, 0)) - c).cross(at.call(p + Vector2(0, 0.01)) - c).normalized())
		if x < N and y < N: var i := y * (N + 1) + x; I.append_array([i, i + 1, i + N + 1, i + 1, i + N + 2, i + N + 1])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_NORMAL] = W; ar[Mesh.ARRAY_TEX_UV] = T; ar[Mesh.ARRAY_INDEX] = I
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); m = MeshInstance3D.new(); m.name = "Logo"; m.mesh = me
	var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/logo.gdshader"); mat.render_priority = 1; mat.set_meta("kind", "logo"); mat.set_shader_parameter("alb", preload("res://assets/ui/october_logo.webp")); mat.set_shader_parameter("red", float(a.logo == 2)); mat.set_shader_parameter("dirt", 0.05)
	m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var body := n.get_node_or_null("Body") as MeshInstance3D; m.visibility_range_end = body.visibility_range_end if body else 46.0
	n.add_child(m); ms.append(mat)
