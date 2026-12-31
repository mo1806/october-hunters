extends Node3D
# The windows and pillars of one car from close by. Args: ids… OUT= folder, TAG=, Q= level
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.quality = int(OS.get_environment("Q")) if OS.get_environment("Q") else 2
	DisplayServer.window_set_size(Vector2i(1200, 720)); get_viewport().msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 52, 0); s.light_energy = 2.0; s.shadow_enabled = true; s.directional_shadow_max_distance = 20.0; add_child(s)
	var p := PlaneMesh.new(); p.size = Vector2(60, 60); Build.add(self, p, Build.flat(Color(0.17, 0.17, 0.175), 0.9)); var c := Camera3D.new(); add_child(c); c.near = 0.02
	for id: String in OS.get_cmdline_user_args():
		var d := Car.model(id, Garage.spec(id).get("colour", Color("b9c0c8")), 0.02, true); var n: Node3D = d.node; add_child(n)
		if OS.get_environment("CABIN"): preload("res://visual/kia.gd").showroom(n, id)
		var at := {"side": [Vector3(5.2, 1.5, 0.1), Vector3(0, 1.2, 0.1), 32], "left": [Vector3(-5.2, 1.5, 0.1), Vector3(0, 1.2, 0.1), 32], "wind": [Vector3(1.5, 1.9, -4.4), Vector3(0, 1.25, -0.4), 26], "apil": [Vector3(3.0, 1.55, -2.6), Vector3(0.7, 1.2, -0.7), 24], "rear": [Vector3(1.4, 1.7, 4.8), Vector3(0, 1.25, 1.6), 24], "dpil": [Vector3(3.2, 1.6, 3.6), Vector3(0.7, 1.25, 1.2), 24]}
		if OS.get_environment("NEAR"): at = {"n5": [Vector3(0.9, 1.95, -1.1), Vector3(0.45, 1.6, -0.25), 22], "n1": [Vector3(1.9, 1.75, -1.0), Vector3(0.68, 1.5, -0.35), 26], "n2": [Vector3(1.6, 1.6, 2.6), Vector3(0.72, 1.35, 0.9), 26], "n3": [Vector3(1.9, 1.45, 0.2), Vector3(0.75, 1.3, 0.2), 40], "n4": [Vector3(-1.9, 1.75, -1.0), Vector3(-0.68, 1.5, -0.35), 26]}
		for v: String in at:
			c.position = at[v][0]; c.look_at(at[v][1]); c.fov = at[v][2]
			for f in 5: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%s.jpg" % [OS.get_environment("OUT"), id, v, OS.get_environment("TAG")], 0.93)
		n.queue_free(); await get_tree().process_frame
	get_tree().quit()
