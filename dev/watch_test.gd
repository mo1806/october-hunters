extends "res://dev/watch.gd"
# Checks the live view: fps per camera and one picture each, then quits.
func _ready() -> void:
	super()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 60: await get_tree().process_frame
	for k in 4:
		view = k
		for i in 40: await get_tree().process_frame
		var a := Time.get_ticks_usec()
		for i in 60: await get_tree().process_frame
		print("live view %d fps %.1f" % [k + 1, 60e6 / (Time.get_ticks_usec() - a)])
		get_viewport().get_texture().get_image().save_png("user://look_live%d.png" % (k + 1))
	view = 0
	for m in [["native + taa", Viewport.SCALING_3D_MODE_BILINEAR, 1.0, true], ["fsr2 77%", Viewport.SCALING_3D_MODE_FSR2, 0.77, false], ["fsr2 59%", Viewport.SCALING_3D_MODE_FSR2, 0.59, false], ["77% + taa", Viewport.SCALING_3D_MODE_BILINEAR, 0.77, true]]:
		get_viewport().scaling_3d_mode = m[1]; get_viewport().scaling_3d_scale = m[2]; get_viewport().use_taa = m[3]
		for i in 30: await get_tree().process_frame
		var a := Time.get_ticks_usec()
		for i in 50: await get_tree().process_frame
		print("live mode %s fps %.1f" % [m[0], 50e6 / (Time.get_ticks_usec() - a)])
	get_tree().quit()
