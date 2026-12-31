class_name Weather extends Node3D
# Day, night, fog and rain. Two numbers every shader can read (`night`, `wet`), the sky, the sun and the haze, and what only exists then:
# street lamps, lamps of the cars, falling rain.
const NAMES := ["نهار", "ليل", "شبورة", "مطر", "ليل ومطر", "شروق"]
const IN := 1 << 1               # what is inside a car: street and car lamps have no shadows, so they would shine through the roof
const OUT := 0xFFFFFFFF & ~IN
static var kind := 0
static var night := 0.0
static var wet := 0.0
static var now: Weather
static var day := {}            # how the world looks by day, read once
# The mirror has a dedicated sun on layer 20. Fill light stays on both cameras.
static func is_sun(n: DirectionalLight3D) -> bool:
	return n.layers != 1 << 19 and n.name != &"DawnFill"
static var soak := 0.0          # how wet the road is by now: follows `wet` slowly while the weather turns
static func grip() -> float: return lerpf(1.0, 0.86, soak)
# called for every level change and every race: the world, and which weather
static func apply(w: Node3D, k: int) -> void:
	kind = clampi(k, 0, NAMES.size()-1); night = float(kind in [1, 4]); wet = float(kind in [3, 4]); RenderingServer.global_shader_parameter_set("night", night); RenderingServer.global_shader_parameter_set("wet", wet); soak = wet
	SunShade.show_(); var e: Environment; var sun: DirectionalLight3D; var probe: ReflectionProbe
	for n in w.get_children():
		if n is WorldEnvironment: e = n.environment
		elif n is DirectionalLight3D and Weather.is_sun(n): sun = n
		elif n is ReflectionProbe: probe = n
	if not e or not sun: return
	if day.is_empty(): day = {"sun": sun.light_energy, "col": sun.light_color, "fog": e.fog_density, "fogc": e.fog_light_color, "sat": e.adjustment_saturation, "con": e.adjustment_contrast, "aer": e.fog_aerial_perspective, "sky": e.fog_sky_affect, "scat": e.fog_sun_scatter, "glow": e.glow_intensity, "bloom": e.glow_bloom, "turn": sun.transform, "rotation": e.sky_rotation}
	var v: Dictionary = [
		{},
		{"sun": 0.16, "col": Color(0.55, 0.66, 1.0), "fog": 0.0011, "fogc": Color(0.050, 0.042, 0.038), "aer": 0.0, "sky": 0.0, "scat": 0.0, "glow": 0.7, "bloom": 0.06, "sat": 1.05},
		{"sun": 1.1, "col": Color(1.0, 0.95, 0.88), "fog": 0.0125, "fogc": Color(0.66, 0.66, 0.65), "aer": 0.0, "sky": 0.97, "scat": 0.10, "sat": 0.88, "con": 1.02},
		{"sun": 0.75, "col": Color(0.86, 0.92, 1.0), "fog": 0.0030, "fogc": Color(0.42, 0.45, 0.48), "aer": 0.0, "sky": 0.45, "scat": 0.0, "sat": 0.92, "con": 1.08},
		{"sun": 0.07, "col": Color(0.55, 0.66, 1.0), "fog": 0.0032, "fogc": Color(0.040, 0.036, 0.036), "aer": 0.0, "sky": 0.2, "scat": 0.0, "glow": 0.8, "bloom": 0.08, "sat": 1.05},
		{"sun": 4.5, "col": Color(1.0,0.74,0.49), "fog": .0018, "fogc": Color(.97,.72,.49), "aer": .36, "sky": .022, "scat": .085, "sat": 1.16, "con": 1.12, "glow": .43, "bloom": .014}][kind]
	var bounce := w.get_node_or_null("DawnFill") as DirectionalLight3D
	if kind==5 and not bounce:
		bounce=DirectionalLight3D.new()
		bounce.name="DawnFill"
		bounce.layers=1
		bounce.light_color=Color("c1dbff")
		bounce.light_specular=0.0
		bounce.light_energy=1.12
		bounce.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		w.add_child(bounce)
		bounce.look_at_from_position(Vector3(-.86,.37,.35),Vector3.ZERO)
	if bounce: bounce.visible = kind==5
	e.ambient_light_energy = 1.19 if kind==5 else (1.0 if e.sdfgi_enabled else .85)
	sun.transform=day.turn
	e.sky_rotation=day.rotation
	if kind==5:
		e.sky_rotation=Vector3.ZERO
		sun.look_at_from_position(Vector3(.97,.143,-.227).normalized(),Vector3.ZERO)
	var g := func(n: String) -> Variant: return v.get(n, day[n])
	sun.light_energy = g.call("sun"); sun.light_color = g.call("col"); e.fog_density = g.call("fog"); e.fog_light_color = g.call("fogc"); e.fog_aerial_perspective = g.call("aer"); e.fog_sky_affect = g.call("sky"); e.fog_sun_scatter = g.call("scat")
	e.glow_intensity = g.call("glow"); e.glow_bloom = g.call("bloom"); e.adjustment_saturation = g.call("sat"); e.adjustment_contrast = g.call("con"); (e.sky.sky_material as ShaderMaterial).set_shader_parameter("kind", kind)
	if probe and day.get("probe", 0) != kind: day["probe"] = kind; probe.position.y += 0.05 if probe.position.y < 2.3 else -0.05   # a moved probe takes its picture again
	_letters(w); if now and now.of != kind: now.free(); now = null
	if kind and not now and not (night == 0.0 and wet == 0.0): now = Weather.new(); now.of = kind; w.add_child(now)
