extends Node
# The asphalt from eye height at a few places along the race.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); DisplayServer.window_set_size(Vector2i(1280, 720))
	while (await w.built) < 1.0: pass
	Prefs.d.quality = 1; Prefs.d.full = false; Prefs.apply(w, get_viewport()); var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; c.fov = 60; var L := Lane.make(Array(w.rt), 4, 0.0)
	var at := Array(OS.get_cmdline_user_args()).map(func(x): return float(x)); if at.is_empty(): at = [500.0, 1200.0, 1900.0, 2600.0, 3300.0, 4000.0]
	for i in at.size():
		var s: float = at[i]; c.global_position = L.at(s, 0.0) + Vector3.UP * 2.6; c.look_at(L.at(s + 11.0, 0.0) + (Vector3.UP * 2.6 if OS.get_cmdline_user_args().size() else Vector3.ZERO))
		for k in 25: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("user://road_%d.jpg" % i)
	get_tree().quit()
