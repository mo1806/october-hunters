extends Node3D
# A car as it is, and with the lighter body of the lightest level, at the distance of the camera behind it. Args: ids
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540)); get_viewport().use_taa = true
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 40, 0); s.light_energy = 3.0; s.shadow_enabled = true; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(80, 80); Build.add(self, p, Build.flat(Color(0.18, 0.18, 0.18), 0.9)); var c := Camera3D.new(); add_child(c); c.fov = 32
	c.fov = 45
	for id in OS.get_cmdline_user_args():
		for q in 2:
			Prefs.d.quality = 1 - q; var n: Node3D = Car.model(id, Color(0.55, 0.10, 0.08), 0.1).node; add_child(n)
			for w in 2:
				c.position = Vector3(2.6 if w else 0.6, 1.7, -5.2 if w else 6.4); c.look_at(Vector3(0, 0.7, 0))
				for f in 5: await get_tree().process_frame
				get_viewport().get_texture().get_image().save_jpg("user://look_body_%s_%d%d.jpg" % [id, w, q], 0.92)
			n.queue_free(); await get_tree().process_frame
	get_tree().quit()
func _process(_d: float) -> void:
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
