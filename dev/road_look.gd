extends Node
# The asphalt from eye height at a few places along the race.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); DisplayServer.window_set_size(Vector2i(1280, 720))
	while (await w.built) < 1.0: pass
	Prefs.d.quality = 1; Prefs.d.full = false; Prefs.apply(w, get_viewport()); var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; c.fov = 60; var L := Lane.make(Array(w.rt), 4, 0.0)
	for i in 6:
		var s := 500.0 + i * 700.0; c.global_position = L.at(s, 0.0) + Vector3.UP * 2.6; c.look_at(L.at(s + 11.0, 0.0))
		for k in 25: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("user://road_%d.jpg" % i)
	get_tree().quit()
