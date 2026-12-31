extends Node
# Two or more copies of the game on this computer race together. Args: --host N | --join, --auto, lag seconds, loss 0..1. Prints what each side sees.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var i := a.find("--lag"); var me := "HOST" if a.has("--host") else "JOIN"
	if i >= 0: Net.lag = float(a[i + 1]); Net.loss = float(a[i + 2])
	Prefs.read(); Prefs.d.name = me + str(OS.get_process_id() % 100); Prefs.d.rivals = 2; Prefs.d.traffic = 0; Prefs.d.full = false; Prefs.save_off = true; Wallet.loaded = true
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	for k in ["kind", "stage", "sky", "traffic", "rivals", "bump"]: if a.has("--" + k): Prefs.d[k] = int(a[a.find("--" + k) + 1])
	if a.has("--grade"): Prefs.set_grade(int(a[a.find("--grade") + 1]))   # a weak one and a strong one in one room
	if a.has("--nothrow"): Prefs.d.throws = false
	if a.has("--tough"): Prefs.d.damage = false
	if a.has("--real"): Prefs.d.handling = 1; Prefs.d.damage = true
	if a.has("--fit"): Prefs.d.car = "aveo" if me == "HOST" else "swift"; Prefs.d.trims = {"aveo": {"rim": 3, "low": 1, "art": 2, "horn": 1, "matt": 1}, "swift": {"rim": 2, "low": 2, "art": 1, "horn": 3, "matt": 0}}; Prefs.d.plate = "OCT " + me[0]; m.net.update()
	if a.has("--car"): Prefs.d.car = a[a.find("--car") + 1]; Prefs.d.trims = {"f30": {"kit": {"m_front": 1, "m_wing": 3, "m_hood": 1, "wing": 2, "turbo": 2}}, "id6": {"kit": {"ecu": 3, "spring": 2}}}; m.net.update()
	if a.has("--by"): Link.only = a[a.find("--by") + 1]
	if a.has("--code"):   # over the room server: the host writes its code to a file, the other one reads it
		var fl := OS.get_cache_dir().path_join("oh_code_%d.txt" % Net.PORT)
		if me == "HOST":
			m.net.changed.connect(func(): if m.net.code.length() == 5: FileAccess.open(fl, FileAccess.WRITE).store_string(m.net.code))
		else:
			await get_tree().create_timer(2.0).timeout
			while not m.show_car: await get_tree().process_frame   # a busy computer is still loading
			m.net.join(FileAccess.get_file_as_string(fl)); m.lobby = true
		m.net.lost.connect(func(w): print(me, " LOST ", w))
	if a.has("--old"):   # somebody with another version knocks
		m.net.lost.connect(func(why): print(me, " STATE sent away: ", why)); await get_tree().create_timer(4.0).timeout
		if me == "JOIN": print("JOIN STATE on ", m.net.on, " people ", m.net.people.size()); m.net.hello.rpc_id(1, m.net._me(), 3)
		await get_tree().create_timer(5.0).timeout; print(me, " STATE on ", m.net.on, " people ", m.net.people.size()); get_tree().quit(); return
	if a.has("--quit"): preload("res://game/hunt.gd").had = {1: 99}   # not the host
	while not m.race: await get_tree().process_frame
	var r: Race = m.race; print(me, " in race, waiting"); print("%s STATE sky %d grip %.2f chase %s damage off %s cops %d | " % [me, Weather.kind, Weather.grip(), r.cfg.get("chase", false), r.tough, r.racers.filter(func(q): return q.cop).size()], r.racers.map(func(q): return "%s:%s:%s" % [q.name, q.info.get("car", "?"), JSON.stringify(q.info.get("trim", {}))]))
	if a.has("--late") and me == "JOIN": m.net.hello.rpc_id(1, m.net._me(), Net.VERSION); get_tree().create_timer(3.0).timeout.connect(func(): print("JOIN LATE still in ", m.net.on, " people ", m.net.people.size()))   # a last choice that crossed the start on its way
	for q in r.racers: print("%s PARTS %s %s %d Nm calm %.2f" % [me, q.name, q.info.get("car", "?"), q.car.spec.torque, q.car.calm])
	if a.has("--cup"): await cup(m, me); return
	if a.has("--hunt"): await hunt(m, me, r); return
	if a.has("--bump"):   # the guest drives into the traffic: what does each side see of it
		print(me, " BUMP rule ", Npc.mild); var seen := {"loose": 0, "slow": 0, "hits": 0}; r.traffic.knocked.connect(func(_n): seen.hits += 1)
		get_tree().physics_frame.connect(func(): if is_instance_valid(r): for n in r.traffic.cars: seen.loose += int(n.loose); seen.slow = maxi(seen.slow, int(n.slow_t > 0.0)))
		get_tree().create_timer(24.0).timeout.connect(func(): print(me, " BUMP seen ", seen))
		if me == "JOIN":
			for z in 5: get_tree().create_timer(6.0 + z * 3.5).timeout.connect(func():
				for q in r.racers:
					if q.local and q.human:
						for n in r.traffic.cars: if n.live and n.stream == 0 and n.s > q.s + 20: q.car.put(r.lane.frame(n.s - 9.0, n.off), n.v + 16.0); break)
	if a.has("--heights"):   # does the traffic stand on the road here, on the bridge too, and does a new car appear close to us
		var h := {"seen": 0, "off": 0, "worst": 0.0, "born": 0, "near": 1e9, "highest": 0.0}; var live := {}
		get_tree().physics_frame.connect(func():
			if not is_instance_valid(r) or r.clock < 2.0: return
			var own: Array = r.racers.filter(func(q): return q.human).map(func(q): return q.car.global_position)
			for n in r.traffic.cars:
				if n.live and not live.get(n.index, true):
					h.born += 1
					for q in own: h.near = minf(h.near, n.global_position.distance_to(q))
				live[n.index] = n.live
				if not n.live or n.loose: continue
				var y := n.path.rise(n.path.find(n.global_position, n.s).x); var e := absf(n.global_position.y - n.path.y - y); h.seen += 1; h.off += int(e > 0.25); h.worst = maxf(h.worst, e); h.highest = maxf(h.highest, y))
		get_tree().create_timer(34.0).timeout.connect(func(): print(me, " HEIGHTS ", h))
	if a.has("--ride") and not a.has("--pax"): ride(m, r)
	if a.has("--pax"): pax(me, m, r)
	if a.has("--mend"):   # the host's car, broken, goes through a petrol station: the other computer must see it whole again
		print(me, " MEND stations open ", r.pit.open.size() if r.pit else -1)
		if me == "HOST": get_tree().create_timer(9.0).timeout.connect(func(): var c: Car = r.racers[0].car; c.health = 0.3; c.put(r.lane.frame(6845.0, -27.2), 14.0))
		var peek := Timer.new(); add_child(peek); peek.wait_time = 1.0; peek.start(); peek.timeout.connect(func(): if is_instance_valid(r): print("%s MEND %.0f %s health %.2f s%.0f o%.1f" % [me, r.clock, r.racers[0].name, r.racers[0].car.health, r.racers[0].s, r.racers[0].off]))
	if a.has("--host") and a.has("--give"): get_tree().create_timer(3.0).timeout.connect(func(): r.items.give(r.racers[0], "egg"))
	if a.has("--hit") and a.has("--host"):   # our car is hit twice: everybody must see it
		for q in [[4.0, "oil"], [9.0, "egg"]]: get_tree().create_timer(q[0]).timeout.connect(func(): r.racers[0].immune = 0; r.items.hurt(r.racers[0], q[1], null); print("HOST hit by ", q[1]))
	if a.has("--hit"): watch_hits(me, r)
	if a.has("--swap"): swaps(me, r, m, a.has("--ride"))
	var end := float(a[a.find("--secs") + 1]) if a.has("--secs") else 20.0; var say := 5.0
	while is_instance_valid(r) and r.clock < end:
		await get_tree().process_frame
		if not is_instance_valid(r): break
		if r.clock >= say:
			say += 5.0; var n := r.traffic.cars.filter(func(c): return c.live).slice(0, 4)
			print("%s %.1f | " % [me, r.clock], " ".join(r.racers.map(func(q): return "%s%s s%.0f o%.1f" % [q.name, "*" if q.local else "", q.s, q.off])), " | live %d " % r.traffic.cars.filter(func(c): return c.live).size(), " ".join(n.map(func(c): return "#%d(%.0f,%.0f)" % [c.index, c.global_position.x, c.global_position.z])))
	if m.net.link: print("%s LINK %s %s" % [me, m.net.link.way(), m.net.link.stats])
	print(me, " DONE state ", r.state if is_instance_valid(r) else "gone", " tools thrown seen ", r.items.slicks.size() if is_instance_valid(r) else -1)
	get_tree().quit()
