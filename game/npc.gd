class_name Npc extends RigidBody3D
# One ordinary car in the traffic. "On rails" it follows its lane; a real blow knocks it loose and physics takes over.
static var looks := {}          # shared coloured materials: kind + paint -> {surface material: coloured copy}
static var glow_mat: StandardMaterial3D
var kind := ""
var info: Dictionary
var size := Vector3(1.8, 1.4, 4.4)
var path: Lane
var stream := 0
var s := 0.0
var off := 0.0
var lane := 0
var from_off := 0.0
const MOVE := 3.4                # seconds to cross into the next lane
static var tough := false       # race rule: nothing gets dented
var blink := 0                  # -1 right, 1 left: the way it is about to go
var blink_t := 0.0              # until it starts to move over
var amber: Array[MeshInstance3D] = []
static var amber_mat: StandardMaterial3D
static var amber_mesh := {}
static func side_lamps(z: Vector3) -> Array[MeshInstance3D]:   # [right, left], front and back corner
	if not amber_mat: amber_mat = glow_mat.duplicate(); var g: GradientTexture2D = glow_mat.albedo_texture.duplicate(true); g.gradient = Gradient.new(); g.gradient.set_color(0, Color(1, 0.62, 0.12)); g.gradient.set_color(1, Color(0, 0, 0)); g.gradient.add_point(0.3, Color(0.8, 0.28, 0.01)); amber_mat.albedo_texture = g; amber_mat.albedo_color = Color(2.6, 2.6, 2.6); amber_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var out: Array[MeshInstance3D] = []
	for x in [1.0, -1.0]:
		var k := [z, x]
		if not amber_mesh.has(k):
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for f in [1.0, -1.0]:
				var c := Vector3(x * z.x * 0.44, minf(z.y * 0.50, 0.95), f * (z.z * 0.5 + 0.04))
				for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]: st.set_uv(q * 0.5 + Vector2(0.5, 0.5)); st.set_normal(Vector3.BACK * f); st.add_vertex(c + Vector3(q.x * 0.24, q.y * 0.17, 0))
			amber_mesh[k] = st.commit()
		var m := MeshInstance3D.new(); m.mesh = amber_mesh[k]; m.material_override = amber_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.visibility_range_end = 260.0; m.visible = false; out.append(m)
	return out
func signal_to(way: int, wait := 2.0) -> void: blink = way; blink_t = wait
var move_t := 1.0               # 0..1 progress of a lane change
var v := 0.0
var want := 20.0
var acc := 0.0
var loose := false
var loose_t := 0.0
var stop_in := 1e9              # microbus: seconds until it pulls up
var unloading := false
var stop_for := 0.0
var live := false
var index := 0
var wheels: Array[Node3D] = []
var turn := 0.0
var radius := 0.31
var red: MeshInstance3D
var body: Node3D
var mats: Array[ShaderMaterial] = []
var dents: Array = []
var was := {}                   # racer -> last distance ahead, to notice being overtaken
var horn_wait := 0.0
var net := []                   # last state from the host
var net_hold := 0.0
var smoke: GPUParticles3D

var kia_shell: MeshInstance3D
func _stop_lights(on: bool) -> void:
	if red.visible == on: return
	red.visible = on
	if kia_shell: kia_shell.set_instance_shader_parameter("traffic_brake", 2.8 if on else 0.0)
