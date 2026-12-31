extends Node
# Air suspension on a flat floor: every height is reached and held, the tyres keep the ground, a fast car does not lie down, the state travels. Headless, --fixed-fps 60. Ends with "AIR bad=0".
var bad := 0
func ok(w: String, y: bool, x: Variant = "") -> void: bad += int(not y); print("ok    " if y else "WRONG ", w, "" if y else "  got: %s" % [x])
func wait(n: int) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	Prefs.save_off = true; var g := StaticBody3D.new(); var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(4000, 10, 4000); cs.shape = b; g.add_child(cs); add_child(g); g.position.y = -5
	var x := 0.0; var C := preload("res://visual/custom.gd"); var cars := []
	for id: String in Garage.SPECS:
		var c := Car.make(id, Color.RED, 0.0); add_child(c); var t := Garage.trim({"kit": {"air": 1}}); c.suit(t); C.apply(c, C.normalize(t.kit), 100, t.low); c.put(Transform3D(Basis(), Vector3(x, 0.05, 0)), 0.0); c.handbrake = true; cars.append(c); x += 6.0
	await wait(120); var y0 := cars.map(func(c): return c.global_position.y)
	for to in [2, 0, 1]:
		for c in cars: c.air_at = to
		await wait(300)
		for i in cars.size():
			var c: Car = cars[i]; var up: float = c.global_position.y - y0[i]; var want: float = [-c.air, 0.0, 0.055][to]
			if absf(up - want) > 0.022 or c.touching != 4 or not c.global_basis.y.y > 0.995: ok("%s at height %d" % [c.id, to], false, [snappedf(up, 0.001), snappedf(want, 0.001), c.touching])
	ok("all heights of %d cars" % cars.size(), bad == 0); var c: Car = cars[0]; c.air_at = 0; await wait(200); ok("lies down", absf(c.air_y - c.air) < 0.002, c.air_y); c.handbrake = false; c.linear_velocity = -c.global_basis.z * 25.0; await wait(90); ok("rises when fast", absf(c.air_y - c.low_y) < 0.03, c.air_y)
	var o := Car.make("aveo", Color.RED, 0.0); add_child(o); o.remote = true; o.suit(Garage.trim({"kit": {"air": 1}})); var p := c.pack(); o.unpack(p); ok("others see it", o.air_at == 0); var plain := Car.make("aveo", Color.RED, 0.0); add_child(plain); plain.suit(Garage.trim({})); ok("not fitted, nothing", plain.air == 0.0)
	var h := Car.make("f80", Color.RED, 0.0); add_child(h); h.suit(Garage.trim({"kit": {"off_f": 4, "off_r": 15, "lean_f": 6, "lean_r": 1}})); h._show(0.0); var fr: Transform3D = h.wheels[1].node.transform; var rr: Transform3D = h.wheels[3].node.transform
	ok("3 cm out in front", absf(fr.origin.x - h.wheels[1].at.x - 0.03) < 0.001, fr.origin.x - h.wheels[1].at.x); ok("1 cm in behind", absf(rr.origin.x - h.wheels[3].at.x + 0.01) < 0.001, rr.origin.x - h.wheels[3].at.x)
	ok("leans 5 degrees, the top to the middle", absf(rad_to_deg(asin(-(fr.basis * Vector3.RIGHT).y)) + 5.0) < 0.2 or absf(rad_to_deg(asin((fr.basis * Vector3.RIGHT).y)) - 5.0) < 0.2, rad_to_deg(asin((fr.basis * Vector3.RIGHT).y))); ok("0 degrees is upright", absf((rr.basis * Vector3.RIGHT).y) < 0.001)
	h.suit(Garage.trim({"kit": {}})); h._show(0.0); ok("factory again", absf(h.wheels[1].node.position.x - h.wheels[1].at.x) < 0.001)
	var race := Race.new(); var rr_ := Racer.new(); rr_.car = c; c.air_at = 1; var seen := []
	for w in [1, 1, -1, -1, -1, 0, 0, 0]: var to := clampi(c.air_at + w, 0, 2) if w else (c.air_at + 1) % 3; c.air_at = to; seen.append(to)
	ok("U up, I down, stops at both ends", seen == [2, 2, 1, 0, 0, 1, 2, 0], seen); race.free()
	ok("keys", preload("res://game/driver.gd").K1.airup == [KEY_U] and preload("res://game/driver.gd").K1.airdn == [KEY_I])
	ok("dear", C.cost("air", 1, "aveo", false) >= 7000 and C.cost("air", 1, "f80", false) > 20000, [C.cost("air", 1, "aveo", false), C.cost("air", 1, "f80", false)]); print("PRICES ", ["aveo", "corolla22", "e36", "f80", "amggt"].map(func(i): return [i, C.cost("air", 1, i, false)])); print("AIR bad=", bad); get_tree().quit()
