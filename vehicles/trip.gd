class_name Trip extends Node3D
# What oil, nails, water and smoke do to a car: 1.5 seconds in which the car, not the driver, decides.
# oil = one full spin; nails = a tyre bursts and drags the car to its side; water = it floats and fishtails;
# smoke = the engine chokes, bucks and backfires. On other computers only the visible part runs (the movement arrives by itself).
const LONG := 1.5
var car: Car
var kind := ""
var t := 99.0
var way := 1.0                  # -1 left, 1 right
var base := 0.0                 # heading when it started
var jets := {}
var pops := 0
func on() -> bool: return t < LONG
static func hit(c: Car, kind_: String, way_: float) -> void:
	if not c.trip: c.trip = Trip.new(); c.trip.car = c; c.add_child(c.trip)
	c.trip.start(kind_, way_)
func start(kind_: String, way_: float) -> void:
	stop(); edge = 0.0; kind = kind_; way = way_; t = 0.0; pops = 0; var v := car.linear_velocity
	base = atan2(-v.x, -v.z) if v.length() > 4.0 else car.global_rotation.y
	match kind:
		"oil":
			for i in [2, 3]: _jet("o%d" % i, Fx.cloud(Color(0.78, 0.77, 0.76), 60, 1.6, 0.6, 3.2, 0.42), car.wheels[i].at - Vector3(0, 0.25, 0))
			_jet("drops", Fx.spray(Color(0.015, 0.012, 0.012), 110, 0.7, 0.05, 5.0), Vector3(0, 0.12, 0))
		"nails":
			var w: Car.Wheel = car.wheels[_corner()]; var at := car.to_global(w.at); car.flat = _corner()
			Fx.once(car.get_parent(), at, Fx.bits(Color(0.02, 0.02, 0.022), 40, 1.3, Vector3(0.11, 0.02, 0.06), 9.0), 1.6); Fx.once(car.get_parent(), at, Fx.cloud(Color(0.6, 0.58, 0.55), 26, 0.9, 0.5, 2.4, 0.5), 1.4)
			var sp := Fx.sparks(); sp.amount = 260; _jet("sparks", sp, w.at - Vector3(0, w.r * 0.85, 0)); _jet("rub", Fx.cloud(Color(0.5, 0.5, 0.5), 40, 1.1, 0.35, 1.8, 0.35), w.at - Vector3(0, w.r * 0.7, 0))
		"water":
			for i in 4:
				var s := signf(car.wheels[i].at.x); var p := Fx.spray(Color(0.86, 0.92, 0.96), 260, 0.75, 0.024, 9.0); (p.process_material as ParticleProcessMaterial).direction = Vector3(s * 1.0, 0.75, 0.25); (p.process_material as ParticleProcessMaterial).spread = 24; _jet("w%d" % i, p, car.wheels[i].at - Vector3(0, 0.22, 0))
				var m := Fx.cloud(Color(0.88, 0.93, 0.96), 34, 0.8, 0.6, 2.8, 0.34); m.process_material.direction = Vector3(s, 0.8, 0.2); m.process_material.initial_velocity_max = 6.0; m.process_material.initial_velocity_min = 3.0; _jet("m%d" % i, m, car.wheels[i].at)
		"melon":
			Fx.once(car.get_parent(), car.to_global(Vector3(-way * car.size.x * 0.5, 0.8, 0)), Fx.bits(Color(0.80, 0.05, 0.06), 50, 1.2, Vector3(0.07, 0.05, 0.07), 7.0), 1.5)
			if not car.remote: car.linear_velocity += Vector3(cos(base), 0, -sin(base)) * way * 5.5
		"smoke":
			var p := Fx.cloud(Color(0.13, 0.13, 0.14), 200, 1.3, 0.8, 3.4, 1.0); p.process_material.initial_velocity_min = 1.5; p.process_material.initial_velocity_max = 3.6; _jet("hood", p, Vector3(0, car.size.y * 0.62, -car.size.z * 0.36))
			_jet("pipe", Fx.cloud(Color(0.05, 0.05, 0.055), 120, 1.2, 0.5, 3.2, 1.0), preload("res://visual/exhaust.gd").mouths(car.body, car.size)[0])
			var f := Fx.flame(); _jet("fire", f, preload("res://visual/exhaust.gd").mouths(car.body, car.size)[0]); f.emitting = false