func setup(kind_: String, paint: Color, i: int) -> void:
	kind = kind_; info = Garage.TRAFFIC[kind]; index = i; name = "npc%d" % i
	body = (load("res://assets/cars/%s.scn" % kind) as PackedScene).instantiate(); add_child(body); size = body.get_meta("size"); var W: Array = body.get_meta("wheels")
	var key := kind + str(paint)
	if not looks.has(key): looks[key] = {}
	var kia := kind in ["cerato", "carens"]
	if kia: preload("res://visual/kia.gd").body(body, kind); kia_shell = body.get_node("Body")
	var lvl: int = Prefs.d.quality; Car.lighten(body, [26.0, 34.0, 46.0][lvl] if info.has("driver") else [22.0, 26.0, 32.0][lvl])
	if body.has_node("Far"): body.get_node("Far").visibility_range_end = [260.0, 380.0, 640.0][lvl] * (1.0 if body.get_meta("size").y < 2.3 else 1.5)   # smaller than a few pixels
	for m: MeshInstance3D in body.get_children():
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if not m.name in [&"Body", &"Far", &"Shade"]: wheels.append(m)
		for k in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_material(k) as ShaderMaterial
			if not a: continue
			if not looks[key].has(a):
				var c: ShaderMaterial = a.duplicate(); c.set_shader_parameter("dirt", 0.35)
				if a.get_meta("kind", "") in ["paint", "far"]: c.set_shader_parameter("paint", paint)
				if kia: preload("res://visual/kia.gd").finish(kind, m.name, k, c)
				looks[key][a] = c
			m.set_surface_override_material(k, looks[key][a])
	Car._plates(body, kind)
	if info.has("driver"):   # somebody at the wheel, only drawn when close
		var h := MeshInstance3D.new(); h.mesh = Person.still(Person.LOOKS[i % 5]); h.position = Car.seat_of(body, kind) * Vector3(-1, 1, 1); h.rotation.y = PI; h.visibility_range_end = 38.0; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(h)
	radius = W[0][1]; mass = info.mass; collision_layer = 4; collision_mask = 1 | 2 | 4; can_sleep = false; max_contacts_reported = 4
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, size.y * 0.27, 0)
	linear_damp_mode = DAMP_MODE_REPLACE; angular_damp_mode = DAMP_MODE_REPLACE; linear_damp = 0.0; angular_damp = 0.0
	var pm := PhysicsMaterial.new(); pm.friction = 0.42; pm.bounce = 0.05; physics_material_override = pm
	var hull: PackedVector3Array = body.get_meta("hull"); var belt := size.y * 0.66; var low := PackedVector3Array(); var top := PackedVector3Array()
	for q in hull:
		if q.y <= belt or size.y > 2.0: low.append(Vector3(q.x, maxf(q.y, 0.05) if q.y > 0.35 else 0.06, q.z))
		if q.y >= belt - 0.3 and size.y <= 2.0: top.append(q)
	for a: PackedVector3Array in [low, top]:
		if a.size() < 8: continue
		var sh := ConvexPolygonShape3D.new(); sh.points = a; sh.margin = 0.02; var cs := CollisionShape3D.new(); cs.shape = sh; add_child(cs)
	for m in body.get_children():
		if m is MeshInstance3D and m.name == "Body":
			for k in m.mesh.get_surface_count():
				if m.get_surface_override_material(k) is ShaderMaterial: know(m.get_surface_override_material(k))
	red = tail_lamps(size); add_child(red); red.visible = false; amber = side_lamps(size)
	for m in amber: add_child(m)
	body_entered.connect(func(o):
		if loose and o is Npc and not o.loose and linear_velocity.length() > 3.0: o.knock(linear_velocity.normalized() * minf(6.0, linear_velocity.distance_to(o.linear_velocity) * 0.5) * minf(1.5, mass / o.mass), (global_position + o.global_position) * 0.5))
	if Weather.night > 0: glow = Weather.beam(size); add_child(glow)
	rest()

var glow: MeshInstance3D
static var lamp_mesh := {}
static func tail_lamps(z: Vector3) -> MeshInstance3D:
	if not glow_mat:
		glow_mat = StandardMaterial3D.new(); glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); g.gradient = Gradient.new(); g.gradient.set_color(0, Color(1, 0.22, 0.12)); g.gradient.set_color(1, Color(0, 0, 0)); g.gradient.add_point(0.25, Color(0.7, 0.03, 0.015)); glow_mat.albedo_texture = g; glow_mat.albedo_color = Color(2, 2, 2)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in ([] if lamp_mesh.has(z) else [-1.0, 1.0]):
		var c := Vector3(x * z.x * 0.30, minf(z.y * 0.52, 1.0), z.z * 0.5 + 0.03); var h := 0.15
		for q: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]: st.set_uv(q * 0.5 + Vector2(0.5, 0.5)); st.set_normal(Vector3.BACK); st.add_vertex(c + Vector3(q.x * h * 1.3, q.y * h, 0))
	if not lamp_mesh.has(z): lamp_mesh[z] = st.commit()
	var m := MeshInstance3D.new(); m.mesh = lamp_mesh[z]; m.material_override = glow_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.visibility_range_end = 350.0; return m

