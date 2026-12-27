extends Node3D
# Live view: the car drives the real corridor by itself.
# 1-4 camera, left/right look around, up/down speed, Space next landmark, F full screen, Esc quit.
var w: Node3D
var car: Node3D
var s := 120.0
var speed := 30.0
var view := 0
var yaw := 0.0
var wheels: Array[Node3D] = []
var info := Label.new()
const OFF := -1.8
const VIEWS := [[Vector3(0.2, 1.9, 7.4), Vector3(-1.2, 1.7, -14), 60.0], [Vector3(-4.6, 0.85, -5.2), Vector3(-0.2, 0.6, -0.2), 42.0], [Vector3(0, 0.97, -0.38), Vector3(0, 0.90, -20), 70.0], [Vector3(9, 26, 34), Vector3(-10, 0, -50), 58.0]]
const STOPS := [["Mall of Arabia", 130.0], ["Dahshur flyover", 880.0], ["The ISLE + Juhayna bend", 1190.0], ["Nile University station", 1400.0], ["Galleria 40", 3170.0], ["Arkan Plaza + Crowne Plaza", 3640.0], ["Housing authority", 4020.0], ["Sheikh Zayed station", 5320.0], ["Hyper One", 5600.0]]
func _ready() -> void:
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	get_viewport().scaling_3d_scale = 0.77
	w = load("res://world/corridor.tscn").instantiate()
	add_child(w)
	car = w.get_node("Car")
	for n in ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]:
		var x: Node3D = car.find_child(n, true, false)
		if x: wheels.append(x)
	# moving a probe re-renders it six times, so one still probe serves the whole drive
	for p in w.find_children("*", "ReflectionProbe", true, false): p.size = Vector3(16000, 60, 16000)
	info.position = Vector2(24, 18); info.add_theme_font_size_override("font_size", 22)
	add_child(info)
func _process(d: float) -> void:
	speed = clampf(speed + Input.get_axis("ui_down", "ui_up") * 14.0 * d, 0.0, 60.0)
	s += speed * d
	if s > 5860.0: s = 120.0
	var here: Vector3 = w.at(s, OFF, 0.10); var dir: Vector3 = w.at(s + 4.0, OFF) - w.at(s - 4.0, OFF); var h := atan2(-dir.x, -dir.z)
	car.transform = Transform3D(Basis(Vector3.UP, h + PI), here)
	for x in wheels: x.rotate_object_local(Vector3.RIGHT, speed * d / 0.384)
	yaw = lerpf(yaw, Input.get_axis("ui_right", "ui_left") * 1.3, 1.0 - exp(-4.0 * d))
	var v: Array = VIEWS[view]; var b := Basis(Vector3.UP, h + yaw)
	w.cam.position = here + b * (v[0] as Vector3); w.cam.look_at(here + b * (v[1] as Vector3)); w.cam.fov = v[2]
	var near := ""
	for q: Array in STOPS:
		if s >= q[1]: near = q[0]
	info.text = "October Hunters   %d km/h   %.1f / 5.9 km   %s   %d fps\n[Space] next landmark  [1-4] camera  [arrows] look / speed  [F] full screen  [Esc] quit" % [speed * 3.6, s / 1000.0, near, Engine.get_frames_per_second()]
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed: return
	if e.keycode >= KEY_1 and e.keycode <= KEY_4: view = e.keycode - KEY_1
	if e.keycode == KEY_SPACE:
		for q: Array in STOPS + [["", 5860.0 + 130.0]]:
			if q[1] > s + 1.0: s = q[1] if q[1] < 5860.0 else 130.0; break
	if e.keycode == KEY_F: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e.keycode == KEY_ESCAPE: get_tree().quit()
