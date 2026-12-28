extends Node3D
# The front wheel of every car, from the side and at an angle; BARE=1 without our own brake discs. Args: ids... OUT = folder
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(420, 420)); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.6, 0.65); e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, -60, 0); add_child(s); var c := Camera3D.new(); add_child(c); c.fov = 24
	var bare := OS.get_environment("BARE") != ""; var a := Array(OS.get_cmdline_user_args()); if a.is_empty(): a = Garage.SPECS.keys()
	for id in a:
		var n: Node3D = Car.model(id, Color(0.05, 0.12, 0.35), 0.0, true).node; add_child(n)
		if bare: for q in n.find_children("Rotor", "", true, false) + n.find_children("Carrier", "", true, false): q.hide()
		var f := n.get_node("FL") as MeshInstance3D; if OS.get_environment("NOWHEEL"): f.hide()
		var p := f.global_position; var sd := signf(p.x); print("WHEEL ", id, " r ", n.get_meta("wheels")[0][1], " aabb ", f.get_aabb(), " parts ", f.mesh.get_surface_count(), " tris ", f.mesh.get_faces().size() / 3)
		c.position = p + Vector3(sd * 2.0, 0.25, -0.9); c.look_at(p); for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/wh%s_%s.jpg" % [OS.get_environment("OUT"), "n" if OS.get_environment("NOWHEEL") else "b" if bare else "", id]); n.queue_free(); await get_tree().process_frame
	get_tree().quit()
