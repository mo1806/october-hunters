extends Node
# The inside of one car in big pictures: from between the seats (as test photographs show it), the driver's eyes, wheel, console, seats. Args: id. OUT = folder
func _ready() -> void:
	var W := 640; var H := 400; var v := SubViewport.new(); v.size = Vector2i(W, H); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.ground_bottom_color = Color(0.25, 0.22, 0.18); pm.ground_horizon_color = Color(0.5, 0.48, 0.42); sky.sky_material = pm; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.shadow_enabled = true; s.light_energy = 2.4; e.ambient_light_energy = 1.6; v.add_child(s); var c := Camera3D.new(); v.add_child(c); c.near = 0.03
	W = 1280; H = 800; v.size = Vector2i(W, H); var id: String = OS.get_cmdline_user_args()[0]; var car := Car.make(id, Color(0.36, 0.13, 0.03), 0.1); v.add_child(car); car.freeze = true; car.set_physics_process(false); car.crew(""); car.speed = 0
	var seat := Car.seat_of(car.body, id); car.cabin.live(true, car); var o := Vector3(0, seat.y, seat.z)
	var L := [[Vector3(0, 0.62, 0.42), Vector3(0, 0.30, -0.6), 72], [Vector3(-seat.x, 0.68, 0.06), Vector3(-seat.x + 0.20, 0.50, -0.8), 80], [Vector3(-seat.x, 0.50, -0.02), Vector3(-seat.x, 0.28, -0.5), 55], [Vector3(-0.05, 0.62, -0.05), Vector3(0, 0.16, -0.55), 62], [Vector3(0.0, 0.85, 0.5), Vector3(0, 0.0, 0.05), 60], [Vector3(0.0, 0.62, -0.75), Vector3(0, 0.30, 0.4), 82]]
	for k in L.size():
		c.fov = L[k][2]; c.position = o + L[k][0]; c.look_at(o + L[k][1], Vector3.UP)
		for q in 8: await get_tree().process_frame; if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
		var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_jpg("%s/in_%d.jpg" % [OS.get_environment("OUT"), k], 0.92)
	get_tree().quit()
