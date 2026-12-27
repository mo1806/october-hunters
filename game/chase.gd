class_name Chase extends Camera3D
# Follows a car: far, near, bonnet and driver's eye views; opens up with speed, shakes on impact.
var target: Car
var driver: Node
var yaw := 0.0
var kick := 0.0
var t := 0.0
var spot := Vector3.ZERO
var sway := 0.0
func _ready() -> void: near = 0.06; far = 5000.0; fov = 62; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; target.crashed.connect(func(s, _a, _o, _d): kick = minf(1.4, kick + s * 0.10))
func _process(d: float) -> void:
	if not is_instance_valid(target): return
	t += d; kick = maxf(0.0, kick - d * 2.6 * maxf(kick, 0.25)); var x := target.get_global_transform_interpolated(); var v := target.linear_velocity; var fast := clampf(v.length() / 70.0, 0, 1); var view: int = driver.view if driver else 0; var back: bool = driver.look_back if driver else false
	var head := atan2(x.basis.z.x, x.basis.z.z); var flat := Vector3(v.x, 0, v.z)
	if flat.length() > 5.0 and flat.normalized().dot(-x.basis.z) > 0.2: head = lerp_angle(head, atan2(-flat.x, -flat.z), 0.55)
	yaw = lerp_angle(yaw, head, 1.0 - exp(-d * 7.0)) if absf(angle_difference(yaw, head)) < 2.0 else head
	var shake := Vector3(sin(t * 61.0), sin(t * 73.0 + 1.0), sin(t * 53.0 + 2.0)) * (kick * 0.07 + fast * fast * 0.004)
	if view < 2:
		var b := Basis(Vector3.UP, yaw + (PI if back else 0.0)); var z: float = [5.7, 4.5][view]; var y: float = [1.85, 1.35][view]
		sway = lerpf(sway, clampf(-target.angular_velocity.y * 0.55, -0.6, 0.6), 1.0 - exp(-d * 4.0))
		var at := x.origin + b * Vector3(sway, y, z + fast * 0.5); var q := PhysicsRayQueryParameters3D.create(x.origin + Vector3.UP * 1.5, at, 1); var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h: at = h.position + (x.origin + Vector3.UP * 1.5 - h.position).normalized() * 0.3
		global_position = at + shake; look_at(x.origin + b * Vector3(0, 0.95, -4.5) + shake * 0.5); rotate_object_local(Vector3.BACK, -sway * 0.05); fov = lerpf(fov, 58.0 + fast * 24.0 + (7.0 if target.nitro_on else 0.0), 1.0 - exp(-d * 5.0))
	else:
		var l := Vector3(0, target.size.y * 0.80, -target.size.z * 0.17) if view == 2 else Vector3(-0.34, target.size.y * 0.78, 0.12)
		if view == 2: l = Vector3(0, target.size.y * 0.72, -target.size.z * 0.24)
		var b := x.basis.orthonormalized() * Basis(Vector3.UP, PI if back else 0.0); global_transform = Transform3D(b, x * l + shake * 0.4); fov = lerpf(fov, 66.0 + fast * 18.0, 1.0 - exp(-d * 5.0))
