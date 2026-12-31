extends Node3D
# All workshop rims on one car, close by. Args: car, from, to. OUT= file. LIGHT=1 the light ones. LEFT=1 the left side
func _ready() -> void:
	Prefs.save_off = true; Prefs.d.quality = 0 if OS.get_environment("LIGHT") else 2; DisplayServer.window_set_size(Vector2i(480, 480)); get_viewport().msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var m := PanoramaSkyMaterial.new(); m.panorama = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr"); e.sky.sky_material = m; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 52, 0); s.light_energy = 2.0; s.shadow_enabled = true; add_child(s); var s2 := DirectionalLight3D.new(); s2.rotation_degrees = Vector3(-25, -120, 0); s2.light_energy = 0.7; add_child(s2)
	var a := OS.get_cmdline_user_args(); var C := preload("res://visual/custom.gd"); var c := Camera3D.new(); add_child(c); c.fov = 24; c.near = 0.02; var lo := int(a[1]); var hi := int(a[2]); var W := 5; var im := Image.create(480 * W, 480 * ceili((hi - lo + 1) / float(W)), false, Image.FORMAT_RGB8)
	for k in range(lo, hi + 1):
		var d := Car.model(a[0], Color("b9c0c8"), 0.02, true); var n: Node3D = d.node; add_child(n); C.dress(n, d.mats, a[0], C.normalize({"spokes": k})); var p: Vector3 = n.get_meta("wheels")[0 if OS.get_environment("LEFT") else 1][0]
		c.position = p + Vector3(1.62 * signf(p.x), 0.16, -0.52); c.look_at(p); var t := 0
		for q in n.find_children("Wheel*", "MeshInstance3D", true, false): if q.get_parent().name == "FR" and q.name in ["WheelKit", "WheelFar"]: for i in q.mesh.get_surface_count(): t += 0 if q.name == "WheelFar" else q.mesh.surface_get_array_index_len(i) / 3
		for f in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var g := get_viewport().get_texture().get_image(); g.convert(Image.FORMAT_RGB8); im.blit_rect(g, Rect2i(0, 0, 480, 480), Vector2i((k - lo) % W, (k - lo) / W) * 480); print("RIM ", k, " tris ", t); n.queue_free(); await get_tree().process_frame
	im.save_jpg(OS.get_environment("OUT"), 0.9); get_tree().quit()
