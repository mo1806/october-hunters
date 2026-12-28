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
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.view = 0; Prefs.d.quality = Q; m = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.view = 0; Prefs.d.quality = Q; DisplayServer.window_set_size(Vector2i(1920, 1080))
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	get_tree().paused = true; var v := get_viewport(); var e: Environment; var sun: DirectionalLight3D
	for n in m.world.get_children():
		if n is WorldEnvironment: e = n.environment
		if n is DirectionalLight3D: sun = n
	await get_tree().process_frame; print("WHY base gpu %.1f %s cpu %.1f" % [ms(), dr(), cpu])
	if OS.get_cmdline_user_args().has("--base"): print("WHY q%d %.1f %.1f" % [Q, ms(), ms()]); get_tree().quit(); return
	var T := {"smaa off": [func(): v.screen_space_aa = 0, func(): v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA], "no upscale filter": [func(): v.scaling_3d_mode = 0, func(): v.scaling_3d_mode = 1],
		"FSR2": [func(): v.scaling_3d_mode = 2, func(): v.scaling_3d_mode = 1], "glow off": [func(): e.glow_enabled = false, func(): e.glow_enabled = true], "shadow off": [func(): sun.shadow_enabled = false, func(): sun.shadow_enabled = true], "scale .4": [func(): v.scaling_3d_scale = 0.4, func(): v.scaling_3d_scale = 0.74], "far 600": [func(): v.get_camera_3d().far = 600, func(): v.get_camera_3d().far = 5000],
		"no hud": [func(): _hud(false), func(): _hud(true)], "no world": [func(): m.world.visible = false, func(): m.world.visible = true], "cam mirror": [func(): Cabin.mirrors = false, func(): pass], "fxaa": [func(): v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA, func(): v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA], "lod 4": [func(): v.mesh_lod_threshold = 4.0, func(): v.mesh_lod_threshold = 2.0], "far 1000": [func(): v.get_camera_3d().far = 1000, func(): v.get_camera_3d().far = 5000], "no cars": [func(): m.race.visible = false, func(): m.race.visible = true], "no colour adjust": [func(): e.adjustment_enabled = false, func(): e.adjustment_enabled = true], "no sky": [func(): e.background_mode = Environment.BG_COLOR, func(): e.background_mode = Environment.BG_SKY], "3d off": [func(): v.disable_3d = true, func(): v.disable_3d = false], "no mirror": [func(): Rear.now.render_target_update_mode = 0, func(): pass], "fog off": [func(): e.fog_enabled = false; e.volumetric_fog_enabled = false, func(): e.fog_enabled = true]}
	var only := OS.get_cmdline_user_args(); only = only.slice(only.find("--") + 1) if only.has("--") else PackedStringArray()
	for k in T:   # off, on, off, on: the difference is trusted only if it repeats
		var df := []; var info := ""
		for z in 3: var on := ms(); T[k][0].call(); var of := ms(); info = dr(); T[k][1].call(); df.append(on - of)
		df.sort(); print("WHY %-18s saves %.1f  (%.1f to %.1f)  %s" % [k, df[1], df[0], df[2], info])
	get_tree().quit()
func _hud(on: bool) -> void:
	for h in m.find_children("*", "CanvasLayer", true, false): h.visible = on
