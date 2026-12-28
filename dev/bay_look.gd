extends Node
# Every car as the garage of the game shows it, black paint (the hardest), front corner and wheel close. Args: ids... OUT = folder
func _ready() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); Prefs.d.full = false; DisplayServer.window_set_size(Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	Wallet.owned = Garage.SPECS.keys(); Prefs.d.paint = int(OS.get_environment("PAINT")) if OS.get_environment("PAINT") else 2; var a := Array(OS.get_cmdline_user_args()); if a.is_empty(): a = Garage.SPECS.keys()
	m._garage(m._menu); for i in 40: await get_tree().process_frame
	var v := get_viewport(); m.set_process(false); m.page.hide(); var c: Camera3D = m.cam; v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; v.scaling_3d_scale = 1.0
	for id in a:
		m._preview(id); for i in 6: await get_tree().process_frame
		var s: Node3D = m.show_car; var b := s.global_transform; var z: Vector3 = s.get_meta("size"); var i := 0
		var ends := [[Vector3(-0.5, 0.75, -z.z * 0.5 - 2.6), Vector3(0, 0.55, -z.z * 0.5), 34.0], [Vector3(0.5, 0.85, z.z * 0.5 + 2.6), Vector3(0, 0.65, z.z * 0.5), 34.0]]   # ENDS=1: straight at both plates
		if OS.get_environment("ENDS") == "2": ends = [[Vector3(-3.6, 0.9, -4.4), Vector3(0, 0.45, -0.3), 36.0], [Vector3(-3.4, 1.1, 4.6), Vector3(0, 0.45, 0.3), 36.0]]   # both corners
		for q: Array in ends if OS.get_environment("ENDS") else [[Vector3(-3.6, 1.2, -4.4), Vector3(0, 0.45, -0.3), 40.0], [Vector3(-2.9, 0.75, -z.z * 0.5 - 1.2), Vector3(-0.45, 0.5, -z.z * 0.33), 34.0]]:
			c.global_position = b * q[0]; c.look_at(b * q[1]); c.fov = q[2]
			for f in 14:
				await get_tree().process_frame
				if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
			RenderingServer.force_draw(false); v.get_texture().get_image().save_jpg("%s/bay_%s_%d.jpg" % [OS.get_environment("OUT"), id, i], 0.9); i += 1
	get_tree().quit()
