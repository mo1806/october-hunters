extends Node3D
# Speed cameras fine only those over the limit, and coins add up, buy and refuse. Writes nothing.
var bad := 0
func ok(t: String, y: bool) -> void: print("ok   " if y else "FAIL ", t); bad += int(not y)
func _ready() -> void:
	Prefs.save_off = true; Wallet.coins = 1000; Wallet.owned = Wallet.FIRST.duplicate(); var o := Wallet.ranked(); var last := -1; var up := true
	for id: String in o: up = up and Wallet.price(id) >= last; last = Wallet.price(id)
	ok("prices rise with strength", up); ok("starters free", Wallet.price("aveo") == 0 and Wallet.price("corolla22") == 0)
	ok("too poor", not Wallet.buy(o[-1]) and Wallet.coins == 1000 and not Wallet.has(o[-1])); Wallet.coins = 40000; var p := Wallet.price(o[-1]); ok("buys", Wallet.buy(o[-1]) and Wallet.coins == 40000 - p and Wallet.has(o[-1])); ok("not twice", not Wallet.buy(o[-1]) and Wallet.coins == 40000 - p)
	Wallet.coins = 0; var a := Wallet.pay(1, 6, 1, 2500, 2); ok("win pays %d" % Wallet.coins, Wallet.coins == 150 + 450 + 250 + 100 - 120); Wallet.coins = 0; Wallet.pay(6, 6, 0, 0, 9); ok("never below zero", Wallet.coins == 0)
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); await w.built
	while w.get_child_count() < 200: await w.built
	for i in 5: await get_tree().process_frame
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars")
	for want in [[155.0, true, 1], [105.0, true, 0], [155.0, false, 0]]:
		var r := Race.new(); add_child(r); r.setup(w, {"seed": 7, "traffic": 0, "auto": true, "radar": want[1]}, [{"name": "A", "human": true, "car": "e36", "paint": 1}]); r.start()
		while r.state != "run" and r.clock <= 0.0: await get_tree().physics_frame
		var q: Racer = r.racers[0]; q.car.put(r.lane.frame(940.0, 1.8), want[0] / 3.6)
		for i in 150:
			q.car.linear_velocity = q.car.linear_velocity.normalized() * want[0] / 3.6; await get_tree().physics_frame
			if q.s > 1010: break
		ok("%d km/h, cameras %s: %d fines at %.0f m" % [want[0], want[1], q.fines, q.s], q.fines == want[2]); r.queue_free(); await get_tree().process_frame
	print("DONE bad=%d" % bad); get_tree().quit()
