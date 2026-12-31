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
		await wait(step)
		if DisplayServer.window_can_draw(): await RenderingServer.frame_post_draw
		else: RenderingServer.force_draw(false)   # the window is covered
		var p := get_viewport().get_texture().get_image(); p.convert(Image.FORMAT_RGBA8); p.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS); f.append(p)
	for i in MIX:
		var a := f[i].get_data(); var b := f[N + i].get_data(); var t := (i + 1.0) / (MIX + 1.0)
		for j in a.size(): a[j] = int(lerpf(b[j], a[j], t))
		f[i] = Image.create_from_data(CELL.x, CELL.y, false, Image.FORMAT_RGBA8, a)
	var s := Image.create(CELL.x * 4, CELL.y * 4, false, Image.FORMAT_RGBA8)
	for i in N: s.blit_rect(f[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 4, i / 4) * CELL)
	s.convert(Image.FORMAT_RGB8); s.save_webp("res://assets/ui/menu/%s.webp" % n, true, 0.80); s.resize(CELL.x * 2, CELL.y * 2, Image.INTERPOLATE_LANCZOS); s.save_webp("res://assets/ui/menu/%s_s.webp" % n, true, 0.78); print("FILMED ", n)
func n_throws(a: PackedStringArray) -> bool: return a.has("crew")   # no boxes and shields in the other films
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
func pack(spots: Array, speed := 27.0) -> void:   # the others close by: [metres ahead, metres to the side]
	var z: float = m.race.racers[0].s; var o: float = m.race.racers[0].off
	for i in mini(spots.size(), m.race.racers.size()): m.race.reset(m.race.racers[i]); m.race.racers[i].car.put(m.race.lane.frame(z + spots[i][0], o + spots[i][1] if i else o), speed)
	await wait(45)
