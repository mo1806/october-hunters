extends Node
# Compare identical settings in the mobile renderer. Run with -- --phone --sample before|after.
# With --fixed-fps 60 and --phone --drive, simulate a fixed number of physics ticks
# uncapped. Wall time measures throughput, not the phone's displayed frame rate.
func sample(label: String, count := 300, warm_frames := 60) -> void:
	for i in warm_frames: await get_tree().process_frame
	var times := PackedFloat64Array()
	var physics := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	var prev := start
	for i in count:
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		if label == "menu" and i % 30 == 0: get_child(0)._input(InputEventScreenDrag.new())
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - prev) / 1000.0)
		if now - prev > 40000:
			var w: Node = get_child(0).world
			print("STALL %s frame %d %.0f ms, physics %.1f ms, road piece in the making %s, nodes waiting %d, pieces %s, going %d, nodes %d, pipelines %s" % [label, i, (now - prev) / 1000.0, physics[-1], w.making != null, w.adding.size(), w.pieces.keys(), w.going.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION].map(func(q): return int(Performance.get_monitor(q)))])
		prev = now
	if label in ["race", "night"]:
		var traffic: Traffic = get_child(0).race.traffic
		var current := [0,0,0]
		var simplified := 0
		for car in traffic.cars:
			if car.lane_only: simplified += 1
			if car.live: current[mini(car.stream, 2)] += 1
		print("LANES ", label, " race/opposite/service=", current, " reserved=", traffic.reserved.size(), " simplified=", simplified)
	times.sort()
	physics.sort()
	var middle := count / 2 - 1
	var slow := ceili(count * 0.99) - 1
	print("Physics median/P99 %.3f / %.3f ms, >25 ms %d, >40 ms %d" % [physics[middle], physics[slow], count - times.bsearch(25.0, false), count - times.bsearch(40.0, false)])
	print("SAMPLE %s fps %.2f p50 %.2f p99 %.2f max %.2f ms scale %.3f draws %d staticMB %.1f videoMB %.1f" % [label, count * 1e6 / (prev - start), times[middle], times[slow], times[-1], get_viewport().scaling_3d_scale, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), OS.get_static_memory_usage()/1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
func capture(path: String) -> void:
	# A hidden window may never emit frame_post_draw. Keep the benchmark running.
	var drawn := [false]
	var mark := func(): drawn[0] = true
	RenderingServer.frame_post_draw.connect(mark, CONNECT_ONE_SHOT)
	for i in 120:
		await get_tree().process_frame
		if drawn[0]:
			get_viewport().get_texture().get_image().save_png(path)
			return
	RenderingServer.frame_post_draw.disconnect(mark)
	push_warning("Skipped capture without a rendered frame " + path)

func _ready() -> void:
	seed(7)
	Prefs.save_off = true
	Wallet.loaded = true
	var a := OS.get_cmdline_user_args()
	var tag := a[a.find("--sample") + 1].get_file() if a.has("--sample") else "sample"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/check"))
	var m: Node = load("res://ui/main.tscn").instantiate()
	add_child(m)
	Prefs.d.merge({"full":false,"vsync":false,"quality":1,"rivals":5,"traffic":2,"steady":false,"stage":0,"kind":0,"sky":0,"car":"evo9","sharp":0},true)
	DisplayServer.window_set_size(Vector2i(1600,720))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	while not m.show_car: await get_tree().process_frame
	print("MENU ready ", Time.get_ticks_msec())
	var drive := a.has("--drive")
	if not drive:
		await sample("menu")
		m._moving().set_shader_parameter("held", 2.0)
		m.spin = 0.0
		m.eye[2] = 0.0
		if not a.has("--no-capture"): await capture("res://build/check/" + tag + ".png")
		m._garage(m._menu)
		await sample("garage")
		m.spin = 0.0
		m.eye[2] = 0.0
		if not a.has("--no-capture"): await capture("res://build/check/" + tag + "-garage.png")
		m._menu()
	seed(317)
	m._go("solo",true)
	while not m.race or m.race.clock < 7: await get_tree().process_frame
	print("TRAFFIC ", m.race.traffic.cars.size(), " pieces ", m.world.pieces.keys(), " going ", m.world.going.size())
	if drive: Engine.max_fps = 0
	if a.has("--visibility-check"):
		# Same paused scene and camera, alternating the viewport feature.
		get_tree().paused = true
		var previous := get_viewport().use_occlusion_culling
		for on in [false, true, true, false]:
			get_viewport().use_occlusion_culling = on
			# A paused or obscured window can skip redraws. Force identical GPU work.
			for frame in 10:
				RenderingServer.force_draw(false)
				RenderingServer.force_sync()
			var t := Time.get_ticks_usec()
			for frame in 60:
				RenderingServer.force_draw(false)
				RenderingServer.force_sync()
			print("CULL ", on, " ms=", (Time.get_ticks_usec() - t) / 60000.0, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_viewport().use_occlusion_culling = previous
		get_tree().paused = false
		m._end_race()
		for i in 3: await get_tree().process_frame
		get_tree().quit()
		return
	var count := 900 if drive else 300
	await sample("race", count)
	Weather.apply(m.world, 1)
	await sample("night", count)
	if a.has("--weather-check"):
		for sky in [3, 4, 0, 1]:
			var before := Time.get_ticks_usec()
			var draws := Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
			Weather.apply(m.world, sky)
			var setup := Time.get_ticks_usec() - before
			await sample("weather%d" % sky, 180, 0)
			print("WEATHER ", sky, " setup_us=", setup, " draw_compiles=", Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) - draws)
	m._end_race()
	for i in 3: await get_tree().process_frame
	get_tree().quit()
