class_name Fx
# Small visual effects made from code: smoke, sparks, glass, dust, splashes, tyre marks.
# Turns a running effect on or off; one that has died out, or is far from every camera, costs nothing.
static func run(p: GPUParticles3D, on: bool) -> void:
	for q in p.get_children(): if q is GPUParticles3D: run(q, on)
	var now := Time.get_ticks_msec()
	if on and not Npc.eyes.is_empty():
		var near := 1e12
		for e in Npc.eyes: near = minf(near, e.distance_squared_to(p.global_position))
		if near > 19600.0: on = false
	if on:
		if not p.visible: p.visible = true
		if not p.emitting: p.emitting = true
		p.set_meta("end", now + int(p.lifetime * 1000) + 200)
	else:
		if p.emitting: p.emitting = false
		if p.visible and now > int(p.get_meta("end", 0)): p.visible = false
static var puff: Texture2D
static func soft() -> Texture2D:
	if puff: return puff
	var n := 128; var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var f := FastNoiseLite.new(); f.frequency = 0.03; f.fractal_octaves = 4
	for y in n:
		for x in n:
			var d := Vector2(x - 63.5, y - 63.5).length() / 64.0; var a := clampf(1.0 - d, 0, 1); a = a * a * clampf(0.80 + f.get_noise_2d(x, y) * 0.7, 0, 1); im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps(); puff = ImageTexture.create_from_image(im); return puff
static func ramp(a: float, b: float, peak := 0.12) -> GradientTexture1D:
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(peak, Color(1, 1, 1, a)); g.add_point(0.6, Color(1, 1, 1, b)); var t := GradientTexture1D.new(); t.gradient = g; return t
static func grow(a: float, b: float) -> CurveTexture:
	var c := Curve.new(); c.max_value = maxf(a, b); c.add_point(Vector2(0, a)); c.add_point(Vector2(1, b)); var t := CurveTexture.new(); t.curve = c; return t
static func cloud(col: Color, n: int, life: float, s0: float, s1: float, alpha: float, lit := true) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.emitting = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; p.visibility_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 25, 60)); p.interpolate = true; p.fixed_fps = 0
	var m := ParticleProcessMaterial.new(); m.direction = Vector3(0, 1, 0); m.spread = 35; m.initial_velocity_min = 0.4; m.initial_velocity_max = 1.4; m.gravity = Vector3(0.5, 0.35, 0); m.damping_min = 0.6; m.damping_max = 1.4; m.angle_min = 0; m.angle_max = 360; m.angular_velocity_min = -25; m.angular_velocity_max = 25; m.scale_curve = grow(s0, s1); m.color_ramp = ramp(alpha, alpha * 0.55); m.color = col; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2.ONE; var t := StandardMaterial3D.new(); t.albedo_texture = soft(); t.vertex_color_use_as_albedo = true; t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; t.billboard_keep_scale = true; t.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if lit else BaseMaterial3D.SHADING_MODE_UNSHADED; t.proximity_fade_enabled = true; t.proximity_fade_distance = 0.6; q.material = t; p.draw_pass_1 = q; return p
static func engine_smoke() -> GPUParticles3D:
	var p := cloud(Color(0.55, 0.55, 0.56), 34, 2.6, 0.35, 2.4, 0.5); p.process_material.initial_velocity_max = 2.4; return p
static func tyre_smoke() -> GPUParticles3D: return cloud(Color(0.82, 0.81, 0.80), 40, 1.5, 0.5, 2.6, 0.30)
static func dust() -> GPUParticles3D: return cloud(Color(0.72, 0.60, 0.44), 40, 1.7, 0.5, 3.0, 0.34)
static func mist() -> GPUParticles3D: return cloud(Color(0.74, 0.78, 0.82) * (0.30 if Weather.night > 0.5 else 1.0), 44, 0.75, 0.35, 2.4, 0.09 if Weather.night > 0.5 else 0.16)
static func smoke_wall() -> GPUParticles3D:
	var p := cloud(Color(0.70, 0.70, 0.72), 90, 6.5, 1.6, 8.5, 0.85); p.process_material.initial_velocity_max = 3.0; p.process_material.spread = 80; return p