# from the weather there is to another one, slowly. `by`: who owns the change (it ends with the race)
static func shift(by: Node, w: Node3D, k: int, secs := 6.0) -> void:
	var e: Environment; var sun: DirectionalLight3D
	for n in w.get_children():
		if n is WorldEnvironment: e = n.environment
		elif n is DirectionalLight3D and is_sun(n): sun = n
	if not e or not sun: apply(w, k); return
	var was_ := [sun.light_energy, sun.light_color, e.fog_density, e.fog_light_color, soak, e.fog_sky_affect]
	apply(w, k); var t := by.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(sun, "light_energy", sun.light_energy, secs).from(was_[0]); t.tween_property(sun, "light_color", sun.light_color, secs).from(was_[1])
	t.tween_property(e, "fog_density", e.fog_density, secs).from(was_[2]); t.tween_property(e, "fog_light_color", e.fog_light_color, secs).from(was_[3]); t.tween_property(e, "fog_sky_affect", e.fog_sky_affect, secs).from(was_[5])
	if e.volumetric_fog_enabled: t.tween_property(e, "volumetric_fog_density", 0.006 if k == 2 else 0.0012, secs)
	t.tween_method(func(v: float): soak = v; RenderingServer.global_shader_parameter_set("wet", v), was_[4], wet, secs * (1.0 if wet > was_[4] else 2.5))   # drying takes longer
# a race in which the weather turns: the same for everybody, because it only hangs on the number of the race and its clock
const TURNS := 6                 # the choice after the last of NAMES
const COURSE := [[5, 0, 2, 3, 0], [0, 3, 2, 0, 5], [2, 0, 3, 0, 5], [3, 2, 0, 3, 5]]
static func first(seed_: int) -> int: return COURSE[posmod(seed_, 4)][0]
static func at_time(seed_: int, t: float) -> int: return COURSE[posmod(seed_, 4)][int(t / (38.0 + posmod(seed_, 7) * 2.0)) % 5]
static func _letters(w: Node3D) -> void:   # by night the signs shine
	if day.get("letters", 0.0) == night: return
	day["letters"] = night
	for l in w.find_children("*", "Label3D", true, false):
		if not l.has_meta("day"): l.set_meta("day", l.shaded)
		if l.get_meta("day"): l.shaded = night == 0.0
# Prepare the exact mesh/material combinations while the first road loads.
# A one-frame private viewport also exercises the draw path without affecting the race.
static var lamp_mesh: QuadMesh
static var rain_mesh: ArrayMesh
static var rain_shader := preload("res://shaders/rain.gdshader")
static func _lamp_mesh() -> QuadMesh:
	if not lamp_mesh: lamp_mesh = glow_quad(Color(1.0, 0.66, 0.32), 1.5)
	return lamp_mesh

static func _rain_instance() -> MeshInstance3D:
	if not rain_mesh: rain_mesh = _cones()
	var n := MeshInstance3D.new()
	n.mesh = rain_mesh
	var material := ShaderMaterial.new()
	material.shader = rain_shader
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	return n

