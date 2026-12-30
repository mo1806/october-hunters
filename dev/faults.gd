extends Node
# The faults found in the check of 28 December 2026, each played again. Works headless; keeps to a folder of its own.
var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void: bad += int(not v); print("ok   " if v else "FAIL ", n, " ", "" if v else x)
func wallet(coins: int, base: int) -> void: Wallet.forget(); Prefs.d.plates = []; Prefs.d.plate = ""; Wallet.coins = coins; Account.base = {"coins": base, "races": 0, "wins": 0}; Account.synced = "x"
func _ready() -> void:
	Prefs.save_off = true; Wallet.loaded = true; Account.dir = "user://faults/"; DirAccess.make_dir_recursive_absolute(Account.dir)
	for f in DirAccess.get_files_at(Account.dir): DirAccess.remove_absolute(Account.dir + f)
	var m = load("res://ui/main.tscn").instantiate(); add_child(m); Account.title = "tester"; Account.token = ""; var acc: Account = m.acc
	var lone := Wallet.ranked().filter(func(q): return Wallet.models(q).size() == 1); var x: String = lone[0]; var y: String = lone[1]; var px := Wallet.price(x); var py := Wallet.price(y); var there := {"coins": 0, "races": 0, "wins": 0, "owned": Wallet.FIRST + [x], "look": {"plates": [], "trims": {}}, "ids": []}
	wallet(px * 2, px * 2); Wallet.buy(x); there.coins = px; acc._meet(there, 5); ok("2 same car on both sides is paid once", Wallet.coins == px and Wallet.owned.count(x) == 1, Wallet.coins)
	wallet(py, py); Wallet.buy(y); there.coins = 0; acc._meet(there, 6); ok("2 money spent twice: second car refused and said", Wallet.coins == 0 and not Wallet.has(y) and Wallet.has(x) and Account.news != "", [Wallet.coins, Wallet.owned])
	wallet(5000, 5000); Prefs.d.plates.append("نمس ٤٦"); Wallet.spend("plate:نمس ٤٦", 900); Wallet.gift(50); there.coins = 4000; acc._meet(there, 7); ok("2 plate and winnings both kept", Wallet.coins == 4000 + 50 - 900 and Prefs.d.plates == ["نمس ٤٦"], [Wallet.coins, Prefs.d.plates])
	Account.synced = Account.text(); there.look = {"plates": ["نمس ١٢"], "plate": "نمس ١٢", "car": x, "trims": {}}; acc._meet(there, 8); Wallet.read_file(); Prefs.d.plate = ""; Prefs.d.plates = []; Prefs.d.car = "aveo"; Account.wear(Wallet.look); ok("1 plate and car from the server live through a restart", Prefs.d.plate == "نمس ١٢" and Prefs.d.car == x, [Prefs.d.plate, Prefs.d.car])
	Account.title = ""; Account.news = ""
	var l := [{"name": "حودة", "human": false}, {"name": "حودة", "human": true}, {"name": "حودة", "human": true}]; Net.unique(l); ok("12 one name each, the player keeps it", l[1].name == "حودة" and l[0].name != "حودة" and l[0].name != l[2].name, l)
	var f := Fare.new(); f.race = Race.new(); f.r = Racer.new(); f.riders = [{"calm": 0.12, "pay": 80, "to": 1, "left": 9.0}]; f._hit(6.0, Vector3.ZERO, null, Vector3.ZERO); ok("13 a hit never raises the fare", f.riders[0].calm <= 0.12, f.riders[0].calm); f.race.free(); f.free()
	ok("7 sensors on", ProjectSettings.get_setting("input_devices/sensors/enable_gravity", false) and ProjectSettings.get_setting("input_devices/sensors/enable_accelerometer", false))
	while not m.show_car: await get_tree().process_frame
	var n: Net = m.net; n.on = true; n.host = true; n.people = {1: n._me(), 2: n._me(), 3: n._me(), 4: n._me()}; n.people[2].ride = 1; n.people[3].ok = false
	ok("10 the seat is taken for others, not for its owner", n.taken(1, 3) and not n.taken(1, 2) and not n.taken(4, 3))
	m.lobby = true; m._lobby(); ok("11 the button says somebody is not ready", m.page.find_children("*", "Button", true, false).any(func(b): return "من غير ما تستنى" in b.text)); n.people[3].ok = true; m._lobby(); ok("11 all ready", m.page.find_children("*", "Button", true, false).any(func(b): return b.text == "ابدأ السباق"))
	m._garage(m._lobby); n.changed.emit(); ok("9 the garage stays open", m.page_name == "garage", m.page_name); m._plate("aveo", m._lobby); Prefs.trying = "نمس ٤"; ok("9 a plate on trial is not sent", n._me().trim.plate == Prefs.d.plate); m._lobby(); ok("9 trial ends with the page", Prefs.trying == "")
	# 4: called, but one leaves while the road is loading
	n.people = {1: n._me(), 2: n._me()}; n.playing = true; var cfg := {"mode": "net", "seed": 5, "traffic": 0, "level": 1, "damage": false, "radar": true, "stage": 0, "sky": 0, "auto": false, "from": 135.0}
	m._launch(cfg, [{"name": "a", "car": "aveo", "paint": 1, "human": true, "peer": 1}, {"name": "b", "car": "aveo", "paint": 2, "human": true, "peer": 2}]); await get_tree().process_frame; n._left(2); var t := 0.0
	while (not m.race or m.race.state == "wait") and t < 20: await get_tree().process_frame; t += get_process_delta_time()
	ok("4 he is out before the count", m.race.racers[1].time == 9999.0 and m.race.state == "count", m.race.state); while m.race.state != "go": await get_tree().process_frame
	# 5: the wheel changes hands with all that belongs to it
	var r: Racer = m.race.racers[0]; r.car.nitro = 0.93; r.fines = 2; r.best = 4; r.fx = {"shield": 20.0, "flat": 2.0}; var st: Dictionary = m.race.hand_over(r); m.race.seats(r, 7, st); ok("5 old driver keeps no clock of his own", r.fx == {"shield": 999.0}, r.fx); r.car.nitro = 0.35; r.fines = 0; r.best = 0; m.race.seats(r, 1, st); ok("5 new driver has it all", absf(r.car.nitro - 0.93) < 0.01 and r.fines == 2 and r.best == 4 and r.fx.shield <= 20.0, [r.car.nitro, r.fines, r.fx])
	r.s = m.race.FINISH - 1.0; m.race._finish(r, 60.0); while m.race.state != "done" and t < 60: await get_tree().process_frame; t += get_process_delta_time()
	ok("4 the results come", m.race.state == "done"); m.net.stop(); m.lobby = false; m._quit_race(); await get_tree().process_frame
	# 6: what the host sends, a guest reads the same
	var tr := [Traffic.new(), Traffic.new()]
	for q: Traffic in tr: add_child(q); q.remote = true; q.setup(m.world, 12, 3); q.begin()
	var a: Npc = tr[0].cars[0]; a.enter(tr[0].streams[0], 0, 2, 980.0); a.global_transform = a.path.frame(980.0, a.off); var c: Npc = tr[0].cars[1]; c.enter(tr[0].streams[1], 1, 1, 400.0); c.global_transform = c.path.frame(400.0, c.off)
	for i in tr[0].parts(): tr[1].unpack(tr[0].pack(i))
	var b: Npc = tr[1].cars[0]; var e: Npc = tr[1].cars[1]; ok("6 same place, lane and road for a guest", absf(b.s - 980.0) < 2.5 and b.lane == 2 and b.stream == 0 and e.stream == 1 and absf(e.s - 400.0) < 2.5 and b.global_position.distance_to(a.global_position) < 2.5, [b.s, b.lane, e.stream, e.s])   # the guest moves them on by the age of the message: a metre or so
	for q in tr: q.queue_free()
	# 14: start again with two pictures
	Prefs.d.traffic = 0; Prefs.d.rivals = 0; Prefs.d.stage = 0; Prefs.d.kind = 0; m._go("split"); while not m.race or m.race.state == "wait": await get_tree().process_frame
	m._launch(m.last.cfg, m.last.list); while not m.race or m.race.state == "wait": await get_tree().process_frame
	for i in 5: await get_tree().process_frame
	ok("14 the main picture stays off after a restart", get_viewport().disable_3d); m._quit_race(); await get_tree().process_frame; ok("14 and on in the menu", not get_viewport().disable_3d)
	var o0 := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT); for i in 10: Replay.new().free()
	ok("15 nothing left behind", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == o0)
	# 16: no button on another, whatever the glass, and also for the one beside the driver
	var was := {}; for k in ["touch_way", "touch_gas", "touch_size", "touch_flip"]: was[k] = Prefs.d[k]
	for z: Vector2 in [Vector2(1920, 1080), Vector2(2340, 1080), Vector2(2160, 1440), Vector2(2048, 1536), Vector2(2208, 1768), Vector2(1280, 1200)]:
		var box := Control.new(); add_child(box); box.size = z; var pad := Touch.new(); box.add_child(pad); pad.crew = true; var over := 0
		for n_ in 96:
			Prefs.d.touch_way = n_ % 4; Prefs.d.touch_gas = n_ / 4 % 2 == 1; Prefs.d.touch_flip = n_ / 8 % 2 == 1; Prefs.d.touch_size = n_ / 16 % 3; Touch.rider = n_ >= 48; var sp: Dictionary = pad.spots(); var ks := sp.keys()
			for i in ks.size():
				var g: Array = sp[ks[i]]; if g[0].x < g[1] or g[0].x + g[1] > z.x or g[0].y < g[1] or g[0].y + g[1] > z.y: over += 1
				if not Touch.rider and Prefs.d.touch_way == 2 and ks[i] != "horn" and g[0].distance_to(pad.hub()) < g[1] + pad.rim() * 1.08: over += 1
				for j in range(i + 1, ks.size()): if g[0].distance_to(sp[ks[j]][0]) < g[1] + sp[ks[j]][1]: over += 1
		ok("16 buttons apart on %d x %d" % [z.x, z.y], over == 0, over)
		if z.y == 1080 and z.x == 1920:   # 8: a passenger's fingers; 7: no sensor
			Prefs.d.touch_way = 0; Prefs.d.touch_flip = false; Touch.rider = true; var e2 := InputEventScreenTouch.new(); e2.index = 0; e2.pressed = true; e2.position = pad.spots().swap[0]; pad._input(e2); ok("8 passenger: change places", Driver.touch.has("swap")); pad.clear(); e2.position = pad.spots().fwd[0]; pad._input(e2); ok("8 passenger: throw", Driver.touch.has("fwd")); pad.clear(); e2.position = Vector2(700, 500); pad._input(e2); var e3 := InputEventScreenDrag.new(); e3.index = 0; e3.position = Vector2(760, 480); Touch.swipe = Vector2.ZERO; pad._input(e3); ok("8 passenger: looks around with a finger", Touch.swipe == Vector2(60, -20)); Touch.swipe = Vector2.ZERO; pad.clear()
			Touch.rider = false; Prefs.d.touch_way = 3; pad.blind = 2.0; ok("7 no sensor: the stick", pad.way_() == 0)
		box.free()
	for k in was: Prefs.d[k] = was[k]
	print("FAULTS bad ", bad); m._close()