static func flame() -> GPUParticles3D:
	var p := cloud(Color(0.7, 1.4, 5.0), 26, 0.11, 0.24, 0.06, 0.9, false); p.local_coords = true; p.process_material.direction = Vector3(0, 0, 1); p.process_material.spread = 5; p.process_material.initial_velocity_min = 5; p.process_material.initial_velocity_max = 8; p.process_material.gravity = Vector3.ZERO; (p.draw_pass_1 as QuadMesh).material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; return p
static func flames(c: Car) -> GPUParticles3D:   # out of every tailpipe the car has; the others hang on the first
	var first: GPUParticles3D = null
	for at: Vector3 in preload("res://visual/exhaust.gd").mouths(c.body, c.size):
		var f := flame()
		if first: first.add_child(f); f.position = at - first.position
		else: first = f; c.add_child(f); f.position = at
	first.visible = not (c.body.has_meta("exhaust_tips") and c.body.get_meta("exhaust_tips").is_empty())   # an electric car has none
	return first
static func once(par: Node, at: Vector3, p: GPUParticles3D, keep: float) -> void:
	p.one_shot = true; p.explosiveness = 0.95; par.add_child(p); p.global_position = at; p.emitting = true; var e := p.create_tween(); e.tween_interval(keep); e.tween_callback(p.queue_free)
static func bits(col: Color, n: int, life: float, size: Vector3, fast: float, glow := 0.0) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; p.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 16, 24))
	var m := ParticleProcessMaterial.new(); m.direction = Vector3(0, 0.7, 0); m.spread = 75; m.initial_velocity_min = fast * 0.3; m.initial_velocity_max = fast; m.gravity = Vector3(0, -9.8, 0); m.angular_velocity_min = -400; m.angular_velocity_max = 400; m.scale_min = 0.4; m.scale_max = 1.5; m.scale_curve = grow(1.0, 0.2); p.process_material = m
	var b := BoxMesh.new(); b.size = size; var t := StandardMaterial3D.new(); t.albedo_color = col; t.roughness = 0.2; t.metallic = 0.3
	if glow > 0:
		t.emission_enabled = true; t.emission = col; t.emission_energy_multiplier = glow; m.particle_flag_align_y = true
	b.material = t; p.draw_pass_1 = b; return p
static func spray(col: Color, n: int, life: float, size: float, fast: float) -> GPUParticles3D:   # a running jet of drops
	var p := bits(col, n, life, Vector3(size, size, size) * 0.7, fast); p.process_material.initial_velocity_min = fast * 0.45; return p
static func sparks() -> GPUParticles3D:
	var p := bits(Color(1.0, 0.62, 0.25), 90, 0.5, Vector3(0.012, 0.15, 0.012), 8.0, 9.0); p.process_material.direction = Vector3(0, 0.35, 1); p.process_material.spread = 28; return p
# Crashes happen many times a minute, and making particles, materials and players in the middle of a frame held the picture for 10 to 30 ms.
# So a race makes them all before it starts and uses them again and again, oldest first.
static var shelf := {}            # kind -> [owner, nodes, next]
static func stock(par: Node) -> void:
	shelf.clear()
	_put(par, "spark", 12, func(): return bits(Color(1.0, 0.62, 0.25), 90, 0.55, Vector3(0.012, 0.16, 0.012), 10.0, 9.0))
	_put(par, "glass", 6, func(): return bits(Color(0.75, 0.85, 0.88), 90, 1.3, Vector3(0.035, 0.006, 0.03), 6.0))
	_put(par, "plastic", 6, func(): return bits(Color(0.05, 0.05, 0.055), 14, 1.5, Vector3(0.14, 0.03, 0.09), 5.5))
	_put(par, "dirt", 6, func(): return _burst(Color(0.6, 0.55, 0.48), 12, 1.2, 0.6, 2.8, 0.35))
	_put(par, "steam", 10, func(): return engine_smoke())
