extends Node3D
# The four wheel arches of a car: wheel on and wheel off. OUT= Args: ids…
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.quality = 2; DisplayServer.window_set_size(Vector2i(480, 400)); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.9, 0.35, 0.8); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.9
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 60, 0); add_child(s); var s2 := DirectionalLight3D.new(); s2.rotation_degrees = Vector3(-35, -60, 0); add_child(s2); var c := Camera3D.new(); add_child(c); c.fov = 32
	for id: String in OS.get_cmdline_user_args():
		var n: Node3D = Car.model(id, Color(0.25, 0.4, 0.65), 0.0, true).node; add_child(n); var sheet := Image.create(1920, 800, false, Image.FORMAT_RGB8)
		for q in ["Far", "Shade", "Under"]: if n.has_node(q): n.get_node(q).hide()
		for k in 4:
			var p: Vector3 = n.get_meta("wheels")[k][0]; var f := n.get_node(["FL", "FR", "RL", "RR"][k]); c.position = p + Vector3(signf(p.x) * 1.7, 0.1, 0.45 if k % 2 else -0.45); c.look_at(p + Vector3(0, 0.05, 0))
			for v in 2:
				f.visible = v == 0
				for i in 4: await get_tree().process_frame
				await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(480, 400); sheet.blit_rect(im, Rect2i(0, 0, 480, 400), Vector2i(k * 480, v * 400))
		sheet.save_jpg("%s/arch_%s.jpg" % [OS.get_environment("OUT"), id], 0.9); n.queue_free(); await get_tree().process_frame
	get_tree().quit()
