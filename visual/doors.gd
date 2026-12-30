extends "res://visual/service.gd"
# Doors, bonnet and boot of the cars whose model is one piece. The card cuts: the same body is drawn once more for every open part, and each
# drawing leaves out what is not its own (lines in data/doors.json, made by dev/door_cut.py). While all is shut nothing here is drawn.
const PARTS := ["bonnet", "front", "rear", "boot"]
const OF := [-1, 0, 3, 1, 1, 2, 2]      # hinge -> its lines
const SIDE := [0, 0, 0, -1, 1, -1, 1]
const TEST := """
varying vec3 seam_p;
uniform vec2 seam_at[64]; uniform int seam_n[4]; uniform vec2 seam_w[16]; uniform int seam_only = 0; uniform int seam_open = 0; uniform float seam_in = 0.5;
bool seam_has(int h, vec3 p) {
	int k = h == 1 ? 0 : h == 2 ? 3 : h < 5 ? 1 : 2; int n = seam_n[k]; if (n == 0) return false;
	if (k == 1 || k == 2) { if (abs(p.x) < seam_in || (p.x < 0.0) != ((h & 1) == 1)) return false; }
	else { int b = k * 4; float w = seam_w[b].y; for (int i = 0; i < 3; i++) if (p.z > seam_w[b + i].x) w = mix(seam_w[b + i].y, seam_w[b + i + 1].y, clamp((p.z - seam_w[b + i].x) / max(seam_w[b + i + 1].x - seam_w[b + i].x, 0.001), 0.0, 1.0)); if (abs(p.x) > w) return false; }
	bool r = false; int o = k * 16; vec2 a = seam_at[o + n - 1];
	for (int i = 0; i < n; i++) { vec2 b = seam_at[o + i]; if ((a.y > p.y) != (b.y > p.y) && p.z < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) r = !r; a = b; }
	return r;
}
bool seam_out(vec3 p) {
	if (seam_only > 0) return !seam_has(seam_only, p);
	for (int h = 1; h < 7; h++) if ((seam_open >> h & 1) == 1 && seam_has(h, p)) return true;
	return false;
}
"""
static var table := {}
static var made := {}        # shader -> the same with the cut
var q: Dictionary
var id := ""                 # set these two before build()
var coat := Color(0.3, 0.3, 0.3)
var mats: Array = []         # of the car itself
var shut := {}               # hinge -> when it closes
static func of(id: String) -> Dictionary:
	if table.is_empty(): table = JSON.parse_string(FileAccess.get_file_as_string("res://data/doors.json"))
	return table.get(id, {})
static func whole(code: String) -> String:   # the text with its includes in place
	var out := PackedStringArray()
	for l in code.split("\n"):
		var t := l.strip_edges()
		if t.begins_with("#include"):
			var f := t.get_slice("\"", 1); out.append(whole((load(f if f.begins_with("res://") else "res://shaders/" + f) as ShaderInclude).code))
		else: out.append(l)
	return "\n".join(out)
static func cut(s: Shader) -> Shader:
	if made.has(s): return made[s]
	var c := whole(s.code); var at := c.find("void vertex()"); var n := Shader.new()
	if at < 0: at = c.find("void fragment()"); c = c.insert(at, "void vertex() { }\n")
	c = c.insert(at, TEST)
	for z in [["void vertex()", " seam_p = VERTEX;"], ["void fragment()", " if (seam_out(seam_p)) discard;"]]: c = c.insert(c.find("{", c.find(z[0])) + 1, z[1])
	n.code = c; made[s] = n; return n
func tell(m: ShaderMaterial) -> void:
	var at := PackedVector2Array(); at.resize(64); var n := PackedInt32Array([0, 0, 0, 0]); var w := PackedVector2Array(); w.resize(16)
	for k in 4:
		if not q.has(PARTS[k]): continue
		var o: Array = q[PARTS[k]].side; n[k] = o.size()
		for i in o.size(): at[k * 16 + i] = Vector2(o[i][0], o[i][1])
		var g: Array = q[PARTS[k]].get("wide", [])
		for i in g.size(): w[k * 4 + i] = Vector2(g[i][0], g[i][1])
	m.set_shader_parameter("seam_at", at); m.set_shader_parameter("seam_n", n); m.set_shader_parameter("seam_w", w)
