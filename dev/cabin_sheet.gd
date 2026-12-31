extends Node
# Dashboards of every car as test photographs show them: from between the seats, and from the driver's eyes. Args: ids... OUT = folder, one picture for each car
func _ready() -> void:
	var W := 900; var H := 560; var v := SubViewport.new(); v.size = Vector2i(W, H); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.ground_bottom_color = Color(0.25, 0.22, 0.18); pm.ground_horizon_color = Color(0.5, 0.48, 0.42); sky.sky_material = pm; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.shadow_enabled = true; s.light_energy = 2.4; e.ambient_light_energy = 1.6; v.add_child(s); var c := Camera3D.new(); v.add_child(c); c.near = 0.03
	var ids := Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = Garage.SPECS.keys()
	print("IDS ", ids)
	for id: String in ids:
		var car := Car.make(id, Color(0.36, 0.13, 0.03), 0.1); v.add_child(car); car.freeze = true; car.set_physics_process(false); car.crew(""); car.speed = 0
		var seat := Car.seat_of(car.body, id); if car.cabin: car.cabin.live(true, car)
		var o := Vector3(0, seat.y, seat.z); var out := Image.create(W * 2, H, false, Image.FORMAT_RGB8)
		var L := [[Vector3(0, 0.62, 0.30), Vector3(0, 0.30, -0.6), 72], [Vector3(-seat.x, 0.68, 0.06), Vector3(-seat.x + 0.20, 0.42, -0.8), 80]]
		for k in 2:
			c.fov = L[k][2]; c.position = o + L[k][0]; c.look_at(o + L[k][1], Vector3.UP)
			for q in 8:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k * W, 0))
		out.save_jpg("%s/%s.jpg" % [OS.get_environment("OUT"), id], 0.9); print("IN ", id, " cabin=", car.cabin != null, " own=", car.cabin == null or not Cabin.conf.has(id), " seat=", seat); car.queue_free(); await get_tree().process_frame
	get_tree().quit()
