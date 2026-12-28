extends Node
# Phone: the resolution row (run with -- --phone and the mobile renderer).
func _ready() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m)
	while not m.show_car: await get_tree().process_frame
	var bad := 0
	for k in 6:
		Prefs.d.sharp = k; Prefs.apply(m.world, get_viewport()); var s := get_viewport().scaling_3d_scale; print("SHARP ", k, " ", snappedf(s, .01), " fixed ", Prefs.fixed()); bad += int((k > 0 and absf(s - Prefs.SHARPS[k]) > .001) or Prefs.fixed() != (k > 0))
	Prefs.d.sharp = 3; Prefs.apply(m.world, get_viewport()); m._settings(0)
	for i in 30:
		await get_tree().process_frame
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg("user://sharp.jpg", 0.9); print("SHARP bad ", bad); get_tree().quit()
