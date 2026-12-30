extends Node
# The moving picture behind the menu, alone: pictures of the seconds in AT=0,0.3,... to OUT, and what it costs the card (gpu ms at 1080p).
func _ready() -> void:
	var out := OS.get_environment("OUT"); get_window().size = Vector2i(1920, 1080); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); var m = load("res://ui/main.gd").new(); var r := TextureRect.new(); r.texture = load("res://assets/ui/menu/back.webp"); r.material = m._moving(); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(r)
	for x in OS.get_environment("AT").split(",", false):
		r.material.set_shader_parameter("held", float(x)); await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/b%06.2f.jpg" % [out, float(x)], 0.92)
	r.material.set_shader_parameter("held", -1.0); var v := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(v, true); get_viewport().disable_3d = true
	for mat in [r.material, null, r.material, null]:
		r.material = mat; var sum := 0.0; for i in 90: await get_tree().process_frame; if i >= 30: sum += RenderingServer.viewport_get_measured_render_time_gpu(v)
		print("BACK %s gpu %.2f ms" % ["moving" if mat else "still ", sum / 60.0])
	m.free(); get_tree().quit()