func ride(m: Node, r: Race) -> void:   # a passenger who throws whatever the driver has
	print("RIDER in the car of ", r.mate_seat.name if r.mate_seat else "nobody")
	while is_instance_valid(r):
		await get_tree().create_timer(1.0).timeout
		if is_instance_valid(r) and r.mate_seat and r.mate_seat.item != "": print("RIDER throws ", r.mate_seat.item, " left ", r.mate_seat.left); m.net.ask_throw(r.racers.find(r.mate_seat), 1.0, Vector3(0.3, 0.1, -1).normalized())

func pax(me: String, m: Node, r: Race) -> void:   # JOIN sits beside HOST: looks round, leans out, changes the tool, throws. What does each side see
	var q: Racer = r.racers.filter(func(x): return x.human)[0]; var tell := func(w: String): print("PAX %s %s: lean %s window %s ledge %.2f gaze %.2f look %.2f bag %s shots %d" % [me, w, q.lean, q.car.mate.window, q.car.mate.ledge, q.gaze.x, q.car.mate.look, q.pack_bag(), r.items.shots.size()])
	if me == "HOST": q.load_bag(["egg", 4, "melon", 1, "egg", 4])
	while r.clock < 4.0: await get_tree().process_frame
	tell.call("before")
	if me == "JOIN": var c: Chase = r.cams[q]; c.window = true; c.turn(Vector2(1.2, 0)); r.huds[q]._other_tool(1)
	while r.clock < 6.0: await get_tree().process_frame
	tell.call("out, next tool")
	if me == "JOIN": m.net.ask_throw(r.racers.find(q), 1.0, r.huds[q].throw_way(r.cams[q]))
	while r.clock < 6.6: await get_tree().process_frame
	tell.call("thrown")
	while r.clock < 8.0: await get_tree().process_frame
	if me == "JOIN": r.cams[q].window = false
	while r.clock < 10.0: await get_tree().process_frame
	tell.call("in again")
