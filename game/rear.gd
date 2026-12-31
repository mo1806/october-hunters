class_name Rear extends SubViewport
# What is behind the car, once, for every mirror: the strip above the road and the three in the cabin.
static var now: Rear
var car: Car
var eye := Camera3D.new()
var beat := 0
var since := 0.0
var wanted := false
func _init(c: Car) -> void:
	car = c; size = Vector2i(640, 150); render_target_update_mode = SubViewport.UPDATE_DISABLED; positional_shadow_atlas_size = 0; mesh_lod_threshold = 8.0; eye.far = 150; eye.near = 0.3; eye.keep_aspect = Camera3D.KEEP_WIDTH; eye.fov = 62; eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(eye); now = self
var sun: DirectionalLight3D
var bare: DirectionalLight3D
# The engine would draw all the sun's shadows again for this small picture (over half its price). So it gets a sun of its own without shadows, which no other camera sees.
func no_shadows(world: Node, cams: Array) -> void:
	for n in world.get_children():
		if n is DirectionalLight3D and Weather.is_sun(n): sun = n
		# With the shared sky the engine works the whole sky out again for every mirror picture (3 ms), because its sun and exposure differ. Its own haze and sky avoid that; darker, as it looks into the sun.
		if n is WorldEnvironment: var e: Environment = n.environment.duplicate(); e.sky = n.environment.sky.duplicate(); e.sky.radiance_size = Sky.RADIANCE_SIZE_32; e.fog_sun_scatter = 0.0; e.glow_enabled = false; e.ssr_enabled = false; e.ssao_enabled = false; e.ssil_enabled = false; e.sdfgi_enabled = false; e.tonemap_exposure *= 0.55; eye.environment = e
	if not sun: return
	bare = sun.duplicate(); bare.shadow_enabled = false; bare.layers = 1 << 19; sun.get_parent().add_child(bare); sun.layers = 1 << 18; eye.cull_mask = 0xFFFFF & ~(1 << 18)
	for c: Camera3D in cams: c.cull_mask &= ~(1 << 19)
func _exit_tree() -> void:
	if now == self: now = null
	if bare: bare.queue_free(); bare = null
	if is_instance_valid(sun): sun.layers = 1
func _process(d: float) -> void:   # about 15, 20 or 30 pictures a second by the graphics level, never two frames in a row
	beat += 1; since += d
	if not wanted or beat < 2 or since < ([0.062, 0.046, 0.030][Prefs.d.quality] if not Prefs.least() else 0.09): return
	if is_instance_valid(bare) and is_instance_valid(sun):
		if bare.transform != sun.transform: bare.transform = sun.transform
		if bare.light_color != sun.light_color: bare.light_color = sun.light_color
		if bare.light_energy != sun.light_energy: bare.light_energy = sun.light_energy
		var env:=find_world_3d().environment
		if env and eye.environment:
			if eye.environment.fog_light_color != env.fog_light_color: eye.environment.fog_light_color = env.fog_light_color
			if eye.environment.fog_density != env.fog_density: eye.environment.fog_density = env.fog_density
			if eye.environment.sky_rotation != env.sky_rotation: eye.environment.sky_rotation = env.sky_rotation
	beat = 0; since = 0.0
	var x := car.get_global_transform_interpolated(); eye.global_transform = Transform3D(x.basis.orthonormalized() * Basis(Vector3.UP, PI), x * Vector3(0, car.size.y * 0.86, car.size.z * 0.5 + 0.05)); render_target_update_mode = SubViewport.UPDATE_ONCE
