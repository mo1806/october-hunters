extends Node
# Films the small moving pictures of the menu tiles. Opens a window, never while the user plays.
# dev/godot_nvk.sh --fixed-fps 60 res://dev/tile_film.tscn -- [names]   (none = all). Writes assets/ui/menu/NAME.webp and NAME_s.webp, then run --import.
const CELL := Vector2i(480, 224)
const N := 16
const MIX := 4                    # the last pictures melt into the first ones, so the loop has no jump
var m: Node; var eye: Camera3D; var hold := Callable()
func _process(_d: float) -> void:
	if hold.is_valid(): hold.call()
func wait(n: int) -> void: for i in n: await get_tree().process_frame
func film(n: String, step := 6, each := Callable()) -> void:
	var f: Array[Image] = []
	for i in N + MIX:
		if each.is_valid(): each.call(i)
		await wait(step); await RenderingServer.frame_post_draw
		var p := get_viewport().get_texture().get_image(); p.convert(Image.FORMAT_RGBA8); p.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS); f.append(p)
	for i in MIX:
		var a := f[i].get_data(); var b := f[N + i].get_data(); var t := (i + 1.0) / (MIX + 1.0)
		for j in a.size(): a[j] = int(lerpf(b[j], a[j], t))
		f[i] = Image.create_from_data(CELL.x, CELL.y, false, Image.FORMAT_RGBA8, a)
	var s := Image.create(CELL.x * 4, CELL.y * 4, false, Image.FORMAT_RGBA8)
	for i in N: s.blit_rect(f[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 4, i / 4) * CELL)
	s.convert(Image.FORMAT_RGB8); s.save_webp("res://assets/ui/menu/%s.webp" % n, true, 0.80); s.resize(CELL.x * 2, CELL.y * 2, Image.INTERPOLATE_LANCZOS); s.save_webp("res://assets/ui/menu/%s_s.webp" % n, true, 0.78); print("FILMED ", n)
func bare() -> void:
	if m.race:
		for h in m.race.huds.values(): h.modulate.a = 0.0
	m.ui.visible = false
func drive(f: Callable, secs: float, view: Array = []) -> void:   # view: from the car (right, up, forward), looks at, angle
	f.call()
	while not m.race: await get_tree().process_frame
	while m.race.clock < secs: await get_tree().process_frame
	bare()
	if not view.is_empty():
		eye.make_current()
		hold = func():
			if not m.race: return
			var c: Node3D = m.race.racers[0].car; var b := c.global_transform; var z := -b.basis.z; z.y = 0; z = z.normalized(); var x := z.cross(Vector3.UP)
			eye.global_position = b.origin + x * view[0].x + Vector3.UP * view[0].y + z * view[0].z; eye.look_at(b.origin + x * view[1].x + Vector3.UP * view[1].y + z * view[1].z); eye.fov = view[2]; eye.make_current()
func over() -> void: hold = Callable(); m._end_race(); await wait(5); await m._travel(0); m._menu(); await wait(20)
func still(from: Vector3, to: Vector3, fov: float, round_ := 0.35) -> Callable:   # walks slowly round the car on show
	return func(i: int): var t: Transform3D = m.show_car.global_transform; m.cam.global_position = t * from.rotated(Vector3.UP, sin(TAU * i / N) * round_); m.cam.look_at(t * to); m.cam.fov = fov
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; process_priority = 1000; seed(7); OS.set_environment("OH_CHECK", "1"); var a := OS.get_cmdline_user_args(); var want := func(n: String) -> bool: return a.is_empty() or a.has(n)
	Prefs.read(); Prefs.save_off = true; m = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.merge({"full": false, "vsync": false, "quality": 2, "car": "carens", "sky": 5, "kind": 0, "stage": 0, "rivals": 5, "traffic": 1, "mate": true, "mirror": false, "cinema": false, "tips": 1, "view": 0, "res": 0}, true)
	Wallet.owned = Garage.SPECS.keys(); Wallet.loaded = true; get_window().size = CELL * 2; eye = Camera3D.new(); eye.far = 5000; eye.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(eye)
	while not m.show_car: await get_tree().process_frame
	get_window().size = CELL * 2; await wait(30)
	if want.call("solo"): await drive(m._go.bind("solo", true), 14.0); await film("solo"); await over()
	if want.call("friends"): await drive(m._go.bind("solo", true), 7.0, [Vector3(-3.2, 1.5, 8.5), Vector3(0.4, 0.7, -3.0), 48.0]); await film("friends"); await over()
	if want.call("split"): await drive(m._go.bind("split", true), 12.0); await film("split"); await over()
	if want.call("crew"): await drive(m._go.bind("crew", true), 10.0, [Vector3(4.6, 1.5, 2.6), Vector3(0.2, 0.9, -0.4), 46.0]); await film("crew", 6, func(i: int):
		if i % 8 == 1: var r: Racer = m.race.racers[0]; r.item = "melon"; r.left = 3; r.wait = 0.0; m.race.items.throw(r, 1.0, m.race.racers[0].car.global_basis * Vector3(0.8, 0.1, -0.6))); await over()
	if want.call("club"): Prefs.d.sky = 0; Prefs.d.roam_at = 2; await drive(m.club.launch.bind(false, true), 12.0, [Vector3(-7.5, 5.2, -13.0), Vector3(2.0, 0.6, 16.0), 55.0]); await film("club"); await over()
	if want.call("career"): Prefs.d.sky = 1; await drive(m.club.launch.bind(true, true), 9.0, [Vector3(-2.6, 0.8, 6.8), Vector3(0.3, 0.7, -2.0), 46.0]); await film("career"); await over()
	Prefs.d.sky = 5
	if want.call("garage"):
		var cars := ["carens", "evo9", "e36", "golfr32" if Garage.SPECS.has("golfr32") else "corolla22"]; m._garage(m._menu); bare(); await wait(30); var go := still(Vector3(-4.6, 1.3, 5.0), Vector3(0, 0.55, 0), 36.0, 0.25); hold = Callable()
		await film("garage", 6, func(i: int):
			if i % 4 == 0: Prefs.d.car = cars[(i / 4) % 4]; Prefs.d.paint = [1, 3, 4, 2][(i / 4) % 4]; m._preview("", true)
			go.call(i)); Prefs.d.car = "carens"
	if want.call("tune"): m.club.tune(); bare(); await wait(60); await film("tune", 6, func(i: int): if i % 2 == 0: Prefs.d.paint = (i / 2) % 8; m._preview("", true))
	if want.call("service"): m.club.service("evo9"); bare(); await wait(40); var kit: Node = m.show_car.get_node("Service"); await film("service", 8, func(i: int): if i in [1, 10]: kit.toggle(0); kit.toggle(1))
	m._menu(); await m.club.home()
	if want.call("meet"): m.club.meet(); bare(); await wait(60); var p: Vector3 = m.cam.global_position; hold = Callable(); await film("meet", 6, func(i: int): m.cam.global_position = p + m.cam.global_basis.x * sin(TAU * i / N) * 1.2); m.club.close_meet()
	if want.call("visits"): bare(); await film("visits", 6, func(i: int): if i % 4 == 0: m.club.visit((i / 4) % 4); m.ui.visible = false)
	print("DONE"); get_tree().quit()
