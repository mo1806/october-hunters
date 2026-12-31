extends Node3D
# One car, the views the owner judges by: front, back, side, both wheels, tailpipe. Args: ids… OUT= folder, TAG= in the file name, KIT= json of workshop parts, VIEWS= letters of fbswrx, Q= level
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.quality = int(OS.get_environment("Q")) if OS.get_environment("Q") else 2
	DisplayServer.window_set_size(Vector2i(1200, 720)); get_viewport().msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 52, 0); s.light_energy = 2.0; s.shadow_enabled = true; s.directional_shadow_max_distance = 20.0; add_child(s)
	var s2 := DirectionalLight3D.new(); s2.rotation_degrees = Vector3(-25, -120, 0); s2.light_energy = 0.7; add_child(s2)
	var p := PlaneMesh.new(); p.size = Vector2(60, 60); Build.add(self, p, Build.flat(Color(0.17, 0.17, 0.175), 0.9)); var c := Camera3D.new(); add_child(c); c.fov = 30; c.near = 0.02
	var kit: Dictionary = JSON.parse_string(OS.get_environment("KIT")) if OS.get_environment("KIT") else {}; var views := OS.get_environment("VIEWS") if OS.get_environment("VIEWS") else "fbswrx"
	for id: String in OS.get_cmdline_user_args():
		var d := Car.model(id, Garage.spec(id).get("colour", Color("b9c0c8")), 0.02, true); var n: Node3D = d.node; add_child(n)
		if not kit.is_empty(): preload("res://visual/custom.gd").dress(n, d.mats, id, preload("res://visual/custom.gd").normalize(kit))
		var W: Array = n.get_meta("wheels"); var z: Vector3 = n.get_meta("size"); var q := z.length() / 4.8
		var at := {"f": [Vector3(3.6, 1.35, -5.6) * q, Vector3(0, 0.62, -0.2)], "b": [Vector3(-3.6, 1.35, 5.6) * q, Vector3(0, 0.62, 0.2)], "s": [Vector3(7.6, 0.95, 0) * q, Vector3(0, 0.68, 0)],
			"w": [Vector3(W[1][0].x, W[1][0].y, W[1][0].z) + Vector3(1.55, 0.18, -0.55), W[1][0]], "r": [Vector3(W[3][0].x, W[3][0].y, W[3][0].z) + Vector3(1.55, 0.18, 0.55), W[3][0]], "x": [Vector3(0.5, 0.55, z.z * 0.5 + 2.2), Vector3(0.12, 0.38, z.z * 0.5 - 0.2)]}
		for v in views:
			c.position = at[v][0]; c.look_at(at[v][1]); c.fov = 26 if v in "wr" else 34 if v == "x" else 30
			for f in 5: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%s.jpg" % [OS.get_environment("OUT"), id, v, OS.get_environment("TAG")], 0.93)
		print("SHOT ", id); n.queue_free(); await get_tree().process_frame
	get_tree().quit()
