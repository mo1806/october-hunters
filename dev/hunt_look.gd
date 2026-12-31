extends Node
# Pictures of the hunt into OUT. Args: cars | play | end [--phone]. One at a time: each needs the card.
const Hunt := preload("res://game/hunt.gd")
var m: Node
func pic(n: String) -> void:
	for i in 4:
		await get_tree().process_frame
		if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_webp("%s/%s%s.webp" % [OS.get_environment("OUT"), "phone_" if Prefs.phone_like() else "", n], true, 0.88); print("PIC ", n)
func start(turn: int) -> Race:
	Hunt.round_ = turn - 1; m._go("solo")
	while not m.race or m.race.state != "count": await get_tree().process_frame
	return m.race
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; get_tree().create_timer(110.0).timeout.connect(func(): print("LOOK out of time"); get_tree().quit()); var a := OS.get_cmdline_user_args()
	Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; Wallet.coins = 12500; Prefs.d.full = false; m = load("res://ui/main.tscn").instantiate(); add_child(m)
	for q in [["full", false], ["vsync", false], ["quality", 1], ["rivals", 4], ["traffic", 0], ["stage", 0], ["kind", 5], ["tips", 2], ["sky", 5], ["car", "carens"], ["name", "صقر 42"], ["view", 0]]: Prefs.d[q[0]] = q[1]
	DisplayServer.window_set_size(Vector2i(1600, 720) if Prefs.phone_like() else Vector2i(1600, 900))
	while not m.show_car: await get_tree().process_frame
	if a.has("cars"): await cars()
	elif a.has("end"): await end()
	else: await play()
	get_tree().quit()
func play() -> void:
	m._ready_to("solo"); await get_tree().create_timer(0.8).timeout; await pic("rules")
	var r := await start(1); await get_tree().create_timer(1.6).timeout; await pic("count_run")
	while r.clock < 10.2: await get_tree().process_frame
	var me: Racer = r.racers[0]; var cop: Racer = r.hunt.hunters()[0]
	for i in 170: var c := me.car; cop.s = me.s - 5.0; cop.car.put(r.lane.frame(me.s - 5.0, me.off + (2.6 if me.off < 0 else -2.6)), 14.0); c.put(r.lane.frame(me.s, me.off), 14.0); await get_tree().physics_frame
	await pic("almost"); while not me.cop: cop.car.put(r.lane.frame(me.s - 5.0, me.off + (2.6 if me.off < 0 else -2.6)), 14.0); await get_tree().physics_frame
	await get_tree().create_timer(0.7).timeout; await pic("now_police")
func end() -> void:
	var r := await start(2); while r.clock < 10.2: await get_tree().process_frame
	var me: Racer = r.racers[0]; var b: Racer = r.hunt.nearest(me, r.hunt.running())
	for i in 100: me.car.put(r.lane.frame(b.s - 6.0, b.off + (2.9 if b.off < 0 else -2.9)), b.car.speed); await get_tree().physics_frame
	await pic("catching"); var n := 0
	for q in r.hunt.running(): if n < 2: r.hunt._tell(q, me if n == 0 else b); n += 1
	for q in r.hunt.running(): q.car.put(r.lane.frame(r.FINISH - 5.0, q.off), 20.0)
	while m.page == null: await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout; await pic("result")
func cars() -> void:   # every car as police, twelve in a picture
	var r := await start(1); r.set_physics_process(false); r.views.visible = false; for q in r.racers: q.car.visible = false
	var ids: Array = Garage.SPECS.keys(); var cam := Camera3D.new(); add_child(cam); cam.fov = 50; var s := 7000.0
	for k in range(0, ids.size(), 12):
		var had := []
		for i in mini(12, ids.size() - k):
			var c := Car.make(ids[k + i], Garage.PAINTS[(k + i) % 5], 0.1); r.add_child(c); c.freeze = true; c.set_physics_process(false); c.put(r.lane.frame(s + (i / 4) * 7.5, [-4.6, -1.5, 1.6, 4.7][i % 4])); Cop.dress(c); had.append(c)
		var f: Transform3D = r.lane.frame(s - 5.5, -7.0); cam.look_at_from_position(f.origin + Vector3.UP * 5.6, r.lane.at(s + 7.0, 0.3) + Vector3.UP * 0.4); cam.make_current()
		await get_tree().create_timer(0.8).timeout; cam.make_current(); await pic("cars%d" % (k / 12)); print(ids.slice(k, k + 12))
		for c in had: c.queue_free()
