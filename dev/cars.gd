extends Node3D
# Lines up downloaded car files for judging: one picture each, plus size and parts. Args: folder names...
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540)); get_viewport().use_taa = true
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 40, 0); s.light_energy = 3.0; s.shadow_enabled = true; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(60, 60); Build.add(self, p, Build.flat(Color(0.18, 0.18, 0.18), 0.9))
	var c := Camera3D.new(); add_child(c); c.fov = 32
	var a := OS.get_cmdline_user_args(); var dir := a[0]
	for i in range(1, a.size()):
		var n: Node3D; var d := GLTFDocument.new(); var st := GLTFState.new()
		if dir == "ready": n = load("res://assets/cars/%s.scn" % a[i]).instantiate()
		else: d.append_from_file(dir + "/" + a[i] + ".glb", st); n = d.generate_scene(st)
		add_child(n); var b := AABB(); var first := true; var tris := 0
		for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var x := q.global_transform * q.get_aabb(); b = x if first else b.merge(x); first = false
			for k in q.mesh.get_surface_count(): tris += q.mesh.surface_get_array_index_len(k) / 3
		var L := maxf(b.size.x, b.size.z); var k := 4.6 / L if dir != "ready" or L > 6 else 1.0; n.scale *= k; n.position = -Vector3(b.get_center().x, b.position.y, b.get_center().z) * k
		print("%s size %.2f x %.2f x %.2f tris %d" % [a[i], b.size.x, b.size.y, b.size.z, tris])
		c.position = Vector3(5.2, 2.1, -5.6); c.look_at(Vector3(0, 0.6, 0))
		for f in 14: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://look_car_%s.png" % a[i]); 
		if dir == "ready":
			c.position = Vector3(-5.2, 2.1, 5.6); c.look_at(Vector3(0, 0.6, 0))
			for f in 14: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("user://look_car_%s_b.png" % a[i])
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
