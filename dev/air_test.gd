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
	ok("dear", C.cost("air", 1, "aveo", false) >= 7000 and C.cost("air", 1, "f80", false) > 20000, [C.cost("air", 1, "aveo", false), C.cost("air", 1, "f80", false)]); print("PRICES ", ["aveo", "corolla22", "e36", "f80", "amggt"].map(func(i): return [i, C.cost("air", 1, i, false)])); print("AIR bad=", bad); get_tree().quit()
