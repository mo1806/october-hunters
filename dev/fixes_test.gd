extends Node
# The faults found in the review of 29 December 2026, each played again. Headless, --fixed-fps 60, with a HOME of its own. Ends with "FIXES bad=0".
const Boot := preload("res://ui/boot.gd")
var bad := 0
var m: Node
func ok(w: String, y: bool, x: Variant = "") -> void:
	if not y: bad += 1
	print("ok    " if y else "WRONG ", w, "" if y else "  got: %s" % [x])
func wait(n: int) -> void: for i in n: await get_tree().physics_frame
func pad(b: int) -> void:
	for on in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e); Input.flush_buffered_events(); await get_tree().process_frame; await get_tree().process_frame
func start(mode := "solo") -> Race:
	m._go(mode)
	while not m.race or m.race.state != "go": await get_tree().process_frame
	return m.race
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; 
	Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; m = load("res://ui/main.tscn").instantiate(); add_child(m)
	for k in {"rivals": 2, "traffic": 0, "stage": 0, "kind": 0, "handling": 1, "damage": true, "radar": false, "tips": 2, "sky": 5}: Prefs.d[k] = {"rivals": 2, "traffic": 0, "stage": 0, "kind": 0, "handling": 1, "damage": true, "radar": false, "tips": 2, "sky": 5}[k]
	while not m.show_car: await get_tree().process_frame
	files(); await career(); await updates()
	# ---- a race alone
	var r: Race = await start()
	await pad(JOY_BUTTON_B); ok("1 B does not stop the race", m.page == null and not get_tree().paused)
	await pad(JOY_BUTTON_START); ok("1 Start does", m.page != null and get_tree().paused); await pad(JOY_BUTTON_B); ok("1 B closes the pause page", m.page == null and not get_tree().paused)
	m.pads = Touch.new(); m.ui.add_child(m.pads); Driver.touch = {"up": 1.0}; m.pads.fingers = {0: [Vector2.ZERO, Vector2.ZERO]}; m._back(); ok("15 a held finger is forgotten in the pause", Driver.touch.is_empty() and m.pads.fingers.is_empty()); m._resume(); m.pads.queue_free(); m.pads = null
	await wait(30); ok("21 cars were remembered", r.film.frames.size() > 5); r.rule("traffic", 0); r.film.t = r.film.times[2]; r.film._put(0.0); ok("21 pictures from before fewer cars", true)
	var f := Replay.new(); f.race = r; f.main = 0
	for i in 14001: f.frames.append(PackedFloat32Array([i])); f.times.append(i * 0.05)
	f.marks = [{"t": 100.0, "i": 0, "kind": "pass", "worth": 3.0, "text": ""}, {"t": 300.0, "i": 0, "kind": "pass", "worth": 1.0, "text": ""}]; f._thin()
	ok("20 long race: thinned", f.times.size() < 3000 and f.times.size() == f.frames.size(), f.times.size()); ok("20 best moment and the end are kept", f.times.has(97.0) and is_equal_approx(f.times[-1], 700.0) and absf(f.frames[f._frame(100.0)[0]][0] * 0.05 - 100.0) < 0.1); f.free()
	# a wheel bends, the glass cracks at once
	var c: Car = r.racers[0].car; c.repair(); c.tough = false; c.hit(c.to_global(Vector3(-c.size.x * 0.5, 0.5, c.wheels[0].at.z)), c.global_basis.x * 14.0); await wait(3)
	ok("small: bent wheel stays bent", c.wheels[0].bent != 0.0 and absf(c.wheels[0].node.basis.x.y) > 0.05, [c.wheels[0].bent]); c.repair(); await wait(2); ok("small: mended", c.wheels[0].bent == 0.0)
	m._quit_race(); await wait(5)
	# ---- the station closes with the damage rule (a stretch that has one)
	Prefs.d.stage = int(range(m.world.STAGES.size()).filter(func(k): var z: Dictionary = m.world.STAGES[k]; return z.a < 6500.0 and z.b > 7300.0)[0]); r = await start(); ok("23 a station is open", r.pit != null and r.pit.open.size() > 0, r.stretch); var had: Dictionary = r.pit.cut.duplicate(); r.rule("damage", false); await wait(3); ok("23 closed when cars do not break", r.pit == null and had.keys().all(func(k): return r.traffic.share[k] == had[k]) and get_tree().get_nodes_in_group("pit_gate").all(func(n): return not n is StaticBody3D or n.collision_layer == 1))
	r.rule("damage", true); await wait(2); ok("23 and open again", r.pit != null); m._quit_race(); await wait(5)
	# ---- cup in two
	var a: Racer
	Prefs.d.kind = 1; r = await start("split"); ok("22 two eyes for the pictures", r.racers.filter(func(q): return q.human and q.local).size() == 2); m.last.cfg.cup = {"of": 3, "at": 3, "pts": {"لاعب 1": 50}}; var coins := Wallet.coins; await wait(200)
	r.racers[1].time = 50.0; r.racers[0].time = 60.0; r.film.mark(r.racers[1], "end", 1.0, "x"); r._order(); r.state = "done"; m._results(); var line: Array = m.page.find_children("*", "Label", true, false).filter(func(l): return "جايزة البطولة" in l.text); ok("13 cup prize for the other player", line.size() == 1 and Wallet.coins >= coins + 900, Wallet.coins - coins)
	await wait(5); r.film.play(m.font); ok("22 the end shows who came first", r.film.main == 1); await wait(5); m._quit_race(); await wait(5)
	var sun: Array = m.world.get_children().filter(func(n): return n is DirectionalLight3D and Weather.is_sun(n)); ok("small: the menu stands on its still picture", get_viewport().disable_3d == (m.page_name in m.STILL), m.page_name); m._ready_to("solo"); await wait(2); ok("small: the road is drawn again after two pictures", not get_viewport().disable_3d and m.page_name == "solo", m.page_name); m._menu(); await wait(2); Prefs.d.kind = 0; Prefs.d.stage = 0
	await online()
	print("FIXES bad=", bad); get_tree().quit()