func build(c, cam):
	car = c; camera = cam; q = of(id)
	for n in c.get_children():
		if n is Person: n.hide()
	hinges.append(self)
	for h in range(1, 7):
		var n := Node3D.new(); hinges.append(n); add_child(n); n.hide(); n.position = pivot(h)
	var body: MeshInstance3D = c.get_node("Body"); var from: Array = [body]
	for n in c.get_children():
		if n is Cabin: for m in n.get_children(): if m is MeshInstance3D and m.mesh is ArrayMesh: from.append(m)
	if c.has_node("Roof"): from.append(c.get_node("Roof"))
	for m: MeshInstance3D in from:
		for h in range(1, 7):
			if not q.has(PARTS[OF[h]]) or (m != body and h < 3): continue
			var t := MeshInstance3D.new(); t.mesh = m.mesh; t.position = -hinges[h].position; hinges[h].add_child(t)
			for i in m.mesh.get_surface_count():
				var a = m.get_active_material(i)
				if a is ShaderMaterial: a = a.duplicate(); a.shader = cut(a.shader); tell(a); a.set_shader_parameter("seam_only", h); a.set_shader_parameter("seam_in", 0.5 if m == body else 0.645); t.set_surface_override_material(i, a)
		for i in m.mesh.get_surface_count():
			var a = m.get_active_material(i)
			if a is ShaderMaterial: a = a.duplicate(); a.shader = cut(a.shader); tell(a); a.set_shader_parameter("seam_in", 0.5 if m == body else 0.645); m.material_override = null; m.set_surface_override_material(i, a); mats.append(a)
	for n in ["Shade", "Far"]: if c.has_node(n): c.get_node(n).hide()
	for h in range(3, 7): if q.has(PARTS[OF[h]]): rims(h)
	var p := c.get_node_or_null("Plate1") as Node3D
	if p and q.has("boot") and p.position.y > q.boot.side.map(func(e): return e[1]).min(): plate = p
	var s := c.get_node_or_null("Logo") as MeshInstance3D
	if s and q.has("boot") and Geometry2D.is_point_in_polygon(Vector2(s.get_aabb().get_center().z, s.get_aabb().get_center().y), PackedVector2Array(q.boot.side.map(func(e): return Vector2(e[0], e[1])))): sticker = s
	bay()
	if q.has("boot"): luggage()
	reset()
func pivot(h: int) -> Vector3:
	if not q.has(PARTS[OF[h]]): return Vector3.ZERO
	var o: Array = q[PARTS[OF[h]]].side; var zs := o.map(func(p): return p[0]); var ys := o.map(func(p): return p[1]); var b: AABB = car.get_node("Body").mesh.get_aabb()
	if h == 1: return Vector3(0, top(zs.max() - 0.05), zs.max())
	if h == 2: return Vector3(0, top(zs.min() + 0.03), zs.min())
	var x := 0.0
	for r in q[PARTS[OF[h]]].rim: if absf(r[0] - zs.min()) < 0.08: x = maxf(x, r[2])
	return Vector3((x - 0.02) * SIDE[h], ys.min() + 0.3, zs.min() + 0.01)
func top(z: float) -> float: return q.tops[clampi(roundi((z + 2.7) / 0.05), 0, 109)]   # how high the car stands there, on its middle line
func rims(h: int) -> void:   # the thickness of the door, and the frame it shuts into
	var r: Array = q[PARTS[OF[h]]].rim; var s: float = SIDE[h]
	var skin := Build.flat(coat * 0.55, 0.42); skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	for of_door in [true, false]:
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var deep := 0.085 if of_door else 0.13
		for i in r.size():
			var a: Array = r[i]; var b: Array = r[(i + 1) % r.size()]; var o := []
			for p in [a, b]: for x in [p[2] - 0.006, p[2] - deep]: o.append(Vector3(x * s, p[1], p[0]) - (hinges[h].position if of_door else Vector3.ZERO))
			for k in [0, 1, 2, 2, 1, 3]: t.add_vertex(o[k])
		t.generate_normals(); var m := MeshInstance3D.new(); m.mesh = t.commit(); m.material_override = skin; (hinges[h] if of_door else frame_of(h)).add_child(m)
var frames := {}
func frame_of(h: int) -> Node3D:
	if not frames.has(h): var n := Node3D.new(); n.hide(); add_child(n); frames[h] = n
	return frames[h]