func watch_hits(me: String, r: Race) -> void:
	var was := false; var goo := false
	while is_instance_valid(r):
		await get_tree().process_frame
		if not is_instance_valid(r): return
		var t: Trip = r.racers[0].car.trip; var on := t != null and t.on()
		if on != was: was = on; print("%s sees host car %s at %.2f, looks %s" % [me, "trip " + t.kind if on else "steady", r.clock, r.racers[0].look if "look" in r.racers[0] else "?"])
		for h: Hud in r.huds.values():
			if h.goo and h.goo.visible != goo: goo = h.goo.visible; print("%s view covered %s at %.2f" % [me, goo, r.clock])

func swaps(me: String, r: Race, m: Node, rider: bool) -> void:   # the passenger asks at 6 s, the driver agrees; back again at 14 s the other way round
	var q: Racer = r.racers.filter(func(x): return x.human)[0]
	var tell := func(w: String): print("SWAP %s %s %.1f: drives %s, brain %s, s%.0f v%.1f remote %s, mate_seat %s, rides %s" % [me, w, r.clock, q.local, q.brain.get_script().get_global_name() if q.brain else "none", q.s, q.car.linear_velocity.length(), q.car.remote, r.mate_seat != null, m.net.ride])
	for k in [[6.0, true], [14.0, false]]:
		while r.clock < k[0]: await get_tree().process_frame
		if k[1]: tell.call("before")
		if rider == k[1]: r.swap(q)
		while r.clock < k[0] + 1.0: await get_tree().process_frame
		print("SWAP %s offer %.1f" % [me, r.offer])
		if r.offer > 0: r.swap(q)
		while r.clock < k[0] + 2.0: await get_tree().process_frame
		tell.call("after")
		if q.brain is Driver: var e := InputEventKey.new(); e.physical_keycode = KEY_W; e.keycode = KEY_W; e.pressed = true; Input.parse_input_event(e)
		while r.clock < k[0] + 5.0: await get_tree().process_frame
		tell.call("3 s later")

