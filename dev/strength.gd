extends Node3D
# Is the price order the order of real strength? Every car is driven (full gas, then full brakes) and the measured run is laid over one course:
# stretches of road between bends of different width. Less time = stronger. Headless with --fixed-fps 60.
# "-- --write" keeps the times in data/strength.json, which is what the garage order and the prices follow: run it again after a new car or changed numbers.
const LAP := [[0, 700], [45, 60], [0, 900], [110, 160], [0, 500], [30, 40], [0, 1400], [160, 220], [0, 1000], [70, 90], [0, 1500]]   # [radius of the bend or 0, metres]
func _ready() -> void:
	Prefs.save_off = true
	var g := StaticBody3D.new(); var c := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(30000, 10, 30000); c.shape = gb; g.add_child(c); add_child(g); g.position.y = -5
	var ids := Wallet.ranked(); var cars := []; var runs := []; var stops := []; var stop := []
	for i in ids.size(): var k := Car.make(ids[i], Color.RED); add_child(k); k.put(Transform3D(Basis(), Vector3((i - 17) * 60, 0.1, 9000))); cars.append(k); runs.append([0.0]); stops.append(0.0); stop.append([0.0, 0])
	for i in 120: await get_tree().physics_frame
	for k in cars: k.throttle = 1.0
	for n in 60 * 45:
		await get_tree().physics_frame
		for i in ids.size(): runs[i].append(maxf(cars[i].speed, 0.0))
	for k in cars: k.throttle = 0.0; k.brake = 1.0
	for n in 60 * 10:
		await get_tree().physics_frame
		for i in ids.size():
			var v: float = cars[i].speed
			if v < 42.0 and stop[i][0] == 0.0: stop[i] = [v, n]
			if v < 12.0 and stops[i] == 0.0: stops[i] = (stop[i][0] - v) / ((n - stop[i][1]) / 60.0)
	var t := []
	for i in ids.size(): t.append([ids[i], lap(runs[i], stops[i], Garage.SPECS[ids[i]].mu), stops[i], runs[i].max() * 3.6])
	var by := t.duplicate(); by.sort_custom(func(a, b): return a[1] > b[1])
	for q in by: print("ST %-10s lap %.1f  top %d  brakes %.1f  place by lap %d  by price %d  formula %.3f price %d" % [q[0], q[1], q[3], q[2], by.find(q) + 1, ids.find(q[0]) + 1, Wallet.guess(q[0]), Wallet.price(q[0])])
	var bad := 0; var last := -1; var slow := 1e9; var keep := {}
	for i in ids.size(): keep[ids[i]] = snappedf(t[i][1], 0.1)
	if OS.get_cmdline_user_args().has("--write"): var f := FileAccess.open("res://data/strength.json", FileAccess.WRITE); f.store_string(JSON.stringify(keep, "\t") + "\n")
	else:
		for i in ids.size():   # the garage row from left to right: never slower than the one before, never cheaper
			if keep[ids[i]] > slow + 0.35: bad += 1; print("BAD order ", ids[i], " ", keep[ids[i]], " after ", slow)
			slow = minf(slow, keep[ids[i]]); var p := Wallet.price(ids[i])
			if p > 0 and p < last: bad += 1; print("BAD price ", ids[i], " ", p, " after ", last)
			if p > 0: last = p
	print("DONE bad=", bad); get_tree().quit()
func lap(run: Array, slow: float, mu: float) -> float:   # one metre at a time, forward for the gas and backward for the brakes
	var lim := []
	for q in LAP: for m in q[1]: lim.append(sqrt(mu * 9.81 * q[0]) if q[0] > 0 else 999.0)
	for i in range(lim.size() - 2, -1, -1): lim[i] = minf(lim[i], sqrt(lim[i + 1] * lim[i + 1] + 2.0 * slow))
	var v := 0.5; var time := 0.0; var at := 0
	for i in lim.size():
		at = 0 if v < 1.0 else at
		while at < run.size() - 2 and run[at] < v: at += 1
		while at > 0 and run[at - 1] >= v: at -= 1
		var pull := maxf(0.0, (run[mini(at + 15, run.size() - 1)] - run[maxi(at - 15, 0)]) * 2.0)   # over half a second: past the gear changes
		v = clampf(sqrt(v * v + 2.0 * pull), 0.5, lim[i]); time += 1.0 / v
	return time