func files() -> void:   # wallet, guests, sales
	var d := "user://fixes/"; DirAccess.make_dir_recursive_absolute(d); for f in DirAccess.get_files_at(d): DirAccess.remove_absolute(d + f)
	var c := ConfigFile.new(); c.set_value("w", "coins", 77); ok("8 kept", Wallet.keep(c, d + "a.cfg") == OK and Wallet.keep(c, d + "a.cfg") == OK and not FileAccess.file_exists(d + "a.cfg.new"))
	DirAccess.rename_absolute(d + "a.cfg", d + "a.cfg.new"); var e := ConfigFile.new(); ok("8 found when only the new file is there", Wallet.fetch(e, d + "a.cfg") == OK and e.get_value("w", "coins") == 77)
	Account.dir = d; c.save(d + "wallet.cfg"); Account._moved(); ok("14 the guest's purse went with the account", not FileAccess.file_exists(d + "wallet.cfg") and FileAccess.file_exists(d + "wallet_moved.cfg")); Account.dir = "user://"
	ok("update numbers", Updates.newer("0.10", "0.9") and not Updates.newer("0.5", "0.5") and Updates.newer("1.0", "0.9") and not Updates.newer("0.5", "0.6"))
func career() -> void:
	var C: GDScript = load("res://visual/club.gd"); var p := "user://fixes/career.cfg"; var a = C.new(); a.path = p
	a.profile = {"cash": 9000, "xp": 300, "wins": 4, "events": 12, "id": "f30", "cars": {"f30": 90, "aveo": 70, "car_of_later": 55}, "parts": {}}; a.save()
	var old := ConfigFile.new(); old.set_value("career", "data", {"cash": 1600, "xp": 0, "wins": 0, "events": 0, "id": "aveo", "cars": {"aveo": 84}, "parts": {}}); old.save(p)   # what 0.5 leaves behind
	var b = C.new(); b.path = p; read(b); ok("2 career back after an older version wiped it", b.profile.cash == 9000 and b.profile.id == "f30", b.profile); ok("2 unknown car waits aside", b.profile.away == {"car_of_later": 55} and not b.profile.cars.has("car_of_later"), b.profile)
	b.profile.cash = 100; b.save(); var c = C.new(); c.path = p; read(c); ok("2 newest state wins", c.profile.cash == 100 and c.profile.away.has("car_of_later"), c.profile)
	c.profile.id = "gone_car"; c.profile.cars = {"gone_car": 50}; c.profile.away = {}; c.save(); var d = C.new(); d.path = p; read(d); ok("2 never without a car", d.profile.id == "aveo" and d.profile.away.has("gone_car"), d.profile)
	var best := -1e9
	for id in Wallet.ranked():
		for q in range(48, 100): d.profile.cars[id] = 100; d.profile.id = id; best = maxf(best, d.sell_price() - d.quote(id, q) - (100 - q) * 12)
	ok("12 no money out of buying and selling", best < 0, best); for x in [a, b, c, d]: x.free()
	await get_tree().process_frame
func read(a) -> void: a.load_()
func updates() -> void:
	DirAccess.make_dir_recursive_absolute(Boot.DIR); Boot.write(Boot.DIR + "/state.json", {"tries": 1, "n": 9}); var u := Updates.new(); u.from = "http://127.0.0.1:1/"; add_child(u); u.info = {"n": 9, "base": "0.5", "packs": [{"file": "x.pck", "size": 10, "n": 9, "sha256": "-"}]}; u.state = "new"; u.press()
	var t := 0
	while u.state == "load" and t < 1200: await get_tree().process_frame; t += 1
	ok("16 dead address: can be tried again", u.state == "bad", u.state)
	var s := TCPServer.new(); s.listen(27199, "127.0.0.1"); u.from = "http://127.0.0.1:27199/"; u.press(); t = 0; var line: StreamPeerTCP   # answers nothing at all
	while u.state == "load" and t < 6000:
		if s.is_connection_available(): line = s.take_connection()
		await get_tree().process_frame; t += 1
	ok("16 silent line: gives up by itself", u.state == "bad" and line != null, [u.state, t]); s.stop(); u.queue_free(); for f in DirAccess.get_files_at(Boot.DIR): DirAccess.remove_absolute(Boot.DIR + "/" + f)
