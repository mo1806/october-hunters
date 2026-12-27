extends Node3D
# People alone and in cars, to judge pose, seat and throw.
func snap(n: String) -> void:
	for i in 14: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://look_pp_%s.png" % n)
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540)); get_viewport().use_taa = true
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; var we := WorldEnvironment.new(); we.environment = e; add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 60, 0); s.light_energy = 3; s.shadow_enabled = true; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(60, 60); Build.add(self, p, Build.flat(Color(0.18, 0.18, 0.18), 0.9)); var cam := Camera3D.new(); add_child(cam); cam.fov = 34; cam.make_current(); AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	var a := OS.get_cmdline_user_args()
	if a.has("--alone"):
		var k := 0
		for w in Person.LOOKS:
			var q := Person.make(w, k != 1); add_child(q); q.position = Vector3(k * 1.15 - 2.3, 0.6, 0); q.set_process(false); q.steer = 0.5 if k == 1 else 0.0
			if k == 2: q.holding = "egg"; q.out = 0.45
			if k == 3: q.out = 1; q.t_throw = 0.10
			if k == 4: q.out = 1; q.t_throw = 0.21
			q.pose(0.001); k += 1
		cam.position = Vector3(0.6, 1.3, 6.2); cam.look_at(Vector3(0, 0.8, 0)); await snap("alone"); cam.position = Vector3(-6, 1.5, 2.2); cam.look_at(Vector3(0, 0.8, 0)); await snap("alone2")
		get_tree().quit(); return
	var ids: Array = Garage.SPECS.keys().filter(func(k): return a.has(k)) if Array(a).any(func(k): return Garage.SPECS.has(k)) else Garage.SPECS.keys()
	for id in ids:
		var c := Car.make(id, Garage.PAINTS[1], 0.1); add_child(c); c.freeze = true; c.set_physics_process(false); c.crew("sport", "hoodie")
		for q in [c.pilot, c.mate]: q.set_process(false)
		for g in c.body.find_children("*", "MeshInstance3D", false, false):
			for i in g.mesh.get_surface_count():
				var mt := g.get_active_material(i) as ShaderMaterial
				if mt and mt.shader.resource_path.ends_with("car_glass.gdshader") and a.has("--clear"): mt.set_shader_parameter("alpha", 0.05)
		if a.has("--in"):
			c.pilot.headless(true); c.cabin.live(true, c); c.rpm = 5200; c.speed = 31; c.gear = 3; cam.fov = 78; cam.near = 0.03; var ey := c.pilot.to_global(c.pilot.eye()); cam.position = ey; cam.look_at(ey + Vector3(0.06, -0.16, -1)); await snap(id + "_f"); cam.look_at(ey + Vector3(1.2, -0.35, -0.7)); await snap(id + "_t"); c.queue_free(); await get_tree().process_frame; continue
		cam.position = Vector3(3.6, 1.7, -3.6); cam.look_at(Vector3(0, 0.75, 0.0)); await snap(id + "_f")
		c.mate.out = 1; c.mate.t_throw = 0.20; c.mate.aim = Vector3(-0.1, 0.15, 1); c.mate.pose(0.001); cam.position = Vector3(3.4, 1.9, 4.2); cam.look_at(Vector3(0.2, 0.85, 0)); await snap(id + "_t"); c.queue_free(); await get_tree().process_frame
	get_tree().quit()
