extends Node
# One sheet a car: from outside in front, behind and from the side, and what the driver sees ahead, to the right and behind. Args: ids... Pictures go to $OUT/own_<id>.jpg
func _ready() -> void:
	var W := 640; var H := 400; var v := SubViewport.new(); v.size = Vector2i(W, H); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.ground_bottom_color = Color(0.25, 0.22, 0.18); pm.ground_horizon_color = Color(0.5, 0.48, 0.42); sky.sky_material = pm; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.shadow_enabled = true; s.light_energy = 2.4; e.ambient_light_energy = 1.6; v.add_child(s); var c := Camera3D.new(); v.add_child(c); c.near = 0.03; var fl := Node3D.new(); v.add_child(fl); Build.box(fl, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Build.flat(Color(0.2, 0.2, 0.21), 0.9))
	for id: String in OS.get_cmdline_user_args():
		if not Garage.SPECS.has(id): continue
		var car := Car.make(id, Color(0.5, 0.06, 0.05), 0.05); v.add_child(car); car.freeze = true; car.set_physics_process(false); car.crew("sport", "hoodie"); var out := Image.create(W * 3, H * 2, false, Image.FORMAT_RGB8); var L: float = car.size.z
		var seat := Car.seat_of(car.body, id); var eye: Vector3 = car.pilot.transform * car.pilot.eye()
		for k in 6:
			if k == 3: car.pilot.headless(true); car.cabin.live(true, car); eye = car.pilot.transform * car.pilot.eye()
			c.fov = 34 if k < 3 else 82
			if k < 3: c.look_at_from_position([Vector3(-L * 0.95, 1.5, -L * 1.25), Vector3(L * 0.95, 1.6, L * 1.25), Vector3(-L * 1.75, 1.1, 0)][k], Vector3(0, car.size.y * 0.42, 0))
			else: c.look_at_from_position(eye, eye + [Vector3(0.22, -0.12, -1.0), Vector3(1.0, -0.2, -0.45), Vector3(0.45, -0.1, 1.0)][k - 3])
			for q in 8:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k % 3 * W, k / 3 * H))
		out.save_jpg(OS.get_environment("OUT") + "/own_%s.jpg" % id, 0.9); print("CAR %s size %.2v hip %.2v eye %.2v" % [id, car.size, seat, eye]); car.queue_free(); await get_tree().process_frame
	print("DONE bad=0"); get_tree().quit()
