extends Node
# Picture of the loading page as user://look_loading.png. Add --phone for the wide phone shape.
func _ready() -> void:
	Prefs.save_off = true; get_window().size = Vector2i(1920, 864) if OS.get_cmdline_user_args().has("--phone") else Vector2i(1920, 1080)
	add_child(load("res://ui/main.tscn").instantiate())
	for i in 40: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://look_loading%s.png" % ("_phone" if OS.get_cmdline_user_args().has("--phone") else "")); await get_tree().create_timer(11.0).timeout; get_tree().quit()
