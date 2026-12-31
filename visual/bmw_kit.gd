extends RefCounted
# The parts that came with the F30 model itself, in its own places on the 340i and the M3. Meshes: assets/cars/kit/bmw_*.res (tools/bmw_kit.gd).
const PLACE := {"f30": [0.81191, Vector3(-0.00062, -0.14200, 0.00039)], "f80": [0.80836, Vector3(-0.00062, -0.14200, 0.02110)]}   # scale and origin the car was built with, from tools/bmw_make.py
const ROWS := [["m_front", "كسّاحة BMW", ["أصلية", "شفرة", "M بيرفورمانس", "CSL"], 0], ["m_rear", "ديفيوزر BMW", ["أصلي", "شفرات", "GTS", "زعانف"], 0], ["m_wing", "جناح BMW", ["من غير", "رفيع", "CSL", "M بيرفورمانس", "GT عالي", "حلبة"], 0], ["m_hood", "الكبوت", ["أصلي", "بفتحة CSL"], 0], ["m_top", "فوق", ["أصلي", "شيش خلفي", "شنطة سقف", "الاتنين"], 0], ["m_eyes", "لون الفوانيس", ["أبيض أصلي", "أصفر CSL", "أزرق", "أحمر", "أخضر", "بنفسجي"], 0], ["m_col", "لون القطع", ["كاربون", "أسود", "لون العربية"], 0], ["m_pipe", "الشكمان", ["كروم أصلي", "أسود لامع", "تيتانيوم أزرق", "دهبي"], 0]]
static func has(id: String) -> bool: return PLACE.has(id)
static func rows(id: String) -> Array:   # the 340i has the plain bumpers: one lip fits it, none of the diffusers
	if id != "f30": return ROWS.slice(0, -1)   # the exhaust stands with the body, where other cars have theirs
	return [["m_front", "كسّاحة BMW", ["أصلية", "M بيرفورمانس"], 0]] + ROWS.slice(2, -1)
static func list(id: String, a: Dictionary) -> Array:
	var out := []; var plain := id == "f30"
	if a.m_front: out.append("front0" if plain else "front%d" % a.m_front)
	if a.m_rear and not plain: out.append("rear%d" % a.m_rear)
	if a.m_wing: out.append("wing%d" % a.m_wing)
	if a.m_hood: out.append("hood")
	if a.m_top & 1: out.append("louver")
	if a.m_top & 2: out.append("box")
	return out
static func fit(n: Node3D, ms: Array, id: String, a: Dictionary) -> Dictionary:   # gives back the choices with our own parts left out where the original ones sit
	var old := n.get_node_or_null("BmwKit")
	if old: old.free()
	if not has(id): return a
	for i in range(ms.size() - 1, -1, -1): if ms[i].get_meta("kind", "") == "kit": ms.remove_at(i)   # from the last look
	preload("res://visual/bmw_lamps.gd").tint(ms, a.m_eyes, a.m_pipe); var l := list(id, a); var body: MeshInstance3D = n.get_node("Body")
	for s in body.mesh.get_surface_count():
		if body.mesh.surface_get_name(s) != "paint_hood": continue
		if a.m_hood:
			if not body.has_meta("hood"): body.set_meta("hood", body.get_surface_override_material(s))
			var none := StandardMaterial3D.new(); none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; none.albedo_color = Color(0, 0, 0, 0); body.set_surface_override_material(s, none)
		elif body.has_meta("hood"): body.set_surface_override_material(s, body.get_meta("hood")); body.remove_meta("hood")
	if l.is_empty(): return a
	var root := Node3D.new(); root.name = "BmwKit"; n.add_child(root); var main := coat(ms, a)
	var dark := Build.flat(Color(0.02, 0.02, 0.022), 0.6); var amber := Build.flat(Color(1.0, 0.62, 0.05, 0.42), 0.06); amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	for q in l:
		var mesh := placed(id, q); var mi := MeshInstance3D.new(); mi.name = q; mi.mesh = mesh; mi.visibility_range_end = Car.NEAR; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; root.add_child(mi)
		for s in mesh.get_surface_count(): var w: String = mesh.surface_get_name(s); mi.set_surface_override_material(s, dark if w == "dark" or q == "louver" and a.m_col != 2 else amber if w == "amber" else main)
	var b := a.duplicate()
	for q in [["m_wing", "wing"], ["m_front", "lip"], ["m_rear", "diff"]]:
		if a[q[0]] and not (q[0] == "m_rear" and id == "f30"): b[q[1]] = 0
	return b

