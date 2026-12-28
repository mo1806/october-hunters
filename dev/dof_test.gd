extends Node
# The menu with the picture drawn smaller than the screen and the far side out of focus, one picture per way. OUT = folder.
func _ready() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1600, 900)); Prefs.d.full = false
	while not m.show_car: await get_tree().process_frame
	m._menu()
	for i in 60: await get_tree().process_frame
	m.set_process(false); var v := get_viewport()
	for q in [[2, 1.0], [2, 0.67], [1, 0.67], [0, 0.67], [2, 0.5]]:
		v.scaling_3d_mode = q[0]; v.scaling_3d_scale = q[1]
		for i in 20: await get_tree().process_frame
		await RenderingServer.frame_post_draw; v.get_texture().get_image().save_jpg("%s/dof_%d_%d.jpg" % [OS.get_environment("OUT"), q[0], int(q[1] * 100)])
	get_tree().quit()
