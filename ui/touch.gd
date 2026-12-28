class_name Touch extends Control
# On-screen controls for phones: left thumb steers, right thumb gas and brake.
var fingers := {}
var font: Font = load("res://assets/fonts/Cairo.ttf")
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; layout_direction = LAYOUT_DIRECTION_LTR
signal stop
var crew := false            # a second person shares the car: they may change places
func spots() -> Dictionary:   # middle, half size (both in screen heights from the nearest side), name
	var h := size.y; var w := size.x; var d := {"up": [Vector2(w - h * 0.17, h * 0.76), h * 0.13, "بنزين"], "down": [Vector2(w - h * 0.45, h * 0.84), h * 0.10, "فرامل"], "nitro": [Vector2(w - h * 0.42, h * 0.60), h * 0.075, "نيترو"], "hand": [Vector2(w - h * 0.66, h * 0.89), h * 0.07, "يد"], "fwd": [Vector2(h * 0.62, h * 0.54), h * 0.07, "قدام"], "back": [Vector2(h * 0.80, h * 0.65), h * 0.07, "ورا"], "horn": [Vector2(h * 0.41, h * 0.50), h * 0.07, "كلاكس"]}
	var top := [["stop", "وقفة"], ["cam", "كاميرا"], ["reset", "رجوع"], ["radio", "راديو"]]; if crew: top.append(["swap", "بدّل"])
	for i in top.size(): d[top[i][0]] = [Vector2(w * 0.5 + (i - (top.size() - 1) * 0.5) * h * 0.125, h * 0.155), h * 0.05, top[i][1]]
	return d
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and e.position.distance_to(spots().stop[0]) < size.y * 0.06: fingers.clear(); Driver.touch = {}; stop.emit(); return
		if e.pressed: fingers[e.index] = [e.position, e.position]
		else: fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index): fingers[e.index][1] = e.position
	else: return
	var t := {}; var s := spots()
	for f in fingers.values():
		var hit := false
		for k in s:
			if (f[1] as Vector2).distance_to(s[k][0]) < s[k][1] * 1.25: t[k] = 1.0; hit = true
		if not hit and f[0].x < size.x * 0.45: t["steer"] = clampf((f[1].x - f[0].x) / (size.y * 0.16), -1, 1)
	Driver.touch = t; queue_redraw()
func _exit_tree() -> void: Driver.touch = {}
func _draw() -> void:
	var s := spots()
	for k in s: draw_circle(s[k][0], s[k][1], Color(1, 0.78, 0.3, 0.55) if Driver.touch.has(k) else Color(0.03, 0.03, 0.04, 0.34)); draw_arc(s[k][0], s[k][1], 0, TAU, 40, Color(1, 1, 1, 0.45), 2.5, true); draw_string(font, s[k][0] + Vector2(-s[k][1], s[k][1] * 0.2), s[k][2], HORIZONTAL_ALIGNMENT_CENTER, s[k][1] * 2, int(s[k][1] * 0.45), Color(1, 1, 1, 0.8))
	var o := Vector2(size.y * 0.28, size.y * 0.78); draw_arc(o, size.y * 0.15, 0, TAU, 40, Color(1, 1, 1, 0.18), 5); draw_circle(o + Vector2(Driver.touch.get("steer", 0.0) * size.y * 0.15, 0), size.y * 0.055, Color(1, 1, 1, 0.35))