# the colour of all that is fitted: forged carbon, piano black, or the very paint of the car, with its drawing, its dirt and its dents
static func coat(ms: Array, a: Dictionary) -> Material:
	var paint: ShaderMaterial
	for m in ms:
		if m.get_meta("kind", "") == "kit": return m
		if m.get_meta("kind", "") == "paint" and not paint: paint = m
	if a.m_col == 2 and paint: return paint
	if a.m_col == 1 and paint:   # the same lacquer as the body beside it, in black: another material would mirror another world
		var k: ShaderMaterial = paint.duplicate(); k.set_meta("kind", "kit"); k.set_shader_parameter("paint", Color(0.004, 0.004, 0.0045)); k.set_shader_parameter("art", 0.0); k.set_shader_parameter("matt", 0.0); k.set_shader_parameter("finish", 1); k.set_shader_parameter("top_style", 0); ms.append(k); return k
	var c: ShaderMaterial = paint.duplicate(); c.set_meta("kind", "kit"); ms.append(c)   # forged carbon under the same lacquer
	for q in [["alb", preload("res://assets/cars/kit/forged.png")], ["col", Color(0.55, 0.55, 0.55)], ["paint_on", 0.0], ["art", 0.0], ["matt", 0.0], ["finish", 0], ["top_style", 0], ["nor_on", 0.0], ["rough", 0.28], ["metal", 0.0], ["coat", 1.0], ["orm", null]]: c.set_shader_parameter(q[0], q[1])
	return c
static var ready := {}
static func placed(id: String, q: String) -> ArrayMesh:   # a part in the measures of the car, so the paint of the body knows where on the car it is
	var key := id + q
	if ready.has(key): return ready[key]
	var from: ArrayMesh = load("res://assets/cars/kit/bmw_%s.res" % q); var o := ArrayMesh.new(); var k: float = PLACE[id][0]
	for s in from.get_surface_count():
		var a := from.surface_get_arrays(s); var v: PackedVector3Array = a[0]
		for i in v.size(): v[i] = (v[i] - PLACE[id][1]) * k
		var uv := PackedVector2Array(); uv.resize(v.size())
		for i in v.size(): uv[i] = Vector2(v[i].x + v[i].y * 0.6, v[i].z + v[i].y * 0.8) * 3.2   # for the carbon
		a[0] = v; a[Mesh.ARRAY_TEX_UV] = uv; o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); o.surface_set_name(s, from.surface_get_name(s))
	ready[key] = o; return o
# The M3 came with a carbon panel in the middle of its roof, torn at both ends: a whole roof stands there now (tools/m3_roof.gd). It follows the body, so that one choice covers the whole roof; carbon is a choice of the workshop
static func roof(n: Node3D, ms: Array, a: Dictionary) -> void:
	var body := n.get_node("Body") as MeshInstance3D; var paint: Material
	for m in ms: if m.get_meta("kind", "") == "paint": paint = m; break
	var style: int = a.get("roof", 0)
	for s in body.mesh.get_surface_count():
		if body.mesh.surface_get_name(s) != "carbon": continue
		var to: Material = paint
		if RenderingServer.get_current_rendering_method() == "mobile" and style: to = Build.flat(Color(0.004, 0.004, 0.005) if style == 1 else Color(preload("res://visual/custom.gd").HEX[a.ink]) if a.get("ink", 0) else Color(0.88, 0.88, 0.88), 0.12, 0.0)
		var top := n.get_node_or_null("Roof") as MeshInstance3D
		if not top: top = MeshInstance3D.new(); top.name = "Roof"; top.mesh = load("res://assets/cabin/f80_roof.res"); top.visibility_range_end = body.visibility_range_end; top.layers = body.layers; top.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; n.add_child(top)
		if style == 2 and RenderingServer.get_current_rendering_method() == "mobile": to = Build.flat(Color(0.02, 0.02, 0.022), 0.16, 0.0)
		var none := StandardMaterial3D.new(); none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; none.albedo_color = Color(0, 0, 0, 0); body.set_surface_override_material(s, none); top.material_override = to   # the panel with the ragged ends is not drawn
