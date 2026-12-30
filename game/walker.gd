extends CharacterBody3D
# Somebody who got out of the car, in a place where friends meet. The own one walks by keys, the others follow what their computer says.
# Cars go through nobody's day: a walker is stopped by cars and walls, but no car ever feels a walker.
const WALK := 1.7
const RUN := 4.4
var body: Person
var mine := false
var tag: Label3D
var facing := 0.0
var wish := Vector3.ZERO         # own: where to and how fast, metres a second
var goal := Vector3.ZERO         # others: the last word from their computer, carried on
var goal_v := Vector3.ZERO
var age := 0.0
func build(look: String, name_: String, font: Font, own: bool) -> void:
	mine = own; collision_layer = 0; collision_mask = 1 | 2 | 4 if own else 0; floor_max_angle = 0.9; floor_snap_length = 0.3; safe_margin = 0.02
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.27; s.height = 1.72; c.shape = s; c.position.y = 0.87; add_child(c)
	body = Person.make(look if Person.LOOKS.has(look) else "sport", false); body.stands = true; body.gait = 0.0; add_child(body)
	if own: return
	tag = Label3D.new(); tag.text = name_; tag.font = font; tag.font_size = 48; tag.pixel_size = 0.0042; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.position.y = 2.02; tag.modulate = Color(1, 0.9, 0.6); tag.outline_size = 10; tag.visibility_range_end = 60; add_child(tag)
func stand(p: Vector3, yaw: float) -> void: global_position = p; facing = yaw; rotation.y = yaw; velocity = Vector3.ZERO; goal = p; goal_v = Vector3.ZERO; reset_physics_interpolation()
func strike(k: int) -> void: body.hails = k == 4; body.stance = k if k < 4 else 0   # arms down, phone, hips, crossed, a wave
func pose() -> int: return 4 if body.hails else body.stance
func pack() -> Array: return [true, global_position, facing, velocity, pose()]
func take(p: Vector3, yaw: float, v: Vector3, k: int, late: float) -> void: goal = p + v * late; goal_v = v; facing = yaw; age = 0.0; if k != pose(): strike(k)
func _physics_process(d: float) -> void:
	if mine:
		var v := Vector3(velocity.x, 0, velocity.z).move_toward(wish, d * 14.0); velocity = Vector3(v.x, velocity.y - 9.8 * d if not is_on_floor() else -0.5, v.z); move_and_slide(); var real := get_real_velocity(); real.y = 0.0
		if wish.length() > 0.2: facing = atan2(wish.x, wish.z)
		body.pace = minf(real.length(), v.length())   # against a wall the legs stand still
	else:
		age += d
		if age > 0.4: goal_v *= exp(-d * 6.0)
		goal += goal_v * d; var gap := goal - global_position
		if gap.length() > 4.0: global_position = goal; reset_physics_interpolation()
		else: global_position += goal_v * d + gap * (1.0 - exp(-d * 10.0))
		body.pace = Vector2(goal_v.x, goal_v.z).length()
	rotation.y = lerp_angle(rotation.y, facing, 1.0 - exp(-d * 11.0))
