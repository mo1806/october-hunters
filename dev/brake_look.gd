extends Node3D
# The tail of every car with the brakes off (left) and on (right), as sheets of 12. Pictures go to $OUT. dev/gd.sh 100 LOG res://dev/brake_look.tscn -- [--night] [ids…]
func wait(n: int) -> void:
	for i in n: await get_tree().process_frame; if i > n - 4 and not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func _ready() -> void:
	Prefs.save_off = true; var arg := Array(OS.get_cmdline_user_args()); var ids := arg.filter(func(a): return Garage.SPECS.has(a)); var few := ids.size() > 0; var night: bool = "--night" in arg
	if ids.is_empty(): ids = Garage.SPECS.keys()
	var e := WorldEnvironment.new(); e.environment = Environment.new(); var v := e.environment; v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.03, 0.035, 0.05) if night else Color(0.32, 0.36, 0.42); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color.WHITE; v.ambient_light_energy = 0.12 if night else 0.7; v.glow_enabled = true; v.tonemap_mode = Environment.TONE_MAPPER_AGX; add_child(e)
	if not night: var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 25, 0); sun.light_energy = 1.4; add_child(sun)
	var cam := Camera3D.new(); cam.fov = 26; add_child(cam); cam.make_current(); DisplayServer.window_set_size(Vector2i(640, 400)); await wait(5); var sheet: Image; var k := 0; var no := 0
	for i in ids.size():
		var id: String = ids[i]; var mo := Car.model(id, Color(0.75, 0.76, 0.78), 0.03); add_child(mo.node); var z: Vector3 = mo.node.get_meta("size"); var c := Vector3(0, z.y * 0.52, z.z * 0.5); var glow := preload("res://visual/lamps.gd").brake(id, z); mo.node.add_child(glow)
		if night: mo.node.add_child(preload("res://visual/lamps.gd").beam(id, z))
		cam.look_at_from_position(c + Vector3(0.7, 0.55, 4.6), c)
		if k == 0: sheet = Image.create(1920, 1200, false, Image.FORMAT_RGB8)
		for on in 2:   # as in a race: the lamps of the model and the glow over them
			for l in mo.brake: l.set_shader_parameter("light", 2.8 if on else 0.12)
			glow.visible = on == 1; await wait(6); var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(480, 300, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(0, 0, 480, 300), Vector2i((k % 2) * 960 + on * 480, k / 2 * 300))
		print("CAR ", no, ".", k, " ", id, " lamps ", mo.brake.size()); k += 1; mo.node.queue_free()
		if k == 8 or i == ids.size() - 1: sheet.save_jpg("%s/brake_%s%d.jpg" % [OS.get_environment("OUT"), "few" if few else "", no], 0.92); no += 1; k = 0
	print("DONE"); get_tree().quit()
