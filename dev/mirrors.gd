extends Node
# Every car from the driver's head towards both door mirrors; what the game turns into a mirror is painted magenta.
func _ready() -> void:
	var W := 440; var H := 300; var v := SubViewport.new(); v.size = Vector2i(W, H); v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.35, 0.45, 0.55); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.9
	var w := WorldEnvironment.new(); w.environment = e; v.add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 20, 0); v.add_child(s); var c := Camera3D.new(); v.add_child(c); c.near = 0.03; c.fov = 34
	var ids: Array = (["carens", "cerato", "swift"] if OS.get_cmdline_user_args().has("odd") else Garage.SPECS.keys()); var out := Image.create(W * 6, H * ceili(ids.size() / 3.0), false, Image.FORMAT_RGB8); var pink := Build.flat(Color(1, 0, 1), 1.0); pink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pink.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in ids.size():
		var id: String = ids[i]; var n: Node3D = Car.model(id, Color(0.75, 0.33, 0.01), 0.03).node; v.add_child(n); var big: Vector3 = n.get_meta("size"); var seat := Car.seat_of(n, id); var said := ""
		for k in 2:
			var z := -1.0 + k * 2.0; var g := Cabin.door_mirror(n, id, big, z); var b: Vector3 = Cabin.glass_of["%s%d" % [id, int(z)]]; said += " %s %.2f x %.2f" % ["left" if k == 0 else "right", b.x, b.y] if g else " NONE"
			if g: var f := MeshInstance3D.new(); f.mesh = g; f.position.z = 0.004; f.material_override = pink; n.add_child(f)
			if Cabin.rim_of.has("%s%d" % [id, int(z)]): var ri := MeshInstance3D.new(); ri.mesh = Cabin.rim_of["%s%d" % [id, int(z)]]; ri.material_override = Build.flat(Color(0.03, 0.03, 0.03), 0.5); n.add_child(ri)
			c.position = Vector3(-seat.x, seat.y + 0.66, seat.z + 0.05); c.look_at(Vector3(z * big.x * 0.5, seat.y + 0.42, seat.z - 0.65)); c.fov = 34 if k == 0 else 22
			for q in 4: await RenderingServer.frame_post_draw
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i((i % 3 * 2 + k) * W, i / 3 * H))
		print("MIR %d %s %s" % [i, id, said]); n.queue_free(); await get_tree().process_frame
	out.save_jpg("user://mirrors.jpg", 0.9); get_tree().quit()
