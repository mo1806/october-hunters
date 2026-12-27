extends "res://dev/watch.gd"
# Checks the live view along the whole route: frame rate and one picture at every stop, then quits.
func _ready() -> void:
	super()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 60: await get_tree().process_frame
	var k := 0
	for q: Array in STOPS:
		s = q[1]; k += 1; view = 3 if k == 3 else 0
		for i in 45: await get_tree().process_frame
		var a := Time.get_ticks_usec(); var worst := 0.0; var l := a
		for i in 60:
			await get_tree().process_frame
			var n := Time.get_ticks_usec(); worst = maxf(worst, n - l); l = n
		print("live %-28s fps %.1f  slowest frame %.0f ms" % [q[0], 60e6 / (Time.get_ticks_usec() - a), worst / 1000.0])
		get_viewport().get_texture().get_image().save_png("user://look_live%d.png" % k)
	get_tree().quit()
