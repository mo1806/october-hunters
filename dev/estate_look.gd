extends Node3D
# Pictures of the compounds. Args: triples "s off height look_s look_off look_y" separated by commas
func _ready() -> void:
	get_window().size = Vector2i(1600, 900); var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while not w.has_node("Mono"): await get_tree().process_frame
	Prefs.save_off = true; Prefs.d.quality = 1; var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; c.near = 0.1; c.fov = 55; Prefs.apply(w, get_viewport()); var i := 0
	for q in " ".join(OS.get_cmdline_user_args()).split(","):
		var v := q.strip_edges().split_floats(" "); c.position = w.at(v[0], v[1], v[2]); c.look_at(w.at(v[3], v[4], v[5]))
		for z in 14: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://es_%d.png" % i); i += 1
	get_tree().quit()
