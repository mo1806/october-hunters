extends Node3D
# The club logo on one car, large: no logo, middle white, middle red, both corners, and with the black film. dev/gd.sh 60 LOG res://dev/logo_big.tscn -- id
func _ready() -> void:
	Prefs.save_off = true; var id: String = OS.get_cmdline_user_args()[0]; get_viewport().msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 40, 0); s.light_energy = 1.6; s.shadow_enabled = true; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(60, 60); Build.add(self, p, Build.flat(Color(0.18, 0.18, 0.18), 0.9)); var c := Camera3D.new(); add_child(c); c.fov = 30; c.make_current(); DisplayServer.window_set_size(Vector2i(1280, 800))
	var sheet := Image.create(1920, 800, false, Image.FORMAT_RGB8); var k := 0
	for kit in [{"rim": 0}, {"logo": 1, "logo_size": 5}, {"logo": 2, "logo_size": 5}, {"logo": 2, "logo_at": 1, "logo_size": 8}, {"logo": 2, "logo_at": 2, "logo_size": 8}, {"logo": 2, "logo_size": 5, "glass": 2}]:
		var car := Car.make(id, Garage.PAINTS[Garage.SPECS[id].get("paint", 0)], 0.03); add_child(car); car.freeze = true; car.set_physics_process(false); car.suit(Garage.trim({"kit": kit})); car.crew("sport", "")
		c.look_at_from_position(Vector3(1.5, 2.0, 5.9), Vector3(0, 0.85, 1.2))
		for i in 14: await get_tree().process_frame; if i > 9 and not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(640, 400, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(0, 0, 640, 400), Vector2i(k % 3 * 640, k / 3 * 400)); k += 1
		print("KIT ", kit, " logo ", car.body.has_node("Logo")); car.queue_free()
	sheet.save_jpg(OS.get_environment("OUT") + "/%s.jpg" % id, 0.93); print("DONE"); get_tree().quit()
