extends Node
# The inside of every car, as the driver sees it. Args: [--set a|b|c] ids... (none = all). One sheet, user://inside.jpg
func _ready() -> void:
	var W := 640; var H := 400; var v := SubViewport.new(); v.size = Vector2i(W, H); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.ground_bottom_color = Color(0.25, 0.22, 0.18); pm.ground_horizon_color = Color(0.5, 0.48, 0.42); sky.sky_material = pm; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.shadow_enabled = true; s.light_energy = 2.4; e.ambient_light_energy = 1.6; v.add_child(s); var c := Camera3D.new(); v.add_child(c); c.near = 0.03
	var ids := Array(OS.get_cmdline_user_args()); var far := ids.has("--back"); ids.erase("--back"); var n := ids.size() == 0
	if n: ids = Garage.SPECS.keys()
	var cols := 5 if n else 2; var out := Image.create(W * cols, H * ceili(float(ids.size()) / cols), false, Image.FORMAT_RGB8)
	for i in ids.size():
		var id: String = ids[i]; var car := Car.make(id, Color(0.5, 0.5, 0.52), 0.1); v.add_child(car); car.freeze = true; car.set_physics_process(false); car.crew(""); car.rpm = 2600; car.gear = 3; car.speed = 24
		var seat := Car.seat_of(car.body, id); c.fov = 72; c.position = Vector3(-seat.x, seat.y + 0.68, seat.z + 0.06); c.look_at(c.position + Vector3(0.34, -0.36, -1.0))
		if far: c.position = Vector3(0.25, seat.y + 0.80, seat.z + 0.85); c.look_at(Vector3(-0.1, seat.y + 0.12, seat.z - 0.5)); c.fov = 80
		car.cabin.live(true, car)
		for q in 12: await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % cols * W, i / cols * H)); print("IN ", i, " ", id); car.queue_free(); await get_tree().process_frame
	out.save_jpg("user://inside.jpg", 0.92); get_tree().quit()
