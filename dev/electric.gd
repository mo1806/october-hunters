extends Node3D
# The electric car (ID.6): silent, one gear, locked at 160 with nitro, parts and downhill too. Headless with --fixed-fps 60. Must print ELECTRIC bad=0.
var bad := 0
func ok(b: bool, what: String) -> void:
	print(("ok   " if b else "BAD  ") + what); bad += int(not b)
func _ready() -> void:
	Prefs.save_off = true; var C = preload("res://visual/custom.gd")
	for tilt in [0.0, 0.05]:
		var g := StaticBody3D.new(); var c := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(400, 10, 30000); c.shape = gb; g.add_child(c); add_child(g); g.rotation.x = -tilt; g.position = Vector3(1000.0 * signf(tilt), -5, 0)
	var runs := []
	for way in [["real", false, false, 0.0], ["real nitro", false, true, 0.0], ["arcade", true, false, 0.0], ["arcade nitro", true, true, 0.0], ["all parts nitro", false, true, 0.0], ["downhill 5%", false, false, 0.05]]:
		var k := Car.make("id6", Color.RED); add_child(k); k.easy = way[1]
		if way[0] == "all parts nitro": C.apply(k, C.normalize(C.PACKS[7]), 100)
		k.put(Transform3D(Basis(Vector3.RIGHT, -way[3]), Vector3(runs.size() * 30 + (1000.0 if way[3] > 0.0 else 0.0), 0.3, 0))); runs.append([way, k, 0.0, 0.0, 1])
	var petrol := Car.make("swift", Color.RED); add_child(petrol); petrol.put(Transform3D(Basis(), Vector3(-40, 0.3, 0)))
	var voices := []
	for k in [runs[0][1], petrol]:
		k.set_meta("custom", C.normalize({"engine": 3, "whistle": 3, "burble": 3})); var v := Voice.new(); v.car = k; k.add_child(v); voices.append(v)
	for i in 120: await get_tree().physics_frame
	ok(runs[0][1].rpm < 5.0, "stands still: motor at %d revs" % runs[0][1].rpm)
	for n in 60 * 45:
		for r in runs: r[1].throttle = 1.0; r[1].nitro = 1.0; r[1].nitro_on = r[0][2]
		petrol.throttle = 1.0
		await get_tree().physics_frame
		for r in runs:
			r[3] = maxf(r[3], r[1].speed * 3.6); r[4] = maxi(r[4], r[1].gear)
			if r[2] == 0.0 and r[1].speed > 27.78: r[2] = n / 60.0
	for r in runs: ok(r[3] > 155.0 and r[3] < 161.0 and r[4] == 1, "%-16s 0-100 %.1f  top %.1f  gear %d shown %s" % [r[0][0], r[2], r[3], r[4], r[1].gear_name()])
	var loud := func(v: Voice) -> bool: return v.eng.any(func(p): return p.stream != null) or v.mixer != null
	ok(not loud.call(voices[0]), "electric: no engine sound at all"); ok(loud.call(voices[1]), "petrol car still has its engine")
	ok(voices[0].skid.stream != null and voices[0].wind.stream != null, "tyres and wind stay")
	var k: Car = runs[0][1]; k.throttle = 0.0; k.brake = 1.0
	for i in 60 * 14: await get_tree().physics_frame
	ok(k.gear == -1 and k.speed < -5.0 and k.speed > -15.0, "reverses: %s %.0f km/h" % [k.gear_name(), k.speed * 3.6])
	Prefs.d.car = "gentra"; Prefs.d.trims = {"gentra": {"rim": 3}}; Prefs.d.parts = {"gentra": "s_rim3"}; Wallet.own(["gentra"], true); Prefs.moved(); Prefs.sane()   # the Optra 2013 is out of the game
	ok(not Garage.SPECS.has("gentra") and Wallet.has("lacetti") and Prefs.d.car == "lacetti" and Prefs.d.trims.has("lacetti") and Prefs.d.parts.get("lacetti") == "s_rim3", "who had the Optra 2013 has the Optra Sport, with its look")
	print("ELECTRIC bad=", bad); get_tree().quit()