func rest() -> void:   # waiting to be used again
	live = false; loose = false; visible = false; freeze = true; process_mode = PROCESS_MODE_DISABLED; position = Vector3(0, -40 - index * 4, 0)
func enter(p: Lane, st: int, l: int, s_: float) -> void:
	path = p; stream = st; lane = l; s = s_; off = p.lane_off(l); from_off = off; move_t = 1.0; blink = 0; blink_t = 0.0; live = true; visible = true; freeze = false; process_mode = PROCESS_MODE_INHERIT; was.clear(); loose = false; loose_t = 0.0; stop_for = 0.0; unloading=false; horn_wait = 0.0
	want = info.v * randf_range(0.82, 1.22) * (1.0 + 0.06 * l); v = want; stop_in = randf_range(8.0, 40.0) if info.get("stops", false) and l == 0 else 1e9
	if dents.size(): dents.clear(); _send()
	if smoke: smoke.emitting = false
	_rail(true); global_transform = p.frame(s, off); linear_velocity = -global_basis.z * v; angular_velocity = Vector3.ZERO; reset_physics_interpolation()
var hilly := false
func _hill(on: bool) -> void:   # on a slope it may rise and tip
	hilly = on; axis_lock_linear_y = not on; axis_lock_angular_x = not on; axis_lock_angular_z = not on
func _rail(on: bool) -> void:   # on rails it needs no ground
	hilly = false; gravity_scale = 0.0 if on else 1.0; axis_lock_linear_y = on; axis_lock_angular_x = on; axis_lock_angular_z = on; contact_monitor = not on; continuous_cd = not on; angular_damp = 0.0 if on else 0.6; collision_mask = 2 if on else 7

func drive(d: float) -> void:   # called by Traffic about 30 times a second
	v = maxf(0.0, v + acc * d); s += v * d; _stop_lights(acc < -1.2 or stop_for > 0.0)
	if move_t >= 0.8 and move_t < 1.0: blink = 0
	if move_t < 1.0: move_t = minf(1.0, move_t + d / MOVE); off = lerpf(from_off, path.lane_off(lane), smoothstep(0, 1, move_t))
	var t := path.frame(s + v * d, off); var side := (path.lane_off(lane) - from_off) / MOVE * 6.0 * move_t * (1.0 - move_t) if move_t < 1.0 else 0.0
	_chase(t.rotated_local(Vector3.UP, clampf(side / maxf(v, 6.0), -0.2, 0.2)), d)
func _chase(t: Transform3D, d: float) -> void:
	var high := t.origin.y > path.y + 0.004 or global_position.y > path.y + 0.004
	if high != hilly: _hill(high)
	linear_velocity = (t.origin - global_position) / d
	if high:
		var e := (t.basis * global_basis.orthonormalized().inverse()).get_rotation_quaternion()
		if e.w < 0.0: e = -e
		angular_velocity = Vector3(e.x, e.y, e.z) * 2.0 / d * 0.6; return
	angular_velocity = Vector3(0, wrapf(t.basis.get_euler().y - global_rotation.y, -PI, PI) / d * 0.6, 0)
