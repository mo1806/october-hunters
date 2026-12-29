class_name Chase extends Camera3D
# Follows a car: far, near, bonnet and driver's eye views; opens up with speed, shakes on impact.
var target: Car
var driver: Node
var yaw := 0.0
var aboard := false             # a remote passenger: sees from the other seat
var look := Vector2.ZERO        # the passenger's own eyes: to the left, up, in radians from the nose of the car. All the way round
var window := false             # out of the window
var outside := false            # sees the car from outside instead, and walks around it
var out_ := 0.0                 # how far out the head is by now
func sit_down() -> void: look = Vector2.ZERO; window = false; outside = false; out_ = 0.0
func turn(by: Vector2) -> void: look = Vector2(wrapf(look.x + by.x, -PI, PI), clampf(look.y + by.y, -1.25, 1.25))
func within() -> bool: return (not outside and target.mate != null) if aboard else (driver.view if driver else Prefs.d.view) == 3
var kick := 0.0
var t := 0.0
var spot := Vector3.ZERO
var sway := 0.0
func _ready() -> void: near = 0.05; far = 5000.0; fov = 62; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; target.crashed.connect(func(s, _a, _o, _d): kick = minf(1.4, kick + s * 0.10))
func watch(c: Car) -> void: target = c; aboard = false; driver = null; c.crashed.connect(func(s, _a, _o, _d): kick = minf(1.4, kick + s * 0.10))
func _process(d: float) -> void:
	if not is_instance_valid(target): return
	t += d; kick = maxf(0.0, kick - d * 2.6 * maxf(kick, 0.25)); var x := target.get_global_transform_interpolated(); var v := target.linear_velocity; var fast := clampf(v.length() / 70.0, 0, 1); var view: int = driver.view if driver else Prefs.d.view; var back: bool = driver.look_back if driver else false
	var head := atan2(x.basis.z.x, x.basis.z.z); var flat := Vector3(v.x, 0, v.z)
	if flat.length() > 5.0 and target.trip and target.trip.on(): head = atan2(-flat.x, -flat.z)   # the car spins, the view does not
	elif flat.length() > 5.0 and flat.normalized().dot(-x.basis.z) > 0.2: head = lerp_angle(head, atan2(-flat.x, -flat.z), 0.55)
	yaw = lerp_angle(yaw, head, 1.0 - exp(-d * 7.0)) if absf(angle_difference(yaw, head)) < 2.0 else head
	if target.trip and target.trip.on(): kick = maxf(kick, {"nails": 0.75, "smoke": 0.45, "water": 0.15}.get(target.trip.kind, 0.1))
	var shake := Vector3(sin(t * 61.0), sin(t * 73.0 + 1.0), sin(t * 53.0 + 2.0)) * (kick * 0.07 + fast * fast * 0.004)
	if aboard: view = 3 if within() else 0
	if view == 3 and not target.pilot: view = 2
	if view < 2:
		var b := Basis(Vector3.UP, yaw + (PI if back else 0.0) + (look.x if aboard else 0.0)); var z: float = [5.7, 4.5][view]; var y: float = [1.85, 1.35][view]
		if target.spec.get("closed", false): z += 1.4; y += 0.75
		sway = lerpf(sway, clampf(-target.angular_velocity.y * 0.55, -0.6, 0.6), 1.0 - exp(-d * 4.0))
		if aboard: y = clampf(y - sin(look.y) * z, 0.45, z); z *= maxf(0.35, cos(look.y))
		var at := x.origin + b * Vector3(sway, y, z + fast * 0.5); var q := PhysicsRayQueryParameters3D.create(x.origin + Vector3.UP * 1.5, at, 1); var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h: at = h.position + (x.origin + Vector3.UP * 1.5 - h.position).normalized() * 0.3
		global_position = at + shake; look_at(x.origin + b * Vector3(0, 0.95 + (maxf(0.0, look.y) * 3.0 if aboard else 0.0), -4.5) + shake * 0.5); rotate_object_local(Vector3.BACK, -sway * 0.05); fov = lerpf(fov, 58.0 + fast * 24.0 + (7.0 if target.nitro_on else 0.0), 1.0 - exp(-d * 5.0))
	elif view == 2:
		var b := x.basis.orthonormalized() * Basis(Vector3.UP, PI if back else 0.0); global_transform = Transform3D(b, x * Vector3(0, target.size.y * 0.72, -target.size.z * 0.24) + shake * 0.4); fov = lerpf(fov, 66.0 + fast * 18.0, 1.0 - exp(-d * 5.0))
	else: _inside(d, x, v, fast, back, shake)
# From the driver's (or passenger's) own eyes: the head leans with the car, looks into the corner and over the shoulder.
var turn_ := 0.0
var nod := 0.0
func _inside(d: float, x: Transform3D, v: Vector3, fast: float, back: bool, shake: Vector3) -> void:
	var who: Person = target.mate if aboard and target.mate else target.pilot
	if not who: return
	if aboard: _beside(d, x, who, fast, shake); return
	var e := x * (target.body.transform * (who.transform * who.eye())); var b := x.basis.orthonormalized(); var slip := 0.0; var lv := b.inverse() * v
	if v.length() > 6.0 and lv.z < 0: slip = clampf(atan2(-lv.x, -lv.z), -0.5, 0.5)
	var want := slip * 0.55 - target.steer_now * 0.45
	if back: want = PI * 0.88 * (-1.0 if who == target.pilot else 1.0)
	turn_ = lerpf(turn_, want, 1.0 - exp(-d * (12.0 if back else 5.0))); nod = lerpf(nod, clampf(who.sway.y * 0.035, -0.05, 0.05), 1.0 - exp(-d * 6.0))
	var lean := clampf(-who.sway.x * 0.03, -0.05, 0.05); global_transform = Transform3D(b * Basis.from_euler(Vector3(-0.085 + nod, turn_, lean)), e + b * Vector3(0, -0.01, -0.11) + shake * 0.22); fov = lerpf(fov, 68.0 + fast * 8.0, 1.0 - exp(-d * 5.0))
# The passenger's head turns freely; inside it keeps clear of the seat, outside there is nothing in the way.
func _beside(d: float, x: Transform3D, who: Person, fast: float, shake: Vector3) -> void:
	out_ = lerpf(out_, who.ledge, 1.0 - exp(-d * 10.0)); var round_ := 0.5 - 0.5 * cos(look.x); var head: Vector3 = who.eye() - Vector3(0, 0, 0.10)   # own space of the person, face to +z
	var turn := Basis(Vector3.UP, look.x); var front := lerpf(lerpf(0.21, 0.13, round_) * (1.0 + 0.7 * minf(0.0, sin(look.x))), 0.12, out_)
	head += turn * Vector3(0, 0, front) + Vector3(0.26 * round_ * round_ * (1.0 - out_), 0.02 * out_, (0.10 * round_ + 0.13 * maxf(0.0, -sin(look.x))) * (1.0 - out_))
	var e := x * (target.body.transform * (who.transform * head)); var b := x.basis.orthonormalized()
	nod = lerpf(nod, clampf(who.sway.y * 0.035, -0.05, 0.05), 1.0 - exp(-d * 6.0)); var lean := clampf(-who.sway.x * 0.03, -0.05, 0.05)
	global_transform = Transform3D(b * Basis(Vector3.BACK, lean) * Basis.from_euler(Vector3(look.y - 0.05 + nod, look.x, 0)), e + shake * (0.22 + 0.3 * out_)); fov = lerpf(fov, 72.0 + fast * 8.0, 1.0 - exp(-d * 5.0))