static func warm(parent: Node3D) -> SubViewport:
	var group := SubViewport.new()
	group.size = Vector2i(32, 32)
	group.own_world_3d = true
	group.render_target_update_mode = SubViewport.UPDATE_ONCE
	group.msaa_3d = parent.get_viewport().msaa_3d
	group.add_child(Camera3D.new())
	group.add_child(_rain_instance())
	var halos := MultiMeshInstance3D.new()
	halos.position = Vector3(0, 0, -4)
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halos.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _lamp_mesh()
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	halos.multimesh = mm
	group.add_child(halos)
	parent.add_child(group)
	return group

var of := 0
var pour: MeshInstance3D
var veil: ShaderMaterial
var sound: AudioStreamPlayer
var fell := 0.0
func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	if night > 0:
		for p: Node3D in get_parent().pieces.values(): _lamps(p)
	if wet > 0:
		pour = _rain_instance()
		veil = pour.material_override
		add_child(pour)
		sound = AudioStreamPlayer.new()
		sound.stream = Voice.sound("rain"); sound.volume_db = -9.0; add_child(sound)
		if sound.stream: sound.play()
func _exit_tree() -> void:
	if now == self: now = null
	for n in lit: if is_instance_valid(n): n.hide()
var lit: Array[Node3D] = []     # the street lamps, one group in each piece of the road
static func greet(p: Node3D, signs: Array[Label3D]) -> void:   # a piece of the road has just come
	if now and night > 0.0: now._lamps(p)
	for l in signs:
		l.set_meta("day", true)
		l.shaded = night == 0.0
# Keep the halo mesh visible at all distances. Each 128 m cell fits in
# a 91 m radius. The original lights finish fading at 135 m.
class LampBank extends Node3D:
	const CELL := 128.0
	var cells := {}
	var last := PackedVector3Array()
	var previous_origin := Vector3.INF

	func add_pole(pos: Vector3) -> void:
		var cell := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
		cells.get_or_add(cell, []).append(pos)

	func sync(views: PackedVector3Array) -> void:
		var moved := last.size() != views.size() or previous_origin != global_position
		if not moved:
			for i in views.size():
				if last[i].distance_squared_to(views[i]) > 24.0 * 24.0:
					moved = true
					break
		if not moved: return
		last = views
		previous_origin = global_position
		for cell: Vector2i in cells:
			var center := global_position + Vector3(cell.x + 0.5, 0, cell.y + 0.5) * CELL
			var near := false
			for eye in views:
				var dx := eye.x - center.x
				var dz := eye.z - center.z
				if dx * dx + dz * dz < 290.0 * 290.0:
					near = true
					break
			var data: Variant = cells[cell]
			if data is Node3D:
				if data.visible != near: data.visible = near
			elif near:
				var group := Node3D.new()
				for o: Vector3 in data:
					var l := SpotLight3D.new()
					l.light_cull_mask = OUT
					l.light_color = Color(1.0, 0.70, 0.40)
					l.light_energy = 110.0
					l.spot_range = 27.0
					l.spot_angle = 66.0
					l.spot_attenuation = 1.1
					l.spot_angle_attenuation = 0.7
					l.light_specular = 0.6
					l.position = o + Vector3.UP * 12.4
					l.rotation.x = -PI / 2
					l.distance_fade_enabled = true
					l.distance_fade_begin = 95.0
					l.distance_fade_length = 40.0
					l.light_bake_mode = Light3D.BAKE_DISABLED
					group.add_child(l)
				add_child(group)
				cells[cell] = group

func _views() -> PackedVector3Array:
	var views := Npc.eyes.duplicate()
	var cam := get_viewport().get_camera_3d()
	if cam: views.append(cam.global_position)
	var w := get_parent()
	for eye: Vector3 in w.eyes: views.append(eye)
	if w.probe and w.probe.is_inside_tree(): views.append(w.probe.global_position)
	if is_instance_valid(Rear.now) and Rear.now.wanted: views.append(Rear.now.eye.global_position)
	return views

