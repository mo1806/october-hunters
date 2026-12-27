extends Node
# What costs time while racing: freezes the race, then turns things off one by one.
var vp: RID
func ms(n := 22) -> Array:
	for i in 8: await get_tree().process_frame
	var a := Time.get_ticks_usec(); var c := 0.0; var g := 0.0
	for i in n: await get_tree().process_frame; c += RenderingServer.viewport_get_measured_render_time_cpu(vp); g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	return [(Time.get_ticks_usec() - a) / 1000.0 / n, c / n, g / n]
func say(t: String, a: Array) -> void: print("%-26s frame %.1f  render cpu %.1f  gpu %.1f  draws %d" % [t, a[0], a[1], a[2], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.d.full = false; Prefs.d.vsync = false; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080)); vp = get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	say("racing", await ms()); get_tree().paused = true; say("frozen", await ms()); var r: Race = m.race; var w: Node3D = m.world
	for t in [["hud off", r.huds.values()], ["racers off", r.racers.map(func(q): return q.car)], ["traffic off", [r.traffic]], ["boxes off", [r.items]]]:
		for n in t[1]: n.visible = false
		say(t[0], await ms())
		for n in t[1]: n.visible = true
	var e: Environment; var sun: DirectionalLight3D
	for n in w.get_children():
		if n is WorldEnvironment: e = n.environment
		if n is DirectionalLight3D: sun = n
	for p in ["sdfgi_enabled", "ssr_enabled", "ssao_enabled", "glow_enabled", "fog_enabled"]: e.set(p, false); say(p + " off", await ms()); e.set(p, true)
	sun.shadow_enabled = false; say("shadows off", await ms()); sun.shadow_enabled = true
	get_viewport().scaling_3d_scale = 0.5; say("half size", await ms()); get_viewport().scaling_3d_scale = 0.67
	for t in ["MultiMeshInstance3D", "Label3D", "MeshInstance3D"]:
		var a := w.find_children("*", t, false, false); var on := []
		for n in a:
			if n.visible: on.append(n); n.visible = false
		say("%s x%d off" % [t, on.size()], await ms())
		for n in on: n.visible = true
	get_tree().quit()
