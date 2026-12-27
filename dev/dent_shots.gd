extends Node3D
# Cars with a known front-left blow and side blow, to judge the dent shader.
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540)); get_viewport().use_taa = true; var w: Node = load("res://dev/cars.gd").new(); w.free()
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; var we := WorldEnvironment.new(); we.environment = e; add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 40, 0); s.light_energy = 3; s.shadow_enabled = true; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(60, 60); Build.add(self, p, Build.flat(Color(0.18, 0.18, 0.18), 0.9)); var cam := Camera3D.new(); add_child(cam); cam.fov = 32; cam.position = Vector3(5.2, 2.1, -5.6); cam.look_at(Vector3(0, 0.6, 0)); AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	for id in ["evo9", "logan", "w124"]:
		for k in 2:
			var c := Car.make(id, Garage.PAINTS[[0, 1, 3][["evo9", "logan", "w124"].find(id)]], 0.1); add_child(c); c.freeze = true; c.set_physics_process(false)
			if k: c.add_dent(Vector3(0.5, 0.55, -c.size.z * 0.48), Vector3(-1, 0, 9)); c.add_dent(Vector3(c.size.x * 0.5, 0.6, 0.6), Vector3(-7, 0, 0))
			for i in 12: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("user://look_dent_%s%d.png" % [id, k]); c.queue_free(); await get_tree().process_frame
	get_tree().quit()
