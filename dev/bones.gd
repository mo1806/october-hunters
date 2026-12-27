extends Node3D
# Close look at the hands on the wheel, both curl directions
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(640, 360)); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; var we := WorldEnvironment.new(); we.environment = e; add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-60, 20, 0); add_child(s); AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	var cam := Camera3D.new(); add_child(cam); cam.near = 0.03; cam.fov = 50
	for k in 2:
		Person.curl_sign = Vector2(-1, -1) if k == 0 else Vector2(1, 1); var c := Car.make("evo9", Color.WHITE, 0.0); add_child(c); c.freeze = true; c.set_physics_process(false); c.crew("sport", "hoodie"); var w := c.cabin.wheel.global_position
		for q in 2:
			cam.position = w + [Vector3(0.05, 0.22, 0.42), Vector3(0.45, 0.15, 0.15)][q]; cam.look_at(w)
			for i in 12: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("user://look_pp_h%d_%s.png" % [k, "ft"[q]])
		c.queue_free(); await get_tree().process_frame
	get_tree().quit()