static func _put(par: Node, kind: String, n: int, make: Callable) -> void:
	var a := []
	for i in n:
		var p: GPUParticles3D = make.call()
		if i and kind != "steam": p.draw_pass_1 = a[0].draw_pass_1
		p.emitting = false; p.one_shot = kind != "steam"; p.explosiveness = 0.95 if kind != "steam" else 0.0; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if kind != "steam" else Node.PHYSICS_INTERPOLATION_MODE_INHERIT; par.add_child(p); a.append(p)
	shelf[kind] = [par, a, 0]
static func _use(par: Node, kind: String, at: Vector3, share: float, fast: float) -> bool:
	var q: Array = shelf.get(kind, [])
	if q.is_empty() or not is_instance_valid(q[0]) or q[0] != par: return false
	var p: GPUParticles3D = q[1][q[2]]; q[2] = (q[2] + 1) % q[1].size(); p.global_position = at; p.amount_ratio = share; var m: ParticleProcessMaterial = p.process_material
	if fast > 0: m.initial_velocity_min = fast * 0.3; m.initial_velocity_max = fast
	p.restart(); return true
static func steam(par: Node, onto: Node, at: Vector3) -> GPUParticles3D:   # a wreck keeps its own from then on
	var q: Array = shelf.get("steam", []); var p: GPUParticles3D
	if q.size() and is_instance_valid(q[0]) and q[0] == par and q[1].size(): p = q[1].pop_back(); par.remove_child(p)
	else: p = engine_smoke()
	p.position = at; onto.add_child(p); return p
static func crash(par: Node, at: Vector3, strength: float) -> void:
	if not _use(par, "spark", at, clampf(strength * 8, 10, 90) / 90.0, 5 + strength): once(par, at, bits(Color(1.0, 0.62, 0.25), int(clampf(strength * 8, 10, 90)), 0.55, Vector3(0.012, 0.16, 0.012), 5 + strength, 9.0), 1.0)
	if strength > 3.0:
		_use(par, "glass", at + Vector3.UP * 0.4, clampf(strength * 7, 10, 90) / 90.0, 3 + strength * 0.5); _use(par, "plastic", at + Vector3.UP * 0.3, 1.0, 3 + strength * 0.4); _use(par, "dirt", at, 1.0, 0.0)
static func _burst(c: Color, n: int, l: float, a: float, b: float, al: float) -> GPUParticles3D: return cloud(c, n, l, a, b, al)
# A race owns its idle one-shots. Never restart a burst that is still on screen.
# A busy pool falls back to the original transient path.
static func burst(par: Node, at: Vector3, key: String, make: Callable, keep: float) -> void:
	if not par.has_meta("burst_pool"): par.set_meta("burst_pool", {})
	var pool: Dictionary = par.get_meta("burst_pool")
	var slots: Array = pool.get_or_add(key, [])
	var effect: GPUParticles3D
	for candidate: GPUParticles3D in slots:
		if not candidate.visible:
			effect = candidate
			break
	if not effect:
		if slots.size() >= 3:
			once(par, at, make.call(), keep)
			return
		effect = make.call()
		effect.emitting = false
		effect.one_shot = true
		effect.explosiveness = 0.95
		effect.finished.connect(effect.hide)
		par.add_child(effect)
		slots.append(effect)
	effect.global_position = at
	effect.reset_physics_interpolation()
	effect.show()
	effect.restart()

static func splash(par: Node, at: Vector3, col: Color, size := 0.05) -> void:
	burst(par, at, "splash_%s_%s" % [col, size], func(): return bits(col, 40, 0.8, Vector3(size, size, size), 5.0), 1.2)
