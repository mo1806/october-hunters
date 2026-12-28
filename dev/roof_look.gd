extends Node3D
# Cars with their people, seen from above and through the side: do heads stay under the roof. Args: ids. Pictures to OUT.
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540)); get_viewport().msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.6, 0.7, 0.8); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-60, 40, 0); add_child(s); var c := Camera3D.new(); add_child(c); c.fov = 40
	for id in OS.get_cmdline_user_args():
		var n: Node3D = Car.model(id, Color(0.02, 0.06, 0.3), 0.0).node; add_child(n); Car.people(n, id, "sport", "hoodie"); var i := 0
		for v: Array in [[Vector3(1.6, 4.0, 1.6), Vector3(0, 1.2, 0.1)], [Vector3(-2.6, 1.5, 0.1), Vector3(0, 1.2, 0.1)]]:
			c.position = v[0]; c.look_at(v[1])
			for f in 8: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/roof_%s_%d.jpg" % [OS.get_environment("OUT"), id, i], 0.92); i += 1
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