func _corner() -> int: return 0 if way < 0 else 1
# oil smoke stays behind on the road; the rest comes along with the car and is blown back by the wind
const WIND := {"nails": 9.0, "water": 11.0, "smoke": 4.5}
var edge := 0.0                 # set by the race near the side of the road: 1 left, -1 right
func _jet(n: String, p: GPUParticles3D, at: Vector3) -> void:
	if WIND.has(kind) and not n in ["fire", "sparks"]: p.local_coords = true; (p.process_material as ParticleProcessMaterial).gravity += Vector3(0, 0, WIND[kind])
	car.add_child(p); p.position = at; p.emitting = true; jets[n] = p
func stop() -> void:
	t = 99.0
	for p: GPUParticles3D in jets.values(): p.emitting = false; var e := p.create_tween(); e.tween_interval(p.lifetime + 0.2); e.tween_callback(p.queue_free)
	jets.clear()
func _process(_d: float) -> void:
	if on() and kind == "smoke" and jets.has("fire"):   # three backfires
		var n := int(t / 0.42) + 1; jets.fire.emitting = fmod(t, 0.42) < 0.12
		if n > pops: pops = n; car.popped.emit()
func _physics_process(d: float) -> void:
	if t >= LONG: return
	t += d
	if t >= LONG: stop(); return
	if not car.remote: _move(d)
# the car turns to wanted headings while the tyres hardly hold, so it keeps travelling the way it was going
func _face(want: float, hold: float) -> void:
	var gap := angle_difference(car.global_rotation.y, want); var w := car.angular_velocity; w.y = lerpf(w.y, clampf(gap * 14.0, -11.0, 11.0), hold); car.angular_velocity = w
func _move(d: float) -> void:
	var x := t / LONG; var v := car.linear_velocity; var fast := clampf(v.length() / 14.0, 0.0, 1.0); var ease_ := x * x * (3.0 - 2.0 * x)
	if edge != 0.0:   # it may slide, but not off the road
		var out := -car.global_basis.x if kind != "oil" else Vector3(-cos(base), 0, sin(base)); out *= edge; car.apply_central_force(-out * car.mass * (4.0 + maxf(0.0, v.dot(out)) * 5.0)); base += edge * -0.10 * d
		if kind == "nails": way = edge
	match kind:
		"melon": _face(base - way * 0.30 * sin(minf(x * 1.6, 1.0) * PI) * fast, 0.4)
		"oil": _face(base - way * TAU * ease_ - way * TAU * 6.0 * x * (1.0 - x) / LONG / 14.0, 0.7); car.linear_velocity = v * (1.0 - 0.22 * d)
		"nails":   # pulls hard to the burst side and shudders on the rim
			_face(base - way * 0.17 * sin(x * PI) * fast + sin(t * 44.0) * 0.02, 0.4); car.apply_torque(car.global_basis.z * sin(t * 57.0) * car.mass * 3.6 * fast); car.apply_central_force(-v.normalized() * car.mass * 3.4 * fast)
		"water": _face(base - way * 0.62 * sin(x * TAU) * fast * (1.0 - x * 0.35), 0.45)
		"smoke":
			_face(base - way * 0.045 * sin(t * 9.0) * fast, 0.25); var beat := sin(t * TAU * 3.6)
			car.apply_central_force(car.global_basis.z * car.mass * (beat * 6.5 + 2.0) * fast); car.apply_torque(car.global_basis.x * -beat * car.mass * 3.2 * fast)
