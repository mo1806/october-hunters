class_name Npc extends RigidBody3D
# One ordinary car in the traffic. "On rails" it follows its lane; a real blow knocks it loose and physics takes over.
static var looks := {}          # shared coloured materials: kind (+ paint for tinted surfaces) -> {surface material: coloured copy}
const LAMPS := preload("res://visual/lamps.gd")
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
static var mild := 0            # race rule, what a blow does to it: 0 knocks it loose, 1 only slows it for a while, 2 nothing at all
const SLOW := 5.0               # seconds a blow slows it for, when mild is 1
var slow_t := 0.0
func pace() -> float: return want * 0.4 if slow_t > 0.0 else want
var blink := 0                  # -1 right, 1 left: the way it is about to go
var blink_t := 0.0              # until it starts to move over
var amber: Array[MeshInstance3D] = []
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
static var hulls := {} # shared read-only shapes within one traffic batch, keyed by scene
static var opened := {}          # file -> its scene, while the crowd is being made: otherwise each car reads it from the disk again
static func _open(f: String) -> PackedScene:
	if not opened.has(f): opened[f] = load(f)
	return opened[f]
func _stop_lights(on: bool) -> void:
	if red.visible == on: return
	red.visible = on
	if kia_shell: kia_shell.set_instance_shader_parameter("traffic_brake", 2.8 if on else 0.0)
func setup(kind_: String, paint: Color, i: int) -> void:
	kind = kind_; info = Garage.TRAFFIC[kind]; index = i; name = "npc%d" % i
	var lite: String = ["", "_mid", "-"][Prefs.d.quality]; var file := "res://assets/light/%s%s.scn" % [kind, lite]; var small := ResourceLoader.exists(file)   # tools/light_cars.gd
	if not small: file = "res://assets/cars/%s.scn" % kind
	body = _open(file).instantiate(); body.scene_file_path = "res://assets/cars/%s.scn" % kind; add_child(body); size = body.get_meta("size"); var W: Array = body.get_meta("wheels")
	var key := kind + str(paint)
	if not looks.has(key): looks[key] = {}
	if not looks.has(kind): looks[kind] = {}
	var kia := kind in ["cerato", "carens"]
	if kia and not small: preload("res://visual/kia.gd").body(body, kind)
	if kia: kia_shell = body.get_node("Body")
	var lvl: int = Prefs.d.quality; close = ([26.0, 34.0, 46.0][lvl] if info.has("driver") else [22.0, 26.0, 32.0][lvl]) * Prefs.reach(); Car.lighten(body, close, small and lite == "")
	if body.has_node("Far"): body.get_node("Far").visibility_range_end = [400.0, 520.0, 760.0][lvl] * (1.0 if body.get_meta("size").y < 2.3 else 1.5)   # smaller than a few pixels
	for m: MeshInstance3D in body.get_children():
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if not m.name in [&"Body", &"Far", &"Shade"]: wheels.append(m)
		for k in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_material(k) as ShaderMaterial
			if not a: continue
			var tinted: bool = a.get_meta("kind", "") in ["paint", "far"]
			var cache: Dictionary = looks[key if tinted else kind]
			if not cache.has(a):
				var c: ShaderMaterial = a.duplicate(); c.set_shader_parameter("dirt", 0.35)
				if tinted: c.set_shader_parameter("paint", paint)
				if kia: preload("res://visual/kia.gd").finish(kind, m.name, k, c)
				cache[a] = c
			m.set_surface_override_material(k, cache[a])
	Car._plates(body, kind)
	if info.has("driver"):   # somebody at the wheel, only drawn when close
		var h := MeshInstance3D.new(); h.mesh = Person.still(Person.LOOKS[i % 5]); h.position = Car.seat_of(body, kind) * Vector3(-1, 1, 1); h.rotation.y = PI; h.visibility_range_end = 38.0; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(h)
	has_far = body.has_node("Far")
	radius = W[0][1]; weigh();   # never leaves its lane: nobody can push it
	collision_layer = 4; collision_mask = 1 | 2 | 4; can_sleep = false; max_contacts_reported = 4
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, size.y * 0.27, 0)
	linear_damp_mode = DAMP_MODE_REPLACE; angular_damp_mode = DAMP_MODE_REPLACE; linear_damp = 0.0; angular_damp = 0.0
	var pm := PhysicsMaterial.new(); pm.friction = 0.42; pm.bounce = 0.05; physics_material_override = pm
	if not hulls.has(file):
		hulls[file] = []
		var hull: PackedVector3Array = body.get_meta("hull"); var belt := size.y * 0.66; var low := PackedVector3Array(); var top := PackedVector3Array()
		for q in hull:
			if q.y <= belt or size.y > 2.0: low.append(Vector3(q.x, maxf(q.y, 0.05) if q.y > 0.35 else 0.06, q.z))
			if q.y >= belt - 0.3 and size.y <= 2.0: top.append(q)
		for a: PackedVector3Array in [low, top]:
			if a.size() < 8: continue
			var sh := ConvexPolygonShape3D.new(); sh.points = a; sh.margin = 0.02; hulls[file].append(sh)
	for shape in hulls[file]:
		var cs := CollisionShape3D.new()
		cs.shape = shape
		add_child(cs)
	for m in body.get_children():
		if m is MeshInstance3D and m.name == "Body":
			for k in m.mesh.get_surface_count():
				if m.get_surface_override_material(k) is ShaderMaterial: know(m.get_surface_override_material(k))
	red = LAMPS.brake(kind, size); add_child(red); red.visible = false; amber = LAMPS.sides(kind, size)
	for m in amber: add_child(m)
	body_entered.connect(func(o):
		if loose and o is Npc and not o.loose and linear_velocity.length() > 3.0: o.knock(linear_velocity.normalized() * minf(6.0, linear_velocity.distance_to(o.linear_velocity) * 0.5) * minf(1.5, mass / o.mass), (global_position + o.global_position) * 0.5))
	if Weather.night > 0: glow = LAMPS.beam(kind, size); add_child(glow)
	rest()

