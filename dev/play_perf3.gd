extends Node
# Cost of the empty corridor (menu page, no race): physics rate, interpolation, colliders, node count.
func ms(n := 26) -> float:
	for i in 8: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func _ready() -> void:
	Prefs.read(); Prefs.d.full = false; Prefs.d.vsync = false; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.show_car: await get_tree().process_frame
	for i in 40: await get_tree().process_frame
	var w: Node3D = m.world; print("nodes %d" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT)); print("60 Hz                %.1f" % await ms())
	Engine.physics_ticks_per_second = 5; print("5 Hz                 %.1f" % await ms()); Engine.physics_ticks_per_second = 60
	PhysicsServer3D.set_active(false); print("physics server off   %.1f" % await ms()); PhysicsServer3D.set_active(true)
	get_tree().physics_interpolation = false; print("no interpolation     %.1f" % await ms())
	Engine.physics_ticks_per_second = 5; print("no interp, 5 Hz      %.1f" % await ms())
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; print("+ bilinear           %.1f" % await ms())
	get_viewport().scaling_3d_scale = 0.3; print("+ tiny               %.1f" % await ms())
	RenderingServer.viewport_set_disable_3d(get_viewport().get_viewport_rid(), true); print("+ 3d off             %.1f" % await ms())
	m.ui.visible = false; print("+ ui off             %.1f" % await ms())
	w.queue_free(); m.show_car = null; print("+ no world           %.1f" % await ms())
	get_tree().quit()
