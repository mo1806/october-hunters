extends Node
# The passenger: head all the way round, out of the window, four tools, more boxes. Headless: rules only, ends with "PASSENGER bad=0".
# With a window and OUT=folder: pictures too. CARS=id,id chooses the cars.
var bad := 0
func ok(w: String, y: bool, x: Variant = "") -> void:
	if not y: bad += 1
	print("ok    " if y else "WRONG ", w, "" if y else "  got: %s" % [x])
func wait(n: int) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; Prefs.d.full = false; Prefs.d.tips = 2; Prefs.d.sky = 0
	bag()
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.show_car: await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--phone"): await phone(m); return
	var out := OS.get_environment("OUT"); var ids := OS.get_environment("CARS").split(",", false); if ids.is_empty(): ids = PackedStringArray(["corolla22"])
	for id in ids: await sit(m, id, out)
	print("PASSENGER bad=", bad); get_tree().quit()
func bag() -> void:
	var r := Racer.new(); r.human = true
	for i in 4: ok("tool %d fits" % (i + 1), r.room()); r.add("egg", 4)
	ok("four of the same, then full", r.held_n() == 4 and not r.room()); r.empty(); r.add("oil", 1); r.add("egg", 4); r.add("nails", 1)
	r.next(); ok("next", r.item == "egg" and r.left == 4 and r.bag == [["nails", 1], ["oil", 1]], r.bag); r.next(-1); ok("and back", r.item == "oil" and r.bag == [["egg", 4], ["nails", 1]], r.bag)
	var q := Racer.new(); q.human = true; q.load_bag(r.pack_bag()); ok("over the net", q.item == "oil" and q.bag == r.bag, q.pack_bag()); r.spent(); ok("used up: the next one moves up", r.item == "egg" and r.left == 4 and r.bag.size() == 1)
	q.load_bag(["egg", 99, "bomb", 1, 5, 5, "oil", "x"]); ok("nonsense from the net", q.item == "egg" and q.left == 4 and q.bag.is_empty(), q.pack_bag()); q.load_bag("no"); ok("nonsense 2", q.item == "")
	q.human = false; q.add("egg", 1); ok("a computer rival carries one", not q.room())
func sit(m: Node, id: String, out: String) -> void:
	var n: Net = m.net; var list := []
	for p in [1, 3]: list.append({"name": "p%d" % p, "car": id if p == 1 else "aveo", "paint": p, "human": true, "peer": p, "mate": false, "look": "sport", "mate_look": "hoodie"})
	n.people = {1: {"name": "p1", "ride": 0}, 2: {"name": "p2", "ride": 1}, 3: {"name": "p3", "ride": 0}}; n.id = 2; n.ride = 1; n.host = false; n.on = false
	if m.show_car: m.show_car.visible = false
	m._clear(); var r := Race.new(); m.race = r; m.add_child(r); r.setup(m.world, {"mode": "net", "stage": 0, "traffic": 30, "damage": true, "seed": 3}, list, n); r.net = null; r.state = "go"
	var a: Racer = r.racers[0]; var cam: Chase = r.cams[a]; var c := a.car; ok(id + " we sit in it", r.mate_seat == a and cam.aboard and cam.within())
	a.load_bag(["egg", 4, "oil", 1, "egg", 2, "melon", 1]); await wait(30); var eye0 := c.to_local(cam.global_position)
	for i in 8:
		cam.look = Vector2.ZERO; cam.turn(Vector2(i * PI / 4.0, 0)); await wait(12); var v := c.global_basis.inverse() * -cam.global_basis.z; ok("%s in, looks %d" % [id, i * 45], absf(angle_difference(atan2(-v.x, -v.z), i * PI / 4.0)) < 0.08, v)
		if out and i % 2 == 0: await snap(out + "/%s_in_%d.jpg" % [id, i * 45])
	cam.look = Vector2.ZERO; cam.window = true; await wait(90); var eye1 := c.to_local(cam.global_position); ok(id + " head is outside", eye1.x > 0.88 and eye1.y > c.size.y - 0.06, [eye0, eye1, c.size]); print("EYE ", id, " in ", eye0, " out ", eye1, " size ", c.size)
	for i in 8:
		cam.look = Vector2.ZERO; cam.turn(Vector2(i * PI / 4.0, 0)); await wait(12)
		if out and i % 2 == 0: await snap(out + "/%s_out_%d.jpg" % [id, i * 45])
	cam.look = Vector2(0.5, 0); await wait(20); var aim: Vector3 = r.huds[a].throw_way(cam); ok(id + " throws where it looks", aim.dot(-cam.global_basis.z) > 0.95, aim.dot(-cam.global_basis.z))
	a.local = true; r.items.throw(a, 1.0, aim); await wait(20); ok(id + " it flies", r.items.shots.size() == 1 and a.left == 3, [r.items.shots.size(), a.left]); a.local = false
	cam.outside = true; await wait(20); ok(id + " from outside", not cam.within() and cam.global_position.distance_to(c.global_position) > 3.0)
	if out:
		for q in [[2.2, "right"], [0.8, "back"], [-2.5, "front"]]: cam.look = Vector2(q[0], 0); await wait(12); await snap(out + "/%s_from_%s.jpg" % [id, q[1]])
	cam.outside = false; cam.window = false; cam.look = Vector2.ZERO; await wait(90); ok(id + " back in the seat", c.to_local(cam.global_position).distance_to(eye0) < 0.12, [c.to_local(cam.global_position), eye0])
	ok("boxes every 215 m", absf(r.items.boxes[2].s - r.items.boxes[0].s - 215.0) < 0.1); print("BOXES ", r.items.boxes.size()); m._end_race(); await wait(5)
func snap(p: String) -> void:
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(p, 0.85)
func phone(m: Node) -> void:   # the buttons on the glass, beside the driver and behind the wheel
	DisplayServer.window_set_size(Vector2i(1600, 720)); var out := OS.get_environment("OUT")
	m._go("solo")
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var a: Racer = m.race.racers[0]; a.load_bag(["egg", 4, "oil", 1, "flour", 2, "melon", 1]); await wait(40); await snap(out + "/phone_driver.jpg")
	var pt: Vector2 = m.pads.spots().next[0]; finger(pt, true); await wait(6); finger(pt, false); await wait(6); ok("driver: another tool with a finger", a.item == "oil", a.pack_bag())
	a.brain.queue_free(); a.brain = null; m.race.mate_seat = a; var cam: Chase = m.race.cams[a]; cam.driver = null; cam.aboard = true; await wait(20); ok("passenger's buttons", Touch.rider and m.pads.spots().has("win")); await snap(out + "/phone_rider.jpg")
	var y := cam.look.x; finger(Vector2(700, 300), true); var e := InputEventScreenDrag.new(); e.index = 0; e.position = Vector2(500, 300); e.relative = Vector2(-200, 0); Input.parse_input_event(e); await wait(6); finger(Vector2(500, 300), false); ok("a finger turns the head", absf(cam.look.x - y) > 0.3, cam.look)
	pt = m.pads.spots().win[0]; finger(pt, true); await wait(6); finger(pt, false); await wait(90); ok("the window button", cam.window); await snap(out + "/phone_out.jpg"); print("PASSENGER bad=", bad); get_tree().quit()
func finger(p: Vector2, on: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = on; Input.parse_input_event(e)
