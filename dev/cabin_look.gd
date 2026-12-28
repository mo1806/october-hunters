extends Node
# Pillars and glass of every car from the driver's eyes: ahead, own door, other door, back. Args: ids... Sheets of 4 cars, user://cabin_N.jpg
func _ready() -> void:
	var W := 640; var H := 400; var v := SubViewport.new(); v.size = Vector2i(W, H); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.ground_bottom_color = Color(0.25, 0.22, 0.18); pm.ground_horizon_color = Color(0.5, 0.48, 0.42); sky.sky_material = pm; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.shadow_enabled = true; s.light_energy = 2.4; e.ambient_light_energy = 1.6; v.add_child(s); var c := Camera3D.new(); v.add_child(c); c.near = 0.03
	W = 640; H = 400; var ids := Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = Garage.SPECS.keys(); print("IDS ", ids)
	var out: Image
	for i in ids.size():
		if i % 4 == 0: out = Image.create(W * 4, H * 4, false, Image.FORMAT_RGB8)
		var id: String = ids[i]; var car := Car.make(id, Color(0.5, 0.06, 0.05), 0.1); v.add_child(car); car.freeze = true; car.set_physics_process(false); car.crew(""); car.speed = 24
		var seat := Car.seat_of(car.body, id); car.cabin.live(true, car); c.position = Vector3(-seat.x, seat.y + 0.68, seat.z + 0.06)
		for k in 4:
			c.fov = 82; c.look_at(c.position + [Vector3(0.22, -0.06, -1.0), Vector3(-1.0, -0.12, -0.45), Vector3(1.0, -0.12, -0.55), Vector3(0.45, -0.06, 1.0)][k])
			for q in 8:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k * W, i % 4 * H))
		print("IN ", i, " ", id); car.queue_free(); await get_tree().process_frame
		if i % 4 == 3 or i == ids.size() - 1: out.save_jpg("user://cabin_%d.jpg" % (i / 4), 0.9)
	get_tree().quit()
