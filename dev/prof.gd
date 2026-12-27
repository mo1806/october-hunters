extends Node3D
# Times each script of the race by calling it directly, many times. Headless.
func _ready() -> void:
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while w.get_node_or_null("racer") == null and w.find_children("*", "ReflectionProbe", false, false).is_empty(): await get_tree().process_frame
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars"); var ids := Garage.SPECS.keys(); var list := []
	for i in 6: list.append({"name": "R%d" % i, "human": i == 0, "car": ids[i], "paint": i})
	var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 60, "auto": true}, list); r.start()
	while r.clock < 8: await get_tree().physics_frame
	await get_tree().physics_frame
	var t := func(n: String, f: Callable) -> void:
		var a := Time.get_ticks_usec()
		for i in 40: f.call()
		print("%-22s %.0f us" % [n, (Time.get_ticks_usec() - a) / 40.0])
	var d := 1.0 / 60
	t.call("car x6", func(): for q in r.racers: q.car._physics_process(d))
	t.call("  engine x6", func(): for q in r.racers: q.car._engine(d))
	t.call("  tyres x6", func(): for q in r.racers: for x in q.car.wheels: q.car._tyre(x, x.pos - q.car.global_position, q.car.global_basis, d))
	t.call("  show x6", func(): for q in r.racers: q.car._show(d))
	t.call("rivals x6", func(): for q in r.racers: q.brain._physics_process(d))
	t.call("  look x6", func(): for q in r.racers: q.brain._look(30.0))
	t.call("traffic", func(): r.traffic._physics_process(d))
	t.call("npc process x60", func(): for n in r.traffic.cars: n._process(d))
	t.call("items physics", func(): r.items._physics_process(d)); t.call("items process", func(): r.items._process(d))
	t.call("race physics", func(): r._physics_process(d)); t.call("race process", func(): r._process(d))
	t.call("voices", func(): for v in r.voices.values(): v._process(d))
	get_tree().quit()
