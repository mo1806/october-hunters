extends Node3D
# Downloaded models as they come: args are full paths to glb files. Front and rear three-quarter pictures.
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(640, 360)); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; var we := WorldEnvironment.new(); we.environment = e; add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-45, 40, 0); add_child(s); var cam := Camera3D.new(); add_child(cam); cam.fov = 30
	for f in OS.get_cmdline_user_args():
		var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(f, st); var r: Node3D = d.generate_scene(st); add_child(r); var b := AABB(); var first := true
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var q := m.global_transform * m.get_aabb(); b = q if first else b.merge(q); first = false
		var L := maxf(b.size.x, b.size.z); var c := b.get_center(); cam.near = L * 0.01; cam.far = L * 20; print(f.get_file(), " ", b.size)
		for k in 2:
			var a: Vector3 = [Vector3(1.0, 0.55, 1.5), Vector3(-1.0, 0.55, -1.5)][k]; cam.position = c + a * L * 1.05; cam.look_at(c)
			for i in 5: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("user://look_pp_raw_%s_%s.png" % [f.get_file().get_basename(), "ft"[k]])
		r.queue_free(); await get_tree().process_frame
	get_tree().quit()
