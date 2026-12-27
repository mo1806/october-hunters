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
