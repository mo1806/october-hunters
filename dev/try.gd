extends Node
# Candidate savings, measured one by one on the frozen race (each is undone before the next).
func ms(n := 45) -> float:
	for i in 8: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func say(t: String) -> void: print("%-34s %.1f ms  draws %d prims %.1fM" % [t, await ms(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.quality = 1; Prefs.d.view = 0; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m); DisplayServer.window_set_size(Vector2i(1920, 1080)); var v := get_viewport()
	while not m.race: await get_tree().process_frame
	while m.race.clock < 7: await get_tree().process_frame
	await say("racing"); get_tree().paused = true; await say("frozen")
	v.mesh_lod_threshold = 8; await say("lod 8"); v.mesh_lod_threshold = 2
	var env: Environment; var sun: DirectionalLight3D
	for n in m.world.get_children():
		if n is WorldEnvironment: env = n.environment
		if n is DirectionalLight3D: sun = n
	env.ssao_enabled = false; await say("no ssao"); sun.shadow_enabled = false; await say("+ no shadows"); sun.shadow_enabled = true; env.ssao_enabled = true
	env.fog_enabled = false; await say("no fog"); env.fog_enabled = true
	env.glow_enabled = false; await say("no glow"); env.glow_enabled = true
	var sets := {"labels": m.world.find_children("*", "Label3D", true, false), "multimeshes": m.world.find_children("*", "MultiMeshInstance3D", true, false), "meshes": m.world.find_children("*", "MeshInstance3D", true, false), "racers": m.race.racers.map(func(q): return q.car), "traffic": [m.race.traffic]}
	for k in sets:
		var on := []
		for n in sets[k]:
			if n.visible: on.append(n); n.visible = false
		await say("no " + k)
		for n in on: n.visible = true
	var c: Camera3D = v.get_camera_3d(); c.far = 700; await say("far 700"); c.far = 300; await say("far 300"); c.far = 5000
	get_tree().quit()