static var eyes := PackedVector3Array()   # where the players' cameras are
var away := false               # far from every racer: thinks half as often
var whole := true               # false: too far for wheels and cabin, only the light piece is left
func _process(d: float) -> void:
	var near := 1e12
	for e in eyes: near = minf(near, e.distance_squared_to(global_position))
	if eyes.is_empty(): near = 0.0
	if whole != (near < (2700.0 if whole else 2400.0)) and body.has_node("Far"):
		whole = not whole
		for m in body.get_children():
			if m.name != &"Far": m.visible = whole
		for h in get_children():
			if h is MeshInstance3D and h != red and h != glow and not amber.has(h): h.visible = whole
	var lit := blink != 0 and not loose and fmod(Time.get_ticks_msec() / 1000.0 + index * 0.13, 0.72) < 0.40
	if amber[0].visible != (lit and blink < 0): amber[0].visible = lit and blink < 0
	if amber[1].visible != (lit and blink > 0): amber[1].visible = lit and blink > 0
	if loose: return
	turn = fmod(turn - v / radius * d, TAU)
	if near < 2500.0:
		for w in wheels: w.rotation.x = turn
func knock(dv: Vector3, at: Vector3) -> void:   # dv = change of this car's speed, m/s
	if not live: return
	if not loose:
		loose = true; loose_t = 0.0; _rail(false); linear_velocity = -global_basis.z * v
	loose_t = 0.0; linear_velocity += dv + Vector3.UP * minf(0.6, dv.length() * 0.05); var arm := at - global_position; arm.y = clampf(arm.y, -0.1, 0.35); var twist := global_basis.inverse() * arm.cross(dv); angular_velocity += global_basis * Vector3(clampf(twist.x * 0.05, -0.5, 0.5), clampf(twist.y * 0.42, -4.5, 4.5), clampf(twist.z * 0.10, -1.2, 1.2))   # mostly spins, rolls only when hit hard from the side
	angular_velocity = angular_velocity.limit_length(5.5); _stop_lights((global_basis.inverse() * dv).z > -2.0); dent(at, dv)
	if dv.length() > 5.5 and not smoke and size.y < 3.5 and not tough: smoke = Fx.steam(get_parent().get_parent(), self, Vector3(0, 0.95, -size.z * 0.33))
	if smoke and dv.length() > 5.5: smoke.emitting = true
static var knobs := {}            # shader -> its parameter names
static func know(m: ShaderMaterial) -> void:   # asking for the names waits for the drawing thread (10 to 20 ms), so it is done before the race
	if m.shader and not knobs.has(m.shader): knobs[m.shader] = m.shader.get_shader_uniform_list().map(func(q): return q.name)
static func twin(a: ShaderMaterial) -> ShaderMaterial:   # duplicate() asks every time
	know(a); var m := ShaderMaterial.new(); m.shader = a.shader; m.render_priority = a.render_priority; m.next_pass = a.next_pass
	for k in knobs[a.shader]:
		var v: Variant = a.get_shader_parameter(k)
		if v != null: m.set_shader_parameter(k, v)
	for k in a.get_meta_list(): m.set_meta(k, a.get_meta(k))
	return m
func dent(at: Vector3, dv: Vector3) -> void:
	if tough: return
	if mats.is_empty():   # from now on it needs materials of its own
		var mine := {}
		for m: MeshInstance3D in body.get_children():
			if m.name != "Body": continue
			for k in m.mesh.get_surface_count():
				var a := m.get_surface_override_material(k) as ShaderMaterial
				if not a: continue
				if not mine.has(a): mine[a] = twin(a); mats.append(mine[a])
				m.set_surface_override_material(k, mine[a])
	var n := dv.length(); var into := global_basis.inverse() * dv; dents.append([Car.skin(to_local(at), into, size), clampf(0.4 + n * 0.07, 0.4, 1.3), global_basis.inverse() * dv.normalized() * clampf(n * 0.045, 0.03, 0.50), clampf(n * 0.12, 0.1, 1.0)])
	if dents.size() > 10: dents.pop_front()
	_send()
func _send() -> void:
	var a := PackedVector4Array(); var b := PackedVector4Array(); a.resize(10); b.resize(10)
	for i in dents.size():
		var q: Array = dents[i]; a[i] = Vector4(q[0].x, q[0].y, q[0].z, q[1]); b[i] = Vector4(q[2].x, q[2].y, q[2].z, q[3])
	for m in mats: m.set_shader_parameter("dent_at", a); m.set_shader_parameter("dent_by", b)
func ahead() -> Vector3: return -global_basis.z
