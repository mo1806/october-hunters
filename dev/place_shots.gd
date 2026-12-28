extends Node
# One look at every new place. Args: "near" (in front of the plot) or "road" (driver's eye), then from/to numbers.
func _ready() -> void:
	get_window().size = Vector2i(960, 540); get_window().always_on_top = false; var t0 := Time.get_ticks_msec()
	var a := OS.get_cmdline_user_args(); var road: bool = a.size() > 0 and a[0] == "road"
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); add_child(w)
	var P: Array = Places.data().places
	for i in a.slice(1):
		var q: Dictionary = P[int(i)]; var f := Places.frame(w, q)
		if a[0] == "sign": w.cam.position = w.at(q.s - 176, -1.8, 1.6); w.cam.look_at(w.at(q.s - 130, 0, 2.2)); w.cam.fov = 60
		elif road: w.cam.position = w.at(q.s - absf(q.off) * 0.9 - 15, -1.8, 1.6); w.cam.look_at(f * Vector3(0, 4, 0)); w.cam.fov = 55
		else: w.cam.position = f * Vector3(-q.w * 0.55, 3.5 + q.h * 0.2, 12 + q.w * 0.75); w.cam.look_at(f * Vector3(0, q.h * 0.45, 0)); w.cam.fov = 62
		for k in 10: await RenderingServer.frame_post_draw
		var g := get_viewport().get_texture().get_image(); g.resize(800, 450); g.save_jpg("user://pl_%02d.jpg" % int(i), 0.85); print("shot ", i, " ", Time.get_ticks_msec() - t0)
	get_tree().quit()
