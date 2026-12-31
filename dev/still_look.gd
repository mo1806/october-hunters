extends Node3D
# Does the caliper stand still? A real car of the race, its wheels turned by hand to four places and steered; front right wheel. Also measures it. Args: ids… OUT= Q= KIT=
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.quality = int(OS.get_environment("Q")) if OS.get_environment("Q") else 2; DisplayServer.window_set_size(Vector2i(400, 320)); get_viewport().msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.6, 0.65); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.9
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 60, 0); add_child(s); var c := Camera3D.new(); add_child(c); c.fov = 28; c.current = true
	var kit: Dictionary = JSON.parse_string(OS.get_environment("KIT")) if OS.get_environment("KIT") else {}; var ids := OS.get_cmdline_user_args(); var sheet := Image.create(1600, 320 * ids.size(), false, Image.FORMAT_RGB8); var bad := 0
	for j in ids.size():
		var car := Car.make(ids[j], Color(0.35, 0.05, 0.05), 0.0); add_child(car); car.freeze = true; car.set_physics_process(false); car.suit({"art": 0, "matt": 0, "rim": 0, "plate": "", "low": 0, "kit": kit}); var pads := []
		for i in 4:
			for wh in car.wheels: wh.turn = i * 1.35; wh.spin = 0.0
			car.steer_now = [0.0, 0.0, 0.5, -0.5][i]; car._show(0.0); var p: Vector3 = car.wheels[1].at; c.position = p + Vector3(1.6, 0.12, -0.35); c.look_at(p)
			for k in 4: await get_tree().process_frame
			for q in 4:
				var h: Node3D = car.wheels[q].node; if not h.has_node("Carrier"): continue
				var up: Vector3 = (h.get_node("Carrier").global_basis.y).normalized(); if up.distance_to(Vector3.UP) > 0.02: bad += 1; print("TURNS ", ids[j], " wheel ", q, " ", up)
			await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(400, 320); sheet.blit_rect(im, Rect2i(0, 0, 400, 320), Vector2i(i * 400, j * 320))
		car.free()
	sheet.save_jpg(OS.get_environment("OUT"), 0.9); print("STILL bad=", bad); get_tree().quit()
