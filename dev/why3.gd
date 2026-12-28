extends Node
# Frozen race, medium level: switches one thing at a time, with the plain picture measured again in between.
var m: Node; var Q := int(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--q") + 1]) if OS.get_cmdline_user_args().has("--q") else 1
func ms(n := 14) -> float:   # draws without showing and waits for the card: a covered window or a busy desktop does not count
	var v := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(v, true); var a := []
	for i in n + 4:
		RenderingServer.force_draw(false, 0.016); RenderingServer.force_sync()
		if i >= 4: a.append(RenderingServer.viewport_get_measured_render_time_gpu(v) + 0.0)
	cpu = RenderingServer.viewport_get_measured_render_time_cpu(v); a.sort(); return a[a.size() / 2]
var cpu := 0.0
func dr() -> String: return "draws %d prims %.1fM" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; Prefs.d.quality = Q; m = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	get_tree().paused = true; var v := get_viewport(); var e: Environment; var sun: DirectionalLight3D
	for n in m.world.get_children():
		if n is WorldEnvironment: e = n.environment
		if n is DirectionalLight3D: sun = n
	await get_tree().process_frame; print("WHY base gpu %.1f %s cpu %.1f" % [ms(), dr(), cpu])
	var pr: Node3D = m.world.find_children("*", "ReflectionProbe", true, false)[0]; var g0 := func(on: bool) -> void:
		m.world.visible = on; m.race.visible = on
	var trees := []; var solid := []
	for c: GeometryInstance3D in m.world.find_children("*", "GeometryInstance3D", true, false):
		if c.visible and c is MultiMeshInstance3D: trees.append(c)
		elif c.visible: solid.append(c)
	var T := {"probe off": [func(): pr.visible = false, func(): pr.visible = true], "soft shadow 0": [func(): RenderingServer.directional_soft_shadow_filter_set_quality(0), func(): RenderingServer.directional_soft_shadow_filter_set_quality(2)], "sun off": [func(): sun.visible = false, func(): sun.visible = true],
		"flat ambient": [func(): e.ambient_light_source = 2; e.reflected_light_source = 1, func(): e.ambient_light_source = 3; e.reflected_light_source = 2], "all multimesh": [func(): trees.map(func(c): c.visible = false), func(): trees.map(func(c): c.visible = true)], "all single meshes": [func(): solid.map(func(c): c.visible = false), func(): solid.map(func(c): c.visible = true)],
		"empty": [func(): g0.call(false), func(): g0.call(true)], "empty .4": [func(): g0.call(false); v.scaling_3d_scale = 0.4, func(): g0.call(true); v.scaling_3d_scale = 0.74], "tonemap linear": [func(): e.tonemap_mode = 0, func(): e.tonemap_mode = 4], "adjust off": [func(): e.adjustment_enabled = false, func(): e.adjustment_enabled = true], "shadow 2048": [func(): RenderingServer.directional_shadow_atlas_set_size(2048, true), func(): RenderingServer.directional_shadow_atlas_set_size(4096, true)], "shadow 60 m": [func(): sun.directional_shadow_max_distance = 60, func(): sun.directional_shadow_max_distance = 100]}
	for k in T:   # off, on, off, on: the difference is trusted only if it repeats
		var df := []; var info := ""
		for z in 3: var on := ms(); T[k][0].call(); var of := ms(); info = dr(); T[k][1].call(); df.append(on - of)
		df.sort(); print("WHY %-18s saves %.1f  (%.1f to %.1f)  %s" % [k, df[1], df[0], df[2], info])
	get_tree().quit()
func _hud(on: bool) -> void:
	for h in m.find_children("*", "CanvasLayer", true, false): h.visible = on
