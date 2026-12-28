extends Node3D
# Straight line only, all cars side by side: 0-100, top speed, highest gear. Run headless with --fixed-fps 60.
func _ready() -> void:
	var g := StaticBody3D.new(); var c := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(30000, 10, 30000); c.shape = gb; g.add_child(c); add_child(g); g.position.y = -5
	var cars := []; var z := {}; var ids := Garage.SPECS.keys()
	for i in ids.size():
		var k := Car.make(ids[i], Color.RED); add_child(k); k.put(Transform3D(Basis(), Vector3(i * 60, 0.1, 0))); cars.append(k)
	for i in 120: await get_tree().physics_frame
	for k in cars: k.throttle = 1.0
	for n in 60 * 40:
		await get_tree().physics_frame
		for i in ids.size():
			if cars[i].speed > 27.78 and not z.has(i): z[i] = n / 60.0
	for i in ids.size(): print("SP %-10s 0-100 %.1f top %d gear %d of %d" % [ids[i], z.get(i, -1.0), cars[i].speed * 3.6, cars[i].gear, cars[i].spec.gears.size()])
	get_tree().quit()
