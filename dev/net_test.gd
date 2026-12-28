extends Node
# Two or more copies of the game on this computer race together. Args: --host N | --join, --auto, lag seconds, loss 0..1. Prints what each side sees.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var i := a.find("--lag"); var me := "HOST" if a.has("--host") else "JOIN"
	if i >= 0: Net.lag = float(a[i + 1]); Net.loss = float(a[i + 2])
	Prefs.read(); Prefs.d.name = me + str(OS.get_process_id() % 100); Prefs.d.rivals = 2; Prefs.d.traffic = 0; Prefs.d.full = false; Prefs.save_off = true
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.race: await get_tree().process_frame
	var r: Race = m.race; print(me, " in race, waiting")
	if a.has("--ride"): ride(m, r)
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
	print(me, " DONE state ", r.state if is_instance_valid(r) else "gone", " tools thrown seen ", r.items.slicks.size() if is_instance_valid(r) else -1)
	get_tree().quit()
func ride(m: Node, r: Race) -> void:   # a passenger who throws whatever the driver has
	print("RIDER in the car of ", r.mate_seat.name if r.mate_seat else "nobody")
	while is_instance_valid(r):
		await get_tree().create_timer(1.0).timeout
		if is_instance_valid(r) and r.mate_seat and r.mate_seat.item != "": print("RIDER throws ", r.mate_seat.item, " left ", r.mate_seat.left); m.net.ask_throw(r.racers.find(r.mate_seat), 1.0, Vector3(0.3, 0.1, -1).normalized())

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
