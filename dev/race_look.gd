extends Node
# A real race with the car in question: pictures from behind, beside the wheel, with nitro. Args: --go solo --auto. OUT= CAR= KIT= SKY=
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; Prefs.d.full = false; Prefs.d.view = 0; Prefs.d.quality = 1; Prefs.d.rivals = 3; Prefs.d.kind = 0; Prefs.d.sky = int(OS.get_environment("SKY")); var id := OS.get_environment("CAR")
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)   # it reads the settings again: ours come after
	Prefs.save_off = true; Prefs.d.car = id; Prefs.d.kind = 0; Prefs.d.rivals = 3; Prefs.d.quality = 1; Prefs.d.sky = int(OS.get_environment("SKY")); Prefs.d.trims = {}
	if OS.get_environment("KIT"): Prefs.d.trims = {id: {"kit": JSON.parse_string(OS.get_environment("KIT"))}}
	DisplayServer.window_set_size(Vector2i(1280, 720)); var t0 := Time.get_ticks_msec()
	while not m.race: await get_tree().process_frame
	var said := 0
	while m.race.clock < 6:
		await get_tree().process_frame
		if Time.get_ticks_msec() - said > 5000: said = Time.get_ticks_msec(); print("WAIT clock ", m.race.clock, " paused ", get_tree().paused, " fps ", Engine.get_frames_per_second())
	print("RACE up in ", Time.get_ticks_msec() - t0); var car: Car = m.race.racers.filter(func(x): return x.human)[0].car; for x in m.race.cams.values(): x.set_process(false)
	print("MINE ", car.id, " mouths ", car.body.get_meta("exhaust_tips"), " flames ", car.get_meta("fx").fire.get_child_count() + 1); var c := Camera3D.new(); add_child(c); c.fov = 45; car.nitro_on = true
	for i in 4:
		for k in 25: await get_tree().process_frame; car.nitro_on = true; c.current = i > 0; var b := car.global_transform; c.global_position = b * [Vector3.ZERO, Vector3(1.4, 0.9, car.size.z * 0.5 + 2.6), Vector3(3.2, 0.6, -1.6), Vector3(-2.4, 1.0, 4.6)][i]; c.look_at(b * [Vector3(0, 0.5, 0), Vector3(0, 0.4, car.size.z * 0.5), Vector3(0.6, 0.35, -0.8), Vector3(0, 0.5, 0)][i])
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/race_%s_%d.jpg" % [OS.get_environment("OUT"), id, i], 0.9); print("PIC ", i, " speed ", car.speed * 3.6)
	get_tree().quit()
