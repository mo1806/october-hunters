extends Node3D
# Straight line only, all cars side by side: 0-100 and top speed on the road, beside the maker's figures and what the garage says (Bench). Run headless with --fixed-fps 60.
# "-- 0/4" drives only every fourth car, so four of these can run at once; "-- --easy" is the arcade handling.
func _ready() -> void:
	var g := StaticBody3D.new(); var c := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(30000, 10, 30000); c.shape = gb; g.add_child(c); add_child(g); g.position.y = -5
	var cars := []; var z := {}; var ids: Array = Garage.SPECS.keys() + ["hiace"]; var a := OS.get_cmdline_user_args()
	for q in a: if q.contains("/"): var part := int(q.get_slice("/", 0)); var of := int(q.get_slice("/", 1)); ids = range(ids.size()).filter(func(i): return i % of == part).map(func(i): return ids[i])
	for i in ids.size():
		var k := Car.make(ids[i], Color.RED); k.easy = a.has("--easy"); add_child(k); k.put(Transform3D(Basis(), Vector3(i * 60, 0.1, 9000))); cars.append(k)
	for i in 120: await get_tree().physics_frame
	for k in cars: k.throttle = 1.0
	var bad := 0
	for n in 60 * 75:
		await get_tree().physics_frame
		for i in ids.size():
			if cars[i].speed > 27.78 and not z.has(i): z[i] = n / 60.0
	for i in ids.size():
		var s: Dictionary = cars[i].spec; var b := Bench.stock(ids[i]); var t: float = cars[i].speed * 3.6; var q: float = z.get(i, -1.0)
		var off := absf(t - s.top) > 5.0 or absf(q / s.zero - 1.0) > 0.10 or absf(b.top - t) > 6.0 or absf(b.zero / q - 1.0) > 0.12; bad += int(off)
		print("SP %-10s 0-100 %4.1f (real %4.1f, garage %4.1f)  top %3d (real %3d, garage %3d)  gear %d of %d %s" % [ids[i], q, s.zero, b.zero, t, s.top, b.top, cars[i].gear, s.gears.size(), "OFF" if off else ""])
	print("DONE off=", bad); get_tree().quit()