func bay() -> void:   # the engine, as wide and as long as this car's bonnet
	add_child(motor); motor.hide(); red = Build.flat(Color(0.035, 0.036, 0.040), 0.38, 0.1); engine(); var room := Node3D.new(); motor.add_child(room)
	var o: Array = q.bonnet.side; var g: Array = q.bonnet.wide; var zs := o.map(func(p): return p[0]); var z0: float = zs.min() + 0.10; var z1: float = zs.max(); var mid := (z0 + z1) * 0.5; var y := minf(top(mid), top(z0 + 0.12) + 0.14)
	motor.scale = Vector3(g[1][1] / 0.74, 1, (z1 - z0) / 1.10); motor.position = Vector3(0, y - 0.975, mid + 1.50 * motor.scale.z); room.transform = motor.transform.affine_inverse()   # what follows stands in the car itself
	var w: float = g[2][1] - 0.05; var high := top(z1 - 0.02) - 0.035; var lo := y - 0.50
	Build.box(room, Vector3(w * 2, high - lo, 0.03), Vector3(0, (high + lo) * 0.5, z1 - 0.10), rubber); Build.box(room, Vector3(w * 2, 0.02, 0.50), Vector3(0, high - 0.01, z1 + 0.13), rubber)
	Build.box(room, Vector3(w * 1.7, 0.04, z1 - z0), Vector3(0, lo, mid), rubber)
	for s in [-1, 1]:
		var a := Vector3(s * w, 0, z1 - 0.10); var b := Vector3(s * (g[1][1] - 0.10), 0, z0 + 0.20); var m := Build.box(room, Vector3(0.03, 0.30, a.distance_to(b)), (a + b) * 0.5 + Vector3.UP * (lo + 0.17), rubber); m.rotation.y = atan2(a.x - b.x, a.z - b.z)
func luggage() -> void:
	add_child(boot); boot.hide(); var b: Array = q.boot.side; var ys := b.map(func(p): return p[1]); var back: float = car.get_meta("size").z * 0.5 - 0.24; var fl: float = ys.min() - 0.05; var w: float = minf(q.boot.wide[2][1], 0.62) * 2.0 - 0.14; var high: float = 0.30
	var z0: float = car.get_meta("wheels")[2][0].z - 0.05; var felt := Build.flat(Color(0.030, 0.031, 0.034), 0.98)
	Build.box(boot, Vector3(w, 0.03, back - z0), Vector3(0, fl, (back + z0) * 0.5), felt)
	for s in [-1, 1]: Build.box(boot, Vector3(0.03, high, back - z0 - 0.12), Vector3(s * w * 0.5, fl + high * 0.5, (back + z0) * 0.5 - 0.06), felt)
	Build.box(boot, Vector3(w, high + 0.1, 0.03), Vector3(0, fl + high * 0.5, z0), felt)
	var bag := Build.flat(Color(0.045, 0.060, 0.095), 0.62); Build.add(boot, Cabin.soft(Vector3(0.25, 0.10, 0.17), 0.05), bag, Vector3(-w * 0.17, fl + 0.12, back - 0.36)); Build.add(boot, Cabin.soft(Vector3(0.06, 0.012, 0.012), 0.01), steel, Vector3(-w * 0.17, fl + 0.13, back - 0.185))
	Build.add(boot, Cabin.soft(Vector3(0.09, 0.065, 0.13), 0.02), Build.flat(Color(0.42, 0.035, 0.030), 0.5), Vector3(w * 0.27, fl + 0.085, back - 0.32))
func paint_open() -> void:
	var b := 0
	for h in range(1, 7): if hinges[h].visible: b |= 1 << h
	for m in mats: m.set_shader_parameter("seam_open", b)
	motor.visible = hinges[1].visible; boot.visible = hinges[2].visible
	for h in frames: frames[h].visible = hinges[h].visible
	for p in [plate, sticker]: if p: p.reparent(hinges[2] if hinges[2].visible else car, true)
var plate: Node3D = null     # the number on the boot goes up with it, and so does the logo on a window that is part of it
var sticker: Node3D = null
func move(i, on):
	opened[i] = on
	for h: int in SETS[i]:
		if not q.has(PARTS[OF[h]]): continue
		if movements.has(h): movements[h].kill()
		if on: hinges[h].show(); paint_open()
		var a := Vector3(1.0, 0, 0) if h == 1 else Vector3(-1.25, 0, 0) if h == 2 else Vector3(0, SIDE[h] * 1.0, 0)
		var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT); movements[h] = t; t.tween_property(hinges[h], "rotation", a if on else Vector3.ZERO, 0.56)
		if not on: t.tween_callback(func(): hinges[h].hide(); paint_open())