func _lamps(p: Node3D) -> void:
	var home := p.get_node_or_null("StreetLamps") as LampBank
	if home:
		lit.append(home)
		home.sync(_views())
		home.show()
		return
	home = LampBank.new()
	home.name = "StreetLamps"
	p.add_child(home)
	lit.append(home)
	var W: Dictionary = p.W
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _lamp_mesh()
	var at: Array[Vector3] = []
	for pos:Vector3 in W.get("isle_lights",[]):
		var warm:=OmniLight3D.new()
		warm.position=pos
		warm.light_color=Color("ffd398")
		warm.light_energy=18
		warm.light_specular=.17
		warm.light_cull_mask=OUT
		warm.omni_range=10.5
		warm.distance_fade_enabled=true
		warm.distance_fade_begin=82.0
		warm.distance_fade_length=40.0
		home.add_child(warm)
	for q: Array in W.lamps:
		var b := Basis(Vector3.UP, q[2]); var o := Vector3(q[0], q[4] if q.size() > 4 else 0.0, q[1])
		for s in [-1.0, 1.0]: at.append(o + b * Vector3(s * 2.15, 12.45, 0))
		home.add_pole(o)
	for pos: Vector3 in W.get("avenue_lights", []):   # the silver lamps of visual/avenue.gd
		var l := SpotLight3D.new(); l.light_cull_mask = OUT; l.light_color = Color(1.0, 0.82, 0.60); l.light_energy = 70.0; l.spot_range = 26.0; l.spot_angle = 68.0; l.spot_attenuation = 1.1; l.spot_angle_attenuation = 0.7; l.light_specular = 0.6; l.position = pos; l.rotation.x = -PI / 2; l.distance_fade_enabled = true; l.distance_fade_begin = 95.0; l.distance_fade_length = 40.0; home.add_child(l)
	home.sync(_views())
	mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at[i]))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; home.add_child(n)
static func glow_quad(c: Color, z: float) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(z, z); q.material = Build.shader("res://shaders/glow.gdshader", {"col": c}); return q
static func _cones() -> ArrayMesh:   # three open tubes, one inside the other; uv = around and along
	var o := ArrayMesh.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 24
	for k in 3:
		var r: float = [2.6, 5.0, 9.5][k]; var h: float = [7.0, 11.0, 16.0][k]
		for i in n:
			var a := TAU * i / n; var b := TAU * (i + 1) / n; st.set_color(Color(k / 3.0, 0, 0))
			for c in [[a, -1.0], [a, 1.0], [b, 1.0], [a, -1.0], [b, 1.0], [b, -1.0]]: st.set_uv(Vector2(c[0] / TAU, c[1] * 0.5 + 0.5)); st.add_vertex(Vector3(cos(c[0]) * r, c[1] * h * 0.5, sin(c[0]) * r))
	return st.commit(o)
var was := Vector3.INF
var drift := Vector3.ZERO
func _process(d: float) -> void:
	if not lit.is_empty():
		var views := _views()
		for bank in lit:
			if is_instance_valid(bank): bank.sync(views)
	if not pour: return
	var c := get_viewport().get_camera_3d()
	if not c: pour.visible = false; return
	pour.visible = true; var p := c.global_position; var v := (p - was) / maxf(d, 0.001) if was != Vector3.INF and was.distance_to(p) < 6.0 else Vector3.ZERO; was = p; drift = drift.lerp(v, 1.0 - exp(-d * 6.0))
	var fall := Vector3(0.8, -9.5, 0.3) - drift * 0.55; fell = fmod(fell + fall.length() * d, 1000.0); var up := -fall.normalized(); var x := up.cross(Vector3(0.0, 0.0, 1.0) if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	pour.global_transform = Transform3D(Basis(x, up, x.cross(up)), p); veil.set_shader_parameter("fell", fell); veil.set_shader_parameter("fast", clampf(drift.length() / 50.0, 0, 1))
static func headlights(z: Vector3, own: bool, tint := Color.WHITE) -> SpotLight3D:   # real light, for the racers only
	var l := SpotLight3D.new(); l.light_cull_mask = OUT; l.light_color = Color(1.0, 0.94, 0.84) * tint.lerp(Color.WHITE, 0.35); l.light_energy = 130.0 if own else 50.0; l.spot_range = 62.0 if own else 34.0; l.spot_angle = 30.0; l.spot_attenuation = 1.0; l.spot_angle_attenuation = 0.9; l.position = Vector3(0, 1.5, -z.z * 0.5 + 0.2); l.rotation.x = -0.10; l.distance_fade_enabled = not own; l.distance_fade_begin = 60.0; l.distance_fade_length = 25.0; l.shadow_enabled = own and Prefs.d.quality == 2; return l