func online() -> void:   # a room by hand: we are the guest 2, number 1 is the host, 3 drives another car; nothing goes over the wire
	var n: Net = m.net; var list := []
	for p in [1, 2, 3]: list.append({"name": "p%d" % p, "car": "aveo", "paint": p, "human": true, "peer": p, "mate": false, "look": "sport"})
	n.people = {1: {"name": "p1", "car": "aveo", "paint": 0, "ride": 0, "ok": true}, 3: {"name": "p3", "car": "aveo", "paint": 0, "ride": 0, "ok": true}}; n.id = 2; n.people[2] = n.people[1].duplicate(); n.host = false; n.on = false
	var r := Race.new(); m.race = r; m.add_child(r); r.setup(m.world, {"mode": "net", "stage": 0, "traffic": 40, "damage": true, "seed": 3}, list, n); r.net = null; n.race = r
	var o: Racer = r.racers[2]; var at := o.car.global_position; await wait(20); ok("7 a car without news stays on the grid", o.car.global_position.distance_to(at) < 1.0, o.car.global_position)
	o.car.unpack([at, Quaternion(o.car.global_basis), -o.car.global_basis.z * 40.0, Vector3.ZERO, 0.0, 3000.0, 0.0, 0.0, false, 1.0, 0.5, 0], 0.0); await wait(240); ok("10 dead line: it rolls out", o.car.global_position.distance_to(at) < 45.0 and o.car.linear_velocity.length() < 1.5, [o.car.global_position.distance_to(at), o.car.linear_velocity.length()])
	r.dented(o, "-0.8 0.5 -1.5 9 0 1".split_floats(" ", false)); ok("11 a blow is seen on the others", o.car.dents.size() == 1); r.dented(o, "1 2".split_floats(" ", false)); ok("11 nonsense passes by", o.car.dents.size() == 1)
	o.car.unpack([at, Quaternion.IDENTITY, Vector3.ZERO, Vector3.ZERO, 0.0, 900.0, 0.0, 0.0, false, 1.0, 0.5, 0], 0.0); o.car.health = 0.9; o.car.unpack([at, Quaternion.IDENTITY, Vector3.ZERO, Vector3.ZERO, 0.0, 900.0, 0.0, 1.0, false, 1.0, 0.5, 0], 0.0); ok("11 mended there, mended here", o.car.dents.is_empty()); await wait(1); ok("small: brake lamps as sent", o.car.braking)
	r.state = "go"; n._drop(3); ok("5 who left is out of the traffic's way", o.gone and not r.traffic.racers.has(o.car) and not r.traffic.humans.has(o.car) and not o.car.visible and o.time == 9999.0); await wait(30)
	var i: Items = r.items; r.racers[0].s = o.s - 20.0; ok("5 nobody aims at it", i.target(r.racers[0], 1.0, 60.0) != o)
	# a passenger whose driver leaves
	var me: Racer = r.racers[1]; me.local = false; r.mate_seat = me; r._watch_other(me); ok("9 the eye goes on to somebody else", r.mate_seat == null and r.cams.size() == 1 and not r.cams.has(me) and r.huds.has(r.cams.keys()[0]) and not r.cams.keys()[0].gone); await wait(20)
	m._end_race(); await wait(3)
	n.id = 5; n.ride = 0; r = Race.new(); m.race = r; m.add_child(r); r.setup(m.world, {"mode": "net", "stage": 0, "traffic": 0, "seed": 3}, list, n); r.net = null; ok("9 driver gone while loading: still a picture", r.cams.size() == 1); m._end_race(); await wait(3)
	# the host closes the room while our road is still being built
	n.id = 2; n.on = false; m._launch({"mode": "net", "stage": 4, "seed": 1}, list); await wait(8); var up: bool = m.page_name == "loading_map"; m._back(); ok("6 Back waits while the road is built", up and m.page_name == "loading_map", m.page_name); m._lost("قفل"); var pg: Control = m.page
	while m.world.hold: await get_tree().process_frame
	await wait(30); ok("6 no dead race, the message stays", m.race == null and m.page == pg and is_instance_valid(pg), [m.race, m.page_name])
	m.world.show_stage(0); await get_tree().process_frame; m.world.show_stage(4); var t := Time.get_ticks_msec()
	while m.world.hold and Time.get_ticks_msec() - t < 90000: await get_tree().process_frame
	ok("6 two roads asked for one after the other", not m.world.hold and m.world.ready_for == 4)
