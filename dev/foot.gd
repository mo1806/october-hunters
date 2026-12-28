extends Node
# Where the foot of the windscreen stands against our dashboard, every car. Then big bright pictures of the ids given: ahead, left corner, right corner. user://foot_ID.jpg
func _ready() -> void:
	var ids := Array(OS.get_cmdline_user_args())
	for id in Garage.SPECS:
		var p := "res://assets/cabin/%s_trim.res" % id
		if not ResourceLoader.exists(p): print("FT ", id, " no trim"); continue
		var n: Node3D = Car.model(id, Color.RED, 0.0).node; var s := Car.seat_of(n, id); var W: Array = n.get_meta("wheels"); var w := minf(absf(W[0][0].x), absf(W[2][0].x)) - 0.03; var b: PackedVector3Array = load(p).get_meta("base"); var q := ""
		for i in [0, b.size() / 4, b.size() / 2, b.size() - 1]: q += " (%.2f %.3f %.2f)" % [b[i].x, b[i].y - s.y - 0.415, b[i].z - s.z]
		print("FT %s w %.2f n %d %s" % [id, w, b.size(), q]); n.free()
	var v := SubViewport.new(); v.size = Vector2i(960, 600); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.2, 0.6, 0.25); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 2.5; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 2.2
	var we := WorldEnvironment.new(); we.environment = e; v.add_child(we); var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, 150, 0); l.light_energy = 1.5; v.add_child(l); var c := Camera3D.new(); v.add_child(c); c.near = 0.03
	for id in ids:
		var car := Car.make(id, Color(0.8, 0.06, 0.6), 0.0); v.add_child(car); car.freeze = true; car.set_physics_process(false); car.crew(""); var s := Car.seat_of(car.body, id); car.cabin.live(true, car); c.position = Vector3(-s.x, s.y + 0.68, s.z + 0.06); var o := Image.create(2880, 600, false, Image.FORMAT_RGB8)
		for k in 3:
			c.fov = [75, 60, 60][k]; c.look_at(c.position + [Vector3(0.22, -0.20, -1.0), Vector3(-0.45, -0.30, -1.0), Vector3(1.0, -0.22, -0.9)][k])
			for q in 8: await RenderingServer.frame_post_draw
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); o.blit_rect(im, Rect2i(0, 0, 960, 600), Vector2i(k * 960, 0))
		o.save_jpg("user://foot_%s.jpg" % id, 0.9); car.queue_free(); await get_tree().process_frame
	get_tree().quit()