func cup(m: Node, me: String) -> void:   # three short races; the host presses "next"
	for n in 3:
		while not m.race or m.race.state != "done" or m.last.cfg.cup.at != n + 1: await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout; print("%s CUP race %d points before %s places %s" % [me, n + 1, m.last.cfg.cup.pts, m.race.racers.map(func(q): return "%s=%d" % [q.name, q.place])]); print("%s SCREEN %s" % [me, " / ".join(words(m.ui).filter(func(t): return "السباق" in t or "بطل" in t))])
		if me == "HOST" and n < 2:
			for b in m.ui.find_children("*", "Button", true, false): if b.text == "السباق الجاي" and b.is_visible_in_tree(): b.pressed.emit(); break
	await get_tree().create_timer(1.0).timeout; get_tree().quit()
func words(n: Node) -> Array:
	var o := [n.text] if n is Label else []
	for c in n.get_children(): o += words(c)
	return o

func hunt(m: Node, me: String, r: Race) -> void:   # --kind 5 --hunt: every computer moves only its own cars. The hunter sticks to the nearest one, the last one flees over the line. All sides must print the same HUNT line
	print(me, " HUNT begins with ", r.racers.filter(func(q): return q.first).map(func(q): return q.name), " push ", r.racers.size())
	while r.state != "go": await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(r) and r.state == "go" and Time.get_ticks_msec() - t0 < 55000:
		await get_tree().physics_frame
		if not is_instance_valid(r) or r.state != "go": break
		var left: Array = r.hunt.running()
		if OS.get_cmdline_user_args().has("--quit") and r.clock > 5.0 and r.racers.any(func(q): return q.first and q.human and q.local): print(me, " HUNT the hunter leaves"); get_tree().quit(); return
		for q in r.racers:
			if not q.local or q.gone: continue
			if q.brain: q.brain.set_physics_process(false); q.car.throttle = 0.0
			var i := r.racers.find(q)
			if q.cop:
				var p: Racer = r.hunt.nearest(q, left)
				if p and q == r.hunt.hunters().front() and left.size() > 1 and r.clock > 8.0: q.s = p.s - 2.0; q.car.put(r.lane.frame(q.s, -1.7 if p.off > 0 else 1.7), 15.0)
			elif q.time == 0:
				if left.size() == 1 and r.clock > 11.0: q.s = maxf(q.s, r.FINISH - 40.0) + 0.25
				elif r.clock > 2.0 and q.s < 7000.0: q.s = 7100.0 + 150.0 * i
				else: q.s += 15.0 / 60.0
				q.car.put(r.lane.frame(q.s, 1.7), 15.0)
	await get_tree().create_timer(1.0).timeout
	print(me, " HUNT ended ", r.state if is_instance_valid(r) else "gone"); await get_tree().create_timer(1.5).timeout
	if OS.get_cmdline_user_args().has("--again") and me == "HOST":
		var b: Button = m.page.find_children("*", "Button", true, false).filter(func(x): return x.has_method("get") and x.is_visible_in_tree())[0]; b.pressed.emit()
	if OS.get_cmdline_user_args().has("--again"):
		await get_tree().create_timer(14.0).timeout; print(me, " HUNT next begins with ", m.race.racers.filter(func(q): return q.first).map(func(q): return q.name) if m.race else "nothing", " state ", m.race.state if m.race else "-")
	get_tree().quit()
