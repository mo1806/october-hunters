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
	var T := {}; var g := {}
	for c: GeometryInstance3D in m.world.find_children("*", "GeometryInstance3D", true, false):
		if not c.visible: continue
		var k := "label" if c is Label3D else ""; var mesh: Mesh = c.mesh if c is MeshInstance3D else c.multimesh.mesh if c is MultiMeshInstance3D and c.multimesh else null
		if mesh and mesh.get_surface_count():
			var a: Material = c.material_override if c.material_override else c.get_active_material(0) if c is MeshInstance3D and c.get_active_material(0) else mesh.surface_get_material(0); k = ("MM " if c is MultiMeshInstance3D else "M ") + (a.shader.resource_path.get_file() if a is ShaderMaterial else "std tr%d cull%d %s" % [a.transparency, a.cull_mode, a.albedo_texture.resource_path.get_file().left(22) if a.albedo_texture else "flat"] if a is BaseMaterial3D else "none")
		if not g.has(k): g[k] = []
		g[k].append(c)
	for k in g: T["%s x%d" % [k, g[k].size()]] = [func(): g[k].map(func(c): c.visible = false), func(): g[k].map(func(c): c.visible = true)]
	T["sky"] = [func(): e.background_mode = Environment.BG_COLOR, func(): e.background_mode = Environment.BG_SKY]
	T["particles"] = [func(): m.find_children("*", "GPUParticles3D", true, false).map(func(p): p.visible = false), func(): m.find_children("*", "GPUParticles3D", true, false).map(func(p): p.visible = true)]
	T["people"] = [func(): m.find_children("*", "Skeleton3D", true, false).map(func(p): p.visible = false), func(): m.find_children("*", "Skeleton3D", true, false).map(func(p): p.visible = true)]
	var out := []
	for k in T:
		var on := ms(5); T[k][0].call(); var of := ms(5); var d0 := dr(); T[k][1].call(); out.append([on - of, k, d0])
	out.sort_custom(func(a, b): return a[0] > b[0])
	for q in out.slice(0, 26): print("WHY %.2f  %s   %s" % q)
	get_tree().quit()
func _hud(on: bool) -> void:
	for h in m.find_children("*", "CanvasLayer", true, false): h.visible = on
