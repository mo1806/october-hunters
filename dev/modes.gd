extends Node
# The kinds of race through the real menu code: a cup of 3 with its points, and a chase. Pictures of the pages.
var m: Node
func _ready() -> void:
	m = load("res://ui/main.tscn").instantiate(); Prefs.save_off = true; Wallet.loaded = true; add_child(m); DisplayServer.window_set_size(Vector2i(1280, 720))
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.d.vsync = false; Prefs.d.quality = 1; Prefs.d.rivals = 3; Wallet.owned = Garage.SPECS.keys(); var bad := 0; Wallet.coins = 0
	m._ready_to("solo"); for i in 20: await get_tree().process_frame
	Weather.apply(m.world, 4); m._shine(); await get_tree().process_frame; await get_tree().process_frame; pic("solo"); Prefs.d.kind = 1; m._go("solo"); var names := []
	for n in 3:
		while not m.race or m.race.state != "go": await get_tree().process_frame
		names = m.race.racers.map(func(r): return r.name); print("race ", n + 1, " cup ", m.last.cfg.cup)
		for i in m.race.racers.size(): m.race.racers[i].time = 100.0 + (i + n) % 4   # decide it
		m.race._order(); m.race._end_soon()
		while m.race.state != "done": await get_tree().process_frame
		for i in 12: await get_tree().process_frame
		pic("cup%d" % n); var b: Button = find("السباق الجاي"); if (b != null) != (n < 2): bad += 1; print("WRONG button")
		if b: b.pressed.emit(); for i in 4: await get_tree().process_frame
	print("coins after the cup ", Wallet.coins); m._quit_race(); Prefs.d.kind = 3; Prefs.d.view = 0; m._go("solo", true)
	while not m.race or m.race.state != "go" or m.race.clock < 22: await get_tree().process_frame
	pic("chase"); print("cops ", m.race.racers.filter(func(r): return r.cop).size()); var me: Racer = m.race.racers[0]; me.held = 2.0; me.brain.set_physics_process(false); me.car.put(m.race.lane.frame(me.s, me.off)); me.car.handbrake = true
	var c: Racer = m.race.racers.filter(func(r): return r.cop)[0]; c.car.put(m.race.lane.frame(me.s - 5.5, me.off)); c.brain.set_physics_process(false); c.car.handbrake = true; me.held = 0.0
	for o: Racer in m.race.racers: if o != me and o != c: o.brain.set_physics_process(false); o.car.throttle = 0.0; o.car.handbrake = true
	for n: Npc in m.race.traffic.cars: if n.global_position.distance_to(me.car.global_position) < 60: n.rest()
	me.car.freeze = true; c.car.freeze = true
	for i in 40: await get_tree().process_frame
	pic("held"); var t := 0
	while m.race.state != "done" and t < 1500: await get_tree().process_frame; t += 1
	for i in 12: await get_tree().process_frame
	print("caught ", me.caught, " state ", m.race.state); pic("caught"); bad += int(not me.caught); print("MODES bad ", bad); get_tree().quit()
func pic(n: String) -> void: var g := get_viewport().get_texture().get_image(); g.resize(960, 540); g.save_png("user://mode_%s.png" % n)
func find(s: String, n: Node = m.page) -> Button:
	for c in n.find_children("*", "Button", true, false):
		if c.text.contains(s): return c
		for l in c.find_children("*", "Label", true, false):
			if l.text.contains(s): return c
	return null
