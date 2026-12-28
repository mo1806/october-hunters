extends Node
# People on the pavement from close by and from the road.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); DisplayServer.window_set_size(Vector2i(1280, 720))
	while (await w.built) < 1.0: pass
	for i in 6: await get_tree().process_frame
	Prefs.d.quality = 1; Prefs.d.full = false; Prefs.apply(w, get_viewport()); var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; c.fov = 50; var n := 0
	for m in w.get_children():
		if not m.has_meta("folk") or m.multimesh.instance_count < 3: continue
		n += 1
		if n % 3 or n > 18: continue
		var t: Transform3D = m.multimesh.get_instance_transform(0); var p: Vector3 = m.position + t.origin; c.global_position = p + Vector3(3.5, 1.7, 5.0); c.look_at(p + Vector3.UP * 0.9)
		for i in 25: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("user://walk_%d.jpg" % (n / 3))
	get_tree().quit()