var glow: MeshInstance3D

func weigh() -> void: mass = info.mass * (40.0 if mild else 1.0)
func shine() -> void:   # the weather has been changed to night, or back to day
	if Weather.night > 0 and not glow: glow = LAMPS.beam(kind, size); add_child(glow)
	if glow: glow.visible = Weather.night > 0
# Outside the interaction area, follow the same lane targets without a dynamic body.
var lane_only := false
var lane_start: Transform3D
var lane_target: Transform3D
var lane_step := 0
const LANE_TICKS := 4  # Traffic drives an away car every fourth physics step.

func set_lane_only(on: bool) -> void:
	if lane_only == on: return
	lane_only = on
	set_physics_process(on)
	if on:
		freeze = true
		collision_layer = 0
		collision_mask = 0
		# A moving frozen body would still update the static collision tree every tick.
		PhysicsServer3D.body_set_space(get_rid(), RID())
		lane_start = global_transform
		lane_target = lane_start
		lane_step = 0
	else:
		PhysicsServer3D.body_set_space(get_rid(), get_world_3d().space)
		collision_layer = 4
		_rail(true)
		freeze = false
		linear_velocity = -global_basis.z * v
		angular_velocity = Vector3.ZERO

func _physics_process(_delta: float) -> void:
	if not lane_only or lane_step >= LANE_TICKS: return
	lane_step += 1
	global_transform = lane_start.interpolate_with(lane_target, float(lane_step) / LANE_TICKS)

func rest() -> void:   # waiting to be used again
	set_physics_process(false)
	lane_only = false
	collision_layer = 4
	live = false; loose = false; visible = false; freeze = true; process_mode = PROCESS_MODE_DISABLED; position = Vector3(0, -40 - index * 4, 0)
func enter(p: Lane, st: int, l: int, s_: float) -> void:
	if lane_only: set_lane_only(false)
	path = p; stream = st; lane = l; s = s_; off = p.lane_off(l); from_off = off; move_t = 1.0; blink = 0; blink_t = 0.0; live = true; visible = true; freeze = false; process_mode = PROCESS_MODE_INHERIT; was.clear(); loose = false; slow_t = 0.0; loose_t = 0.0; stop_for = 0.0; unloading=false; horn_wait = 0.0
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
	slow_t = maxf(0.0, slow_t - d); v = maxf(0.0, v + acc * d); s += v * d; _stop_lights(acc < -1.2 or stop_for > 0.0)
	if move_t >= 0.8 and move_t < 1.0: blink = 0
	if move_t < 1.0: move_t = minf(1.0, move_t + d / MOVE); off = lerpf(from_off, path.lane_off(lane), smoothstep(0, 1, move_t))
	var t := path.frame(s + v * d, off); var side := (path.lane_off(lane) - from_off) / MOVE * 6.0 * move_t * (1.0 - move_t) if move_t < 1.0 else 0.0
	if side != 0.0: t = t.rotated_local(Vector3.UP, clampf(side / maxf(v, 6.0), -0.2, 0.2))
	if lane_only:
		lane_start = global_transform
		lane_target = t
		lane_step = 0
	else:
		_chase(t, d)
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
var close := 46.0              # up to here it has its full shape, beyond it the light piece
var has_far := false
var shown_signal := 0
var whole := true               # false: too far for wheels and cabin, only the light piece is left
func _process(d: float) -> void:
	var near := 1e12
	var here := global_position
	for e in eyes: near = minf(near, e.distance_squared_to(here))
	if eyes.is_empty(): near = 0.0
	var limit := maxf(close, 46.0) + (6.0 if whole else 3.0)
	if has_far and whole != (near < limit * limit):
		whole = not whole
		for m in body.get_children():
			if m.name != &"Far": m.visible = whole
		for h in get_children():
			if h is MeshInstance3D and h != red and h != glow and not amber.has(h): h.visible = whole
	var lit := blink != 0 and not loose and fmod(Time.get_ticks_msec() / 1000.0 + index * 0.13, 0.72) < 0.40
	var signal_now := blink if lit else 0
	if signal_now != shown_signal:
		shown_signal = signal_now
		amber[0].visible = signal_now < 0
		amber[1].visible = signal_now > 0
	if loose: return
	turn = fmod(turn - v / radius * d, TAU)
	if near < 2500.0:
		for w in wheels: w.rotation.x = turn
func knock(dv: Vector3, at: Vector3) -> void:   # dv = change of this car's speed, m/s
	if not live: return
	if lane_only: set_lane_only(false)
	if mild:
		if mild == 1:
			if slow_t <= 0.0: slow_t = SLOW   # a second push meanwhile does not make it longer
			dent(at, dv)
		return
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
