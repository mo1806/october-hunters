extends RefCounted
# The lamps of the 340i and the M3 as they are inside: the model has the light guides, they were hidden behind an opaque red plate and all glowed white.
const EYES := [Color(0.88, 0.95, 1.0), Color(1.0, 0.54, 0.01), Color(0.16, 0.45, 1.0), Color(1.0, 0.02, 0.01), Color(0.05, 1.0, 0.20), Color(0.50, 0.08, 1.0)]   # white as it left the factory, the yellow of the CSL, and four more
const RINGS := {"f80": Vector4(0.5695, 0.625, 0.698, 0.640), "f30": Vector4(0.5735, 0.6355, 0.702, 0.6505)}
static func fit(n: Node3D, ms: Array, br: Array) -> void:
	var body := n.get_node("Body") as MeshInstance3D
	for s in body.mesh.get_surface_count():
		var k: String = body.mesh.surface_get_name(s)
		if not k in ["drl", "redlens", "chrome"]: continue
		var old := body.get_surface_override_material(s); var m := Build.shader("res://shaders/bmw_lamp.gdshader" if k != "redlens" else "res://shaders/bmw_lens.gdshader", {}); ms.erase(old); br.erase(old)
		m.set_meta("kind", "eyes" if k != "redlens" else "lens"); m.set_shader_parameter("housing", k == "chrome"); m.set_shader_parameter("rings", RINGS[n.scene_file_path.get_file().get_basename()]); m.set_shader_parameter("half_car", Vector2(n.get_meta("size").x, n.get_meta("size").z) * 0.5); body.set_surface_override_material(s, m); ms.append(m)
		if k != "chrome": br.append(m)
static func tint(ms: Array, eyes: int, pipe := 0) -> void:   # pipe: 0 chrome, 1 black, 2 titanium burnt blue, 3 gold
	for m in ms: if m.get_meta("kind", "") == "eyes": m.set_shader_parameter("front", EYES[eyes]); m.set_shader_parameter("pipe", pipe)
static func of(id: String, kit: Dictionary) -> Color: return EYES[clampi(int(kit.get("m_eyes", 0)), 0, EYES.size() - 1)] if id in ["f30", "f80"] and kit.get("m_eyes", 0) else Color.WHITE
