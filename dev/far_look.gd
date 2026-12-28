extends Node3D
# The far piece of cars, close up and at the distance where it takes over: as it is in the car's file, and light. Args: ids
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540)); get_viewport().use_taa = true
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 40, 0); s.light_energy = 3.0; s.shadow_enabled = true; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(80, 80); Build.add(self, p, Build.flat(Color(0.18, 0.18, 0.18), 0.9)); var c := Camera3D.new(); add_child(c); c.fov = 32
	for id in OS.get_cmdline_user_args():
		var pa: Array = Garage.TRAFFIC[id].paints if Garage.TRAFFIC.has(id) else [Color(0.6, 0.6, 0.6)]
		var n: Node3D = Car.model(id, pa[pa.size() - 1], 0.25).node; add_child(n); var z: Vector3 = n.get_meta("size"); var k := maxf(z.z, 4.0) / 4.6
		for w in [2, 3, 4]:
			var fq := n.get_node_or_null("Far") as MeshInstance3D
			if w == 3: fq.mesh = load("res://assets/light/%s_far.res" % id)
			c.position = Vector3(5.2, 2.1, -5.6 if w != 1 else 5.6) * k; c.look_at(Vector3(0, z.y * 0.42, 0))
			for q: MeshInstance3D in n.get_children(): q.visibility_range_begin = 0; q.visibility_range_end = 0; q.visible = (q.name == "Far") == (w < 4) and q.name != "Shade"
			for f in 6: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("user://look_far_%s_%d.png" % [id, w])
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
func _process(_d: float) -> void:
	if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
