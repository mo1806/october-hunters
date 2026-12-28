extends "res://dev/ablate.gd"
# Tries cheaper settings on one frozen picture, each next to a fresh base line.
func prim() -> String: return "%.1fM %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
func trial(what: String, on: Callable, off: Callable) -> void:
	var a := await fps(1.5); on.call(); var b := await fps(1.5); var p := prim(); off.call(); var c := await fps(1.5); print("KNOB %-26s saves %.1f ms   %s" % [what, (a + c) / 2 - b, p])
func _ready() -> void:
	seed(7)
	process_mode = PROCESS_MODE_ALWAYS; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.rivals = 5; Prefs.d.traffic = 1; Prefs.d.kind = 0; Prefs.d.sky = 0; Prefs.d.view = 0; Prefs.d.quality = 1
	DisplayServer.window_set_size(Vector2i(1920, 1080)); while not m.show_car and not m.race: await get_tree().process_frame
	Prefs.apply(m.world, get_viewport()); if not m.race: m._go("solo", true)
	while not m.race or m.race.clock < 18: await get_tree().process_frame
	get_tree().paused = true; var vp := get_viewport(); print("KNOB base %.1f ms  %s" % [await fps(2.0), prim()]); var w: Node3D = m.world; var sun: DirectionalLight3D = w.get_children().filter(func(n): return n is DirectionalLight3D and n.layers != 1 << 19)[0]
	var re := Rear.now; re.process_mode = PROCESS_MODE_ALWAYS; print("KNOB with mirror %.1f ms" % await fps(2.0)); var kids := w.get_children()
	await trial("mirror off", func(): re.set_process(false), func(): re.set_process(true))
	await trial("mirror far 110", func(): re.eye.far = 110, func(): re.eye.far = 190)
	await trial("mirror far 5", func(): re.eye.far = 5, func(): re.eye.far = 190)
	await trial("mirror half size", func(): re.size = Vector2i(320, 76), func(): re.size = Vector2i(640, 150))
	var veg := kids.filter(func(n): return n is MultiMeshInstance3D)
	await trial("mirror without groups", func(): lay(veg, 1 << 17); re.eye.cull_mask &= ~(1 << 17), func(): lay(veg, 1); re.eye.cull_mask |= 1 << 17)
	var ms := kids.filter(func(n): return n is MeshInstance3D)
	await trial("mirror without meshes", func(): lay(ms, 1 << 17); re.eye.cull_mask &= ~(1 << 17), func(): lay(ms, 1); re.eye.cull_mask |= 1 << 17)
	var we: Environment = re.eye.environment
	await trial("mirror no sky/env", func(): var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.6, 0.65, 0.7); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.65, 0.7); re.eye.environment = e, func(): re.eye.environment = we)
	await trial("mirror no sun", func(): re.bare.visible = false, func(): re.bare.visible = true)
	get_tree().quit()
func _far(w: Node3D, d: float) -> void: for n in w.get_children(): if n.has_meta("endless"): n.visibility_range_end = d
func lay(a: Array, l: int) -> void: for n in a: n.layers = l
