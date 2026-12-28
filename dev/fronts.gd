extends Node
# Both ends of cars close up, for number plates against badges. Args: ids (none: all). user://fronts_N.jpg, four cars a sheet row pair
func _ready() -> void:
	var ids := Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = Garage.SPECS.keys()
	var v := SubViewport.new(); v.size = Vector2i(480, 300); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 1.2; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w)
	for y in [20, 200]: var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-30, y, 0); l.light_energy = 1.2; v.add_child(l)
	var c := Camera3D.new(); v.add_child(c); c.fov = 30; var out := Image.create(1920, 300 * ceili(ids.size() / 2.0), false, Image.FORMAT_RGB8)
	for i in ids.size():
		var n: Node3D = Car.model(ids[i], Garage.PAINTS[0], 0.0).node; v.add_child(n); var z: Vector3 = n.get_meta("size")
		for k in 2:
			var s := -1.0 if k == 0 else 1.0; c.position = Vector3(0.35 * s, 0.75, s * (z.z * 0.5 + 2.6)); c.look_at(Vector3(0, 0.62, 0))
			for q in 6: await RenderingServer.frame_post_draw
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, 480, 300), Vector2i((i % 2 * 2 + k) * 480, i / 2 * 300))
		n.queue_free(); await get_tree().process_frame
	out.save_jpg("user://fronts.jpg", 0.9); print("IDS ", ids); get_tree().quit()
