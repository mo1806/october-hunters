extends Node3D
# The first metres: seconds to 30, 50 and 100 km/h and metres after 3 s, realistic and arcade. "-- id,id" chooses the cars. Headless with --fixed-fps 60.
func _ready() -> void:
	var g := StaticBody3D.new(); var c := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(30000, 10, 30000); c.shape = gb; g.add_child(c); add_child(g); g.position.y = -5
	var a := OS.get_cmdline_user_args(); var ids: PackedStringArray = a[0].split(",") if a.size() else PackedStringArray(["id6", "golf4", "octrs", "f30", "corolla22", "evo9"]); var o := []
	for easy in [false, true]:
		for id in ids: var k := Car.make(id, Color.RED); k.easy = easy; add_child(k); k.put(Transform3D(Basis(), Vector3(o.size() * 40, 0.1, 9000))); o.append([k, id, easy, {}, 0.0])
	for i in 120: await get_tree().physics_frame
	for q in o: q[0].throttle = 1.0; q[4] = q[0].position.z
	for n in 60 * 15:
		await get_tree().physics_frame
		for q in o:
			for v in [30, 50, 100]: if q[0].speed * 3.6 >= v and not q[3].has(v): q[3][v] = (n + 1) / 60.0
			if n == 179: q[3].m = q[4] - q[0].position.z
	for q in o: print("LA %-10s %-9s 0-30 %.2f  0-50 %.2f  0-100 %.2f  metres in 3 s %.1f" % [q[1], "arcade" if q[2] else "realistic", q[3].get(30, -1.0), q[3].get(50, -1.0), q[3].get(100, -1.0), q[3].m])
	get_tree().quit()
