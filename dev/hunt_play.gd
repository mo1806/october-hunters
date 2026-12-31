extends Node
# Whole hunts driven by the computer, to see how long they last and who gets away. Headless, --fixed-fps 60. Args: number of the round (odd: the computer's car hunts), level 0..2
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Prefs.read(); Prefs.save_off = true; Wallet.loaded = true; var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	for q in [["rivals", 5], ["traffic", 1], ["stage", 0], ["kind", 5], ["tips", 2], ["sky", 5], ["car", "corolla22"], ["level", int(a[1])], ["radar", false]]: Prefs.d[q[0]] = q[1]
	while not m.show_car: await get_tree().process_frame
	preload("res://game/hunt.gd").round_ = int(a[0]) - 1; seed(int(a[0])); m._go("solo", true)
	while not m.race or m.race.state != "go": await get_tree().process_frame
	var r: Race = m.race; var near := 0; var n := 0; var was := 5; print("PLAY hunter ", r.hunt.hunters()[0].name, " ", r.hunt.hunters()[0].info.car)
	while r.state == "go" and r.clock < 400.0:
		await get_tree().physics_frame; n += 1; var k: int = r.hunt.running().size()
		if k != was: was = k; print("PLAY %.0f s: %d still run, first at %.0f m of %.0f" % [r.clock, k, r.racers.map(func(q): return q.s).max() - r.START, r.FINISH - r.START])
		if n % 1200 == 0: print("PLAY %.0f s gaps " % r.clock, r.hunt.hunters().map(func(q): var p: Racer = r.hunt.nearest(q, r.hunt.running()); return int(p.s - q.s) if p else 0))
		if r.hunt.running().any(func(q): return q.held > 0.3): near += 1
	print("PLAY level %s took %.0f s, somebody nearly caught %d%% of the time" % [a[1], r.clock, 100 * near / maxi(n, 1)]); await get_tree().create_timer(0.3).timeout; get_tree().quit()
