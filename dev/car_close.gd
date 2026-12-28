extends Node3D
# A finished car from close by, six sides. Args: car ids. Pictures to OUT.
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540)); get_viewport().msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 40, 0); s.light_energy = 2.0; s.shadow_enabled = true; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(60, 60); Build.add(self, p, Build.flat(Color(0.18, 0.18, 0.18), 0.9)); var c := Camera3D.new(); add_child(c); c.fov = 40
	for id in OS.get_cmdline_user_args():
		var n: Node3D = load("res://assets/cars/%s.scn" % id).instantiate(); add_child(n)
		for q in ["Far", "Shade"]: if n.has_node(q): n.get_node(q).hide()
		var i := 0
		for v: Array in [[Vector3(2.8, 1.3, -4.0), Vector3(0, 0.6, -0.9)], [Vector3(-2.8, 1.3, 4.0), Vector3(0, 0.7, 0.9)], [Vector3(4.6, 1.2, 0), Vector3(0, 0.7, 0)], [Vector3(0, 1.0, 4.6), Vector3(0, 0.7, 0)], [Vector3(0, 1.0, -4.6), Vector3(0, 0.7, 0)], [Vector3(2.5, 4.2, 2.0), Vector3(0, 0.6, 0)]]:
			c.position = v[0]; c.look_at(v[1])
			for f in 6: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [OS.get_environment("OUT"), id, i], 0.92); i += 1
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
