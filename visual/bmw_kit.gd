extends RefCounted
# The parts that came with the F30 model itself, in its own places on the 340i and the M3. Meshes: assets/cars/kit/bmw_*.res (tools/bmw_kit.gd).
const PLACE := {"f30": [0.81191, Vector3(-0.00062, -0.14200, 0.00039)], "f80": [0.80836, Vector3(-0.00062, -0.14200, 0.02110)]}   # scale and origin the car was built with, from tools/bmw_make.py
const ROWS := [["m_front", "كسّاحة BMW", ["أصلية", "شفرة", "M بيرفورمانس", "CSL"], 0], ["m_rear", "ديفيوزر BMW", ["أصلي", "شفرات", "GTS", "زعانف"], 0], ["m_wing", "جناح BMW", ["من غير", "رفيع", "CSL", "M بيرفورمانس", "GT عالي", "حلبة"], 0], ["m_hood", "الكبوت", ["أصلي", "بفتحة CSL"], 0], ["m_top", "فوق", ["أصلي", "شيش خلفي", "شنطة سقف", "الاتنين"], 0], ["m_eyes", "الكشافات", ["أصلية", "عيون صفرا"], 0], ["m_col", "لون القطع", ["كاربون", "أسود", "لون العربية"], 0]]
static func has(id: String) -> bool: return PLACE.has(id)
static func rows(id: String) -> Array:   # the 340i has the plain bumpers: one lip fits it, none of the diffusers
	if id != "f30": return ROWS
	return [["m_front", "كسّاحة BMW", ["أصلية", "M بيرفورمانس"], 0]] + ROWS.slice(2)
static func list(id: String, a: Dictionary) -> Array:
	var out := []; var plain := id == "f30"
	if a.m_front: out.append("front0" if plain else "front%d" % a.m_front)
	if a.m_rear and not plain: out.append("rear%d" % a.m_rear)
	if a.m_wing: out.append("wing%d" % a.m_wing)
	if a.m_hood: out.append("hood")
	if a.m_top & 1: out.append("louver")
	if a.m_top & 2: out.append("box")
	if a.m_eyes: out.append("eyes0" if plain else "eyes")
	return out
static func fit(n: Node3D, ms: Array, id: String, a: Dictionary) -> Dictionary:   # gives back the choices with our own parts left out where the original ones sit
	var old := n.get_node_or_null("BmwKit")
	if old: old.free()
	if not has(id): return a
	var l := list(id, a); var body: MeshInstance3D = n.get_node("Body")
	for s in body.mesh.get_surface_count():
		if body.mesh.surface_get_name(s) != "paint_hood": continue
		if a.m_hood:
			if not body.has_meta("hood"): body.set_meta("hood", body.get_surface_override_material(s))
			var none := StandardMaterial3D.new(); none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; none.albedo_color = Color(0, 0, 0, 0); body.set_surface_override_material(s, none)
		elif body.has_meta("hood"): body.set_surface_override_material(s, body.get_meta("hood")); body.remove_meta("hood")
	if l.is_empty(): return a
	var root := Node3D.new(); root.name = "BmwKit"; var k: float = PLACE[id][0]; root.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), -PLACE[id][1] * k); n.add_child(root)
	var paint := Color(0.5, 0.5, 0.5)
	for m in ms:
		if m.get_meta("kind", "") == "paint" and m.get_shader_parameter("paint") != null: paint = m.get_shader_parameter("paint")
	var main := Build.flat(Color(0.012, 0.012, 0.014), 0.16, 0.1); main.clearcoat_enabled = true; main.clearcoat_roughness = 0.05
	if a.m_col == 0: main.albedo_color = Color.WHITE; main.albedo_texture = preload("res://assets/cars/kit/forged.png"); main.uv1_triplanar = true; main.uv1_scale = Vector3.ONE * 2.6; main.roughness = 0.3
	var coat := main
	if a.m_col == 2: coat = Build.flat(paint, 0.3, 0.25); coat.clearcoat_enabled = true; coat.clearcoat_roughness = 0.05
	var dark := Build.flat(Color(0.02, 0.02, 0.022), 0.6); var amber := Build.flat(Color(1.0, 0.62, 0.05, 0.42), 0.06); amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for q in l:
		var mesh: ArrayMesh = load("res://assets/cars/kit/bmw_%s.res" % q); var mi := MeshInstance3D.new(); mi.name = q; mi.mesh = mesh; mi.visibility_range_end = Car.NEAR; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; root.add_child(mi)
		for s in mesh.get_surface_count():
			var w: String = mesh.surface_get_name(s); var m := dark if w == "dark" else amber if w == "amber" else dark if q == "louver" and a.m_col != 2 else coat
			if m != amber: m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(s, m)
	var b := a.duplicate()
	for q in [["m_wing", "wing"], ["m_front", "lip"], ["m_rear", "diff"]]:
		if a[q[0]] and not (q[0] == "m_rear" and id == "f30"): b[q[1]] = 0
	return b
