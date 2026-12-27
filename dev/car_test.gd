extends Node3D
# Measures every car on a flat pad: sprint, top speed, braking, cornering, slalom, wall crash. Run headless with --fixed-fps 60.
var t := 0.0
func wait(n: int) -> void:
	for i in n: await get_tree().physics_frame
func _ready() -> void:
	var g := StaticBody3D.new(); var c := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(30000, 10, 30000); c.shape = gb; g.add_child(c); add_child(g); g.position.y = -5
	var w := StaticBody3D.new(); var wc := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(40, 6, 4); wc.shape = b; w.add_child(wc); add_child(w); w.position = Vector3(5000, 3, 0)
	var a := OS.get_cmdline_user_args()
	for id in (a if a.size() else PackedStringArray(Garage.SPECS.keys())): await one(id)
	get_tree().quit()
func one(id: String) -> void:
	var c := Car.make(id, Color.RED); add_child(c); c.put(Transform3D(Basis(), Vector3(0, 0.1, 0))); await wait(240)
	var r := "%-10s rest y %.3f drift %.3f |" % [id, c.position.y, Vector2(c.position.x, c.position.z).length()]
	c.throttle = 1.0; var n := 0; var z100 := 0.0; var z200 := 0.0
	while n < 60 * 40:
		await get_tree().physics_frame; n += 1
		if z100 == 0 and c.speed > 27.78: z100 = n / 60.0
		if z200 == 0 and c.speed > 55.56: z200 = n / 60.0
	r += " 0-100 %.1fs 0-200 %.1fs top %d km/h side %.2f |" % [z100, z200, c.speed * 3.6, c.position.x]
	c.put(Transform3D(Basis(), Vector3(0, 0.02, 0)), 27.78); c.throttle = 0; await wait(20); var p := c.position; c.brake = 1.0; n = 0; var v0 := c.speed
	while c.speed > 0.6 and n < 1200:
		await get_tree().physics_frame; n += 1
	r += " stop from %d: %.1f m |" % [v0 * 3.6, p.distance_to(c.position)]; c.brake = 0
	c.put(Transform3D(Basis(), Vector3(0, 0.02, 0)), 25.0); await wait(20); c.steer = 1.0; c.throttle = 0.35; var peak := 0.0; var roll := 0.0; var yaw := 0.0
	for i in 360:
		await get_tree().physics_frame
		var lat := absf(c.angular_velocity.y * c.linear_velocity.length()) / 9.81
		if i > 120: peak += lat / 240.0
		roll = maxf(roll, rad_to_deg(acos(clampf(c.global_basis.y.y, -1, 1))))
	r += " corner %.2f g roll %.1f° |" % [peak, roll]
	c.put(Transform3D(Basis(), Vector3(0, 0.02, 0)), 33.0); var beta := 0.0; roll = 0.0
	for i in 720:
		c.throttle = 0.6; c.steer = signf(sin(i / 60.0 * 3.4)); await get_tree().physics_frame; var lv := c.global_basis.inverse() * c.linear_velocity; beta = maxf(beta, rad_to_deg(absf(atan2(lv.x, -lv.z)))); roll = maxf(roll, rad_to_deg(acos(clampf(c.global_basis.y.y, -1, 1))))
	r += " slalom slide %.0f° roll %.0f° at %d km/h |" % [beta, roll, c.speed * 3.6]; c.steer = 0; c.throttle = 0
	w_hit = 0.0; c.crashed.connect(func(s, _a, _o, _dv): w_hit = maxf(w_hit, s)); c.put(Transform3D(Basis(), Vector3(5000, 0.02, 30)), 22.0); await wait(300)
	r += " wall at 79: blow %.1f m/s dents %d health %.2f end y %.2f up %.2f" % [w_hit, c.dents.size(), c.health, c.position.y, c.global_basis.y.y]
	print(r); c.queue_free(); await wait(2)
var w_hit := 0.0
