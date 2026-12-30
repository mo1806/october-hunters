extends Node3D
# The black window film: a bright pink ball fills the cabin of every car, and no pink may show from outside; from the driver's eyes the road must stay clear.
# dev/gd.sh 300 LOG res://dev/film_look.tscn -- [ids…]   Pictures go to $OUT: per car 3 sides with film, 1 without, 1 from inside with film
var bad := 0
func wait(n: int) -> void:
	for i in n: await get_tree().process_frame; if i > n - 4 and not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func shot() -> Image:
	await wait(6); var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(384, 240, Image.INTERPOLATE_LANCZOS); return im
func pink(im: Image) -> int:
	var n := 0
	for y in im.get_height(): for x in im.get_width(): var c := im.get_pixel(x, y); if c.r > c.g + 0.12 and c.b > c.g + 0.12: n += 1
	return n
func light(im: Image) -> float:
	var s := 0.0
	for y in range(40, 110): for x in range(120, 264): s += im.get_pixel(x, y).get_luminance()
	return s / (70 * 144)
func _ready() -> void:
	Prefs.save_off = true; var ids := Array(OS.get_cmdline_user_args()).filter(func(a): return Garage.SPECS.has(a)); var few := ids.size() > 0
	if not few: ids = Garage.SPECS.keys()
	var e := WorldEnvironment.new(); e.environment = Environment.new(); var v := e.environment; v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.42, 0.46, 0.50); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color.WHITE; v.ambient_light_energy = 0.7; add_child(e)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 25, 0); sun.light_energy = 1.4; add_child(sun)
	var cam := Camera3D.new(); cam.near = 0.05; add_child(cam); cam.make_current(); DisplayServer.window_set_size(Vector2i(768, 480)); await wait(5); var sheet: Image; var k := 0; var no := 0
	for i in ids.size():
		var id: String = ids[i]
		if k == 0: sheet = Image.create(1920, 1440, false, Image.FORMAT_RGB8)
		var seen := []; var road := []
		for film in [2, 0]:
			var c := Car.make(id, Color(0.75, 0.76, 0.78), 0.0); add_child(c); c.freeze = true; c.set_physics_process(false); var t := Garage.trim({"kit": {"glass": film, "logo": 2, "logo_size": 8}} if film else {}); c.suit(t); c.crew("sport", "")
			var z := c.size; var s := Car.seat_of(c.body, id); var ball := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.9, 0.34, 0.9); ball.mesh = b; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1, 0, 1); ball.material_override = m; ball.position = Vector3(0, s.y + 0.52, s.z + 0.1); c.body.add_child(ball)
			cam.fov = 32; var n := 0
			for q: Vector3 in [Vector3(3.6, 1.0, -5.2), Vector3(6.0, 0.7, 0.3), Vector3(-2.6, 1.0, 5.6)]:
				cam.look_at_from_position(q + Vector3(0, z.y * 0.5, 0), Vector3(0, z.y * 0.55, 0)); var im: Image = await shot(); n += pink(im)
				if film or q.z < -1.0: sheet.blit_rect(im, Rect2i(0, 0, 384, 240), Vector2i((3 if not film else 0 if q.z < -1.0 else 1 if q.z < 1.0 else 2) * 384, k * 240))
			seen.append(n); ball.hide(); cam.fov = 70; var at := Vector3(-s.x, s.y + 0.68, s.z + 0.06)
			if c.pilot: c.pilot.hide()
			cam.look_at_from_position(at, at + Vector3(0, -0.05, -1)); var inn: Image = await shot(); road.append(light(inn))
			if film: sheet.blit_rect(inn, Rect2i(0, 0, 384, 240), Vector2i(4 * 384, k * 240))
			c.queue_free(); await wait(2)
		var good: bool = seen[0] <= 6 and seen[1] > 0 and road[0] > road[1] - 0.01   # up to 6 points of 276000: seams between body and glass
		if not good: bad += 1
		print("%s %-10s pink with film %d, without %d; light from inside %.3f / %.3f; sheet %d row %d" % ["ok " if good else "BAD", id, seen[0], seen[1], road[0], road[1], no, k]); k += 1
		if k == 6 or i == ids.size() - 1: sheet.save_jpg("%s/film_%s%d.jpg" % [OS.get_environment("OUT"), "few" if few else "", no], 0.9); no += 1; k = 0
	print("DONE bad=%d" % bad); get_tree().quit()
