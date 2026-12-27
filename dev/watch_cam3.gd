extends "res://dev/watch.gd"
func _ready() -> void:
	super()
	view = 2
	for i in 90: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://look_live3.png")
	get_tree().quit()