func over() -> void: hold = Callable(); m._end_race(); await wait(5); await m._travel(0); m._menu(); await wait(20)
func still(from: Vector3, to: Vector3, fov: float, round_ := 0.35) -> Callable:   # walks slowly round the car on show
	return func(i: int): var t: Transform3D = m.show_car.global_transform; m.cam.global_position = t * from.rotated(Vector3.UP, sin(TAU * i / N) * round_); m.cam.look_at(t * to); m.cam.fov = fov
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; process_priority = 1000; seed(7); OS.set_environment("OH_CHECK", "1"); var a := OS.get_cmdline_user_args(); var want := func(n: String) -> bool: return a.is_empty() or a.has(n)
	Prefs.read(); Prefs.save_off = true; m = load("res://ui/main.tscn").instantiate(); add_child(m); Prefs.d.merge({"full": false, "vsync": false, "quality": 2, "car": "carens", "sky": 5, "kind": 0, "stage": 0, "rivals": 5, "traffic": 1, "mate": true, "mirror": false, "throws": n_throws(a), "cinema": false, "tips": 1, "view": 0, "res": 0}, true)
	Wallet.owned = Garage.SPECS.keys(); Wallet.loaded = true; get_window().size = CELL * 2; eye = Camera3D.new(); eye.far = 5000; eye.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(eye)
	while not m.show_car: await get_tree().process_frame
	print("READY ", Time.get_ticks_msec())
	get_window().size = CELL * 2; await wait(30)
	if want.call("solo"): await drive(m._go.bind("solo", true), 14.0, [Vector3(1.1, 1.9, -6.4), Vector3(0.0, 0.8, 9.0), 46.0]); await pack([[0, 0], [7, 3.0], [9, -3.2], [17, 0.6], [24, -3.0], [26, 3.0]]); await film("solo"); await over()
	if want.call("arcade"):   # low beside the tail, close traffic and nitro
		Prefs.d.car = "evo9"; Prefs.d.sky = 0; await drive(m._go.bind("solo", true), 9.0, [Vector3(2.7, 0.75, -4.6), Vector3(-0.4, 0.75, 4.0), 58.0]); await pack([[0, 0], [8, -3.0], [13, 2.8], [20, -0.4]], 36.0)
		var see := hold; hold = func(): see.call(); if m.race: m.race.racers[0].car.nitro = 1.0; m.race.racers[0].car.nitro_on = true
		await film("arcade"); Prefs.d.car = "carens"; Prefs.d.sky = 5; await over()
	if want.call("real"):   # from the driver's own seat
		Prefs.d.car = "e36"; Prefs.d.handling = 1; Prefs.d.view = 3; await drive(m._go.bind("solo", true), 9.0); await pack([[0, 0], [14, 0.4], [22, -3.0], [27, 3.0]]); await film("real"); Prefs.d.car = "carens"; Prefs.d.handling = 0; Prefs.d.view = 0; await over()
	if want.call("friends"): Prefs.d.traffic = 3; Prefs.d.car = "evo9"; await drive(m._go.bind("solo", true), 7.0, [Vector3(-2.0, 1.35, 8.2), Vector3(0.0, 0.75, -3.0), 40.0]); await pack([[0, 0], [-4.5, 3.1], [-5.5, -3.1], [-11, 0.8], [-14, 3.6], [-15, -3.4]]); await film("friends"); Prefs.d.traffic = 1; Prefs.d.car = "carens"; await over()
	if want.call("split"): await drive(m._go.bind("split", true), 12.0); await film("split"); await over()
	if want.call("crew"): Prefs.d.traffic = 3; await drive(m._go.bind("crew", true), 10.0, [Vector3(3.7, 1.45, 2.3), Vector3(0.3, 0.95, 0.0), 46.0]); await film("crew", 6, func(i: int):
		if i % 8 == 1: var r: Racer = m.race.racers[0]; r.item = "melon"; r.left = 3; r.wait = 0.0; m.race.items.throw(r, 1.0, m.race.racers[0].car.global_basis * Vector3(0.8, 0.1, -0.6))); Prefs.d.traffic = 1; await over()
	if want.call("chase"):   # the police right behind
		Prefs.d.kind = 3; Prefs.d.police = 3; Prefs.d.car = "e36"; await drive(m._go.bind("solo", true), 11.0, [Vector3(-1.4, 1.5, 7.8), Vector3(0.2, 0.7, -4.0), 46.0]); var see := hold; var cops: Array = m.race.racers.filter(func(r): return r.cop); print("COPS ", cops.size())
		for r in cops: m.race.reset(r); r.car.visible = true
		hold = func():
			see.call(); if not m.race: return
			var q: Racer = m.race.racers[0]; for n in cops.size(): cops[n].car.put(m.race.lane.frame(q.s - [6.5, 9.0, 14.0, 18.0][n % 4], q.off + [2.9, -2.9, 0.4, 3.2][n % 4]), q.car.speed)
		await wait(20); await film("chase"); Prefs.d.kind = 0; Prefs.d.car = "carens"; await over()
	if want.call("fare"): Prefs.d.kind = 4; await drive(m._go.bind("solo", true), 9.0, [Vector3(-4.4, 1.9, 6.2), Vector3(0.0, 1.0, 0.0), 46.0]); await film("fare"); Prefs.d.kind = 0; await over()
	if want.call("hunt"):   # somebody has just been turned into police and goes after the next
		Prefs.d.kind = 5; Prefs.d.rivals = 4; Prefs.d.sky = 1; Prefs.d.car = "corolla22"; Prefs.d.traffic = 3; await drive(m._go.bind("solo", true), 12.0, [Vector3(2.4, 2.2, -8.5), Vector3(0.0, 0.7, 6.0), 46.0]); await pack([[0, 0], [8, 2.6], [11, -2.8], [16, 0.4], [20, 3.0]]); await film("hunt"); Prefs.d.kind = 0; Prefs.d.sky = 5; Prefs.d.car = "carens"; Prefs.d.traffic = 1; Prefs.d.rivals = 5; await over()
	if want.call("roam"):
		Prefs.d.sky = 0; Prefs.d.roam_at = 2; await drive(m.club.launch.bind(false, true), 12.0, [Vector3(-3.6, 1.3, -5.6), Vector3(0.2, 0.8, 0.0), 48.0])
		for l in m.find_children("*", "CanvasLayer", true, false): l.visible = false
		await film("roam"); await over()
	if want.call("career"): Prefs.d.sky = 1; await drive(m.club.launch.bind(true, true), 9.0, [Vector3(1.1, 1.8, -6.2), Vector3(0.0, 0.8, 9.0), 46.0]); await pack([[0, 0], [7, 3.0], [15, 0.4]]); await film("career"); await over()
	Prefs.d.sky = 5
	if want.call("garage"):
		var cars := ["carens", "evo9", "e36", "golfr32" if Garage.SPECS.has("golfr32") else "corolla22"]; m._garage(m._menu); bare(); await wait(30); var go := still(Vector3(-4.6, 1.3, -5.0), Vector3(0, 0.55, 0), 30.0, 0.25); var at := [0]; hold = func(): if m.show_car: go.call(at[0])
		await film("garage", 6, func(i: int):
			if i % 4 == 0: Prefs.d.car = cars[(i / 4) % 4]; Prefs.d.paint = [1, 3, 4, 2][(i / 4) % 4]; m._preview("", true)
			at[0] = i); Prefs.d.car = "carens"; hold = Callable()
	m._menu(); await m.club.home()
	if want.call("meet"):   # friends beside their cars in front of the mall
		m._gather(); m.net.open(); await wait(3); m.net.people[1].merge({"car": "evo9", "paint": 4, "look": "hoodie"}, true)
		for q in [[2, "corolla22", 1, "hijab"], [3, "e36", 6, "tee"], [4, "golf4", 3, "sport"]]: m.net.people[q[0]] = {"name": "", "car": q[1], "paint": q[2], "trim": {}, "ride": 0, "look": q[3], "ok": true}
		m.net.meet = {"at": 0, "sky": 1}; m.Gather.set_out(m); while not m.race or not m.race.glass: await wait(1)
		var r = m.race; for p in [2, 3, 4]: if r.racers.size() < p: r.admit(p - 1, m.net.entry(p, r.guests()))
		await wait(20); bare(); r.set_process(false); r.set_physics_process(false); r.names(false); for x in r.get_children(): if x is Sprite3D: x.set_process(false); x.hide()
		var g: Transform3D = r.yard.global_transform; var at := [[-5.6, 0.0, 0.7], [-2.2, -1.2, 0.35], [2.0, -1.2, -0.35], [5.4, 0.0, -0.7]]
		for i in 4: r.racers[i].car.put(g * Transform3D(Basis(Vector3.UP, PI - at[i][2]), Vector3(at[i][0], 0.05, at[i][1] - 3.0))); r._get_out(r.racers[i]).stand(g * Vector3([-1.5, -0.4, 0.6, 1.6][i], 0.03, [1.4, 0.9, 0.9, 1.5][i]), g.basis.get_euler().y + [0.7, 0.15, -0.2, -0.7][i]); r.walkers[r.racers[i]].strike([2, 3, 1, 4][i]); if r.walkers[r.racers[i]].tag: r.walkers[r.racers[i]].tag.hide()
		r.eye.make_current(); r.eye.fov = 40; await wait(60); await film("meet", 6, func(i: int): r.eye.look_at_from_position(g * Vector3(sin(TAU * i / N) * 1.3, 1.7, 9.5), g * Vector3(0, 1.75, -2))); m._quit_race()
	if want.call("visits"): bare(); await film("visits", 6, func(i: int): if i % 4 == 0: m.club.visit((i / 4) % 4); m.ui.visible = false)
	print("DONE"); get_tree().quit()
