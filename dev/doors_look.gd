extends Node
# The workshop with everything open. Args: car ids (none = all that open). Pictures into OUT: shut, bonnet, doors, boot.
var m: Node
func shot(n: String, wait: int) -> void:
	for i in wait:
		await get_tree().process_frame
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/doors_%s.webp" % n, true, 0.9)
func _ready() -> void:
	get_tree().create_timer(75.0).timeout.connect(func(): print("DOORS out of time"); get_tree().quit()); Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.quality = 2
	m = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.full = false; Prefs.d.quality = 2; Prefs.d.paint = 1; DisplayServer.window_set_size(Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	await m.club.home(); var ids := OS.get_cmdline_user_args(); if ids.is_empty(): ids = PackedStringArray(m.club.OPENS)
	for id: String in ids:
		var t := Time.get_ticks_msec(); m.club.service(id); var k: Node3D = m.show_car.get_node("Service"); print("DOORS ", id, " built in ms ", Time.get_ticks_msec() - t); await shot(id + "_0", 30)
		for i in [0, 3]: if i == 0 or id != "lancermid": k.toggle(i); await get_tree().create_timer(0.7).timeout; await shot("%s_%d" % [id, i + 1], 12); k.reset(); await get_tree().create_timer(0.7).timeout
		k.move(1, true); k.move(2, true); k.view(Vector3(-4.6, 2.0, -0.9), Vector3(-0.2, 0.75, 0.15), 40); await get_tree().create_timer(0.7).timeout; await shot(id + "_2", 12)
	print("DOORS end"); get_tree().quit()
