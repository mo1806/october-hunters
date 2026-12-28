extends Node
# Front and back of every car in one sheet, to check the number plates: -- [ids…]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var ids: Array = a if a.size() else JSON.parse_string(FileAccess.get_file_as_string("res://data/plates.json")).keys(); get_window().size = Vector2i(960, 540)
	var v := SubViewport.new(); v.size = Vector2i(320, 260); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X; add_child(v)
	var st := Environment.new(); st.background_mode = Environment.BG_COLOR; st.background_color = Color(0.5, 0.6, 0.7); st.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; st.ambient_light_color = Color.WHITE; st.ambient_light_energy = 0.9; var w := WorldEnvironment.new(); w.environment = st; v.add_child(w)
	var s := DirectionalLight3D.new(); v.add_child(s); var f := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(40, 40); f.mesh = pl; f.material_override = Build.flat(Color(0.25, 0.25, 0.25), 0.9); v.add_child(f)
	var c := Camera3D.new(); v.add_child(c); c.fov = 24
	var cols := 8; var rows := ceili(ids.size() * 2.0 / cols); var sheet := Image.create(cols * 320, rows * 260, false, Image.FORMAT_RGB8); var i := 0
	for id: String in ids:
		var n: Node3D = Car.model(id, Color(0.02, 0.10, 0.35), 0.05).node; v.add_child(n); var z: Vector3 = n.get_meta("size")
		for e in 2:
			var q := -1.0 if e == 0 else 1.0; c.position = Vector3(0.9 * q, 1.0, q * (z.z * 0.5 + 4.6)); c.look_at(Vector3(0, 0.75, q * z.z * 0.5)); s.rotation_degrees = Vector3(-40, 160 if e == 0 else -20, 0)
			for k in 4: await RenderingServer.frame_post_draw
			var g := v.get_texture().get_image(); g.convert(Image.FORMAT_RGB8); sheet.blit_rect(g, Rect2i(0, 0, 320, 260), Vector2i(i % cols * 320, i / cols * 260)); i += 1
		n.queue_free()
	sheet.save_jpg("user://ends.jpg", 0.9); get_tree().quit()
