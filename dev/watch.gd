extends Node3D
# Live view: the car drives the stretch by itself. 1-4 camera, arrows look around, F full screen, Esc quit.
var w: Node3D
var car: Node3D
var start: Vector3
var dist := 0.0
var view := 0
var yaw := 0.0
var wheels: Array[Node3D] = []
var info := Label.new()
const VIEWS := [[Vector3(0.2, 1.75, 7.0), Vector3(-0.6, 1.2, -12), 58.0], [Vector3(-4.6, 0.85, -5.2), Vector3(-0.2, 0.6, -0.2), 42.0], [Vector3(0, 0.97, -0.38), Vector3(0, 0.80, -20), 70.0], [Vector3(5.2, 3.6, 13.0), Vector3(-7, 3.0, -40), 52.0]]
func _ready() -> void:
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	get_viewport().scaling_3d_scale = 0.77
	w = load("res://world/stretch.tscn").instantiate()
	add_child(w)
	car = w.get_node("Car"); start = car.position
	for n in ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]:
		var x: Node3D = car.find_child(n, true, false)
		if x: wheels.append(x)
	# moving a probe re-renders it six times, so one still probe covers the whole drive
	for p in w.find_children("*", "ReflectionProbe", true, false): p.size = Vector3(60, 24, 800)
	info.position = Vector2(24, 18); info.add_theme_font_size_override("font_size", 22)
	add_child(info)
func _process(d: float) -> void:
	dist = fmod(dist + 22.0 * d, 300.0)
	car.position = start + Vector3(0, 0, 20.0 - dist)
	for x in wheels: x.rotate_object_local(Vector3.RIGHT, 22.0 * d / 0.384)
	yaw = lerpf(yaw, Input.get_axis("ui_right", "ui_left") * 1.3, 1.0 - exp(-4.0 * d))
	var v: Array = VIEWS[view]
	var piv := car.position
	w.cam.position = piv + (v[0] as Vector3).rotated(Vector3.UP, yaw)
	w.cam.look_at(piv + (v[1] as Vector3).rotated(Vector3.UP, yaw))
	w.cam.fov = v[2]
	info.text = "October Hunters   80 km/h   %d fps   [1-4] camera  [arrows] look  [F] full screen  [Esc] quit" % Engine.get_frames_per_second()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed: return
	if e.keycode >= KEY_1 and e.keycode <= KEY_4: view = e.keycode - KEY_1
	if e.keycode == KEY_F: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e.keycode == KEY_ESCAPE: get_tree().quit()
