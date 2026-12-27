extends Node
# Takes one picture per camera and measures the frame rate. Args: camera names.
func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().use_taa = true
	var t0 := Time.get_ticks_msec()
	var w: Node3D = load("res://world/corridor.tscn").instantiate()
	add_child(w)
	print("built in ", Time.get_ticks_msec() - t0, " ms")
	var names := OS.get_cmdline_user_args()
	if names.is_empty(): names = PackedStringArray(w.views.keys())
	for i in 60: await get_tree().process_frame
	for n in names:
		w._view(n)
		for i in 50: await get_tree().process_frame
		var a := Time.get_ticks_usec()
		for i in 40: await get_tree().process_frame
		print("%s fps %.1f  draw calls %d  tris %.2fM  vram %d MB" % [n, 40e6 / (Time.get_ticks_usec() - a), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
		get_viewport().get_texture().get_image().save_png("user://look_%s.png" % n)
	get_tree().quit()
