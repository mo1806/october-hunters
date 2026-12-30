extends Node3D
# Speed cameras fine only those over the limit, and coins add up, buy and refuse. Writes nothing.
var bad := 0
func ok(t: String, y: bool) -> void: print("ok   " if y else "FAIL ", t); bad += int(not y)
func _ready() -> void:
	Prefs.save_off = true; Wallet.coins = 1000; Wallet.owned = Wallet.FIRST.duplicate(); var o := Wallet.ranked(); var last := -1; var up := true
	for id: String in o: if not Wallet.FIRST.has(id): up = up and Wallet.price(id) >= last and Wallet.price(id) > 0; last = Wallet.price(id)
	ok("prices rise with strength", up); ok("starters free", Wallet.price("aveo") == 0 and Wallet.price("corolla22") == 0)
	ok("too poor", not Wallet.buy(o[-1]) and Wallet.coins == 1000 and not Wallet.has(o[-1])); Wallet.coins = 100000; var p := Wallet.price(o[-1]); ok("buys", Wallet.buy(o[-1]) and Wallet.coins == 100000 - p and Wallet.has(o[-1])); ok("not twice", not Wallet.buy(o[-1]) and Wallet.coins == 100000 - p)
	Wallet.coins = 0; var a := Wallet.pay(1, 6, 1, 2500, 2); ok("win pays %d" % Wallet.coins, Wallet.coins == 150 + 450 + 250 + 100 - 120); Wallet.coins = 0; Wallet.pay(6, 6, 0, 0, 9); ok("never below zero", Wallet.coins == 0)
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while w.ready_for != 0 or w.making: await get_tree().process_frame
	for i in 5: await get_tree().process_frame
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	var eye := 0.0
	for want in [[155.0, true, 1], [105.0, true, 0], [155.0, false, 0]]:
		var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 0, "auto": true, "radar": want[1]}, [{"name": "A", "human": true, "car": "e36", "paint": 1}]); r.start()
		while r.state != "run" and r.clock <= 0.0: await get_tree().physics_frame
		var q: Racer = r.racers[0]; eye = r.get_children().filter(func(x): return x is Radar)[0].AT[0] if want[1] else eye; q.s = eye - 40.0; q.car.put(r.lane.frame(eye - 40.0, 1.8), want[0] / 3.6)
		for i in 150:
			q.car.linear_velocity = q.car.linear_velocity.normalized() * want[0] / 3.6; await get_tree().physics_frame
			if q.s > eye + 30.0: break
		ok("%d km/h, cameras %s: %d fines at %.0f m" % [want[0], want[1], q.fines, q.s], q.fines == want[2]); r.queue_free(); await get_tree().process_frame
	# a lorry between the camera and the car hides it, one on the other side does not, also when it was pushed off its line
	for want: float in [-1.8, 5.4]:
		var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 8, "auto": true, "radar": true}, [{"name": "A", "human": true, "car": "e36", "paint": 1}]); var q: Racer = r.racers[0]; var cam: Radar = r.get_children().filter(func(x): return x is Radar)[0]
		for n in r.traffic.cars: n.rest()
		var at: float = r.START + 980.0; var big: Npc = r.traffic.cars[0]; big.size.y = 3.0; big.enter(r.lane, 0, 1, at); big.global_transform = r.lane.frame(at, want); q.s = at + 1.0; q.off = 1.8; q.car.put(r.lane.frame(at + 1.0, 1.8)); ok("lorry at %.1f, car at 1.8, hidden: %s" % [want, want < 1.8], cam.hidden(q) == (want < 1.8)); r.queue_free(); await get_tree().process_frame
	print("DONE bad=%d" % bad); get_tree().quit()
