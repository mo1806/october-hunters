class_name Touch extends Control
# On-screen controls for phones. Four ways to steer, gas by hand or by itself, any size, either hand.
signal stop
const WAYS := ["عصاية", "زراير", "دركسيون", "ميل الموبايل"]
const SIZES := ["صغير", "عادي", "كبير"]
const FEELS := ["هادي", "عادي", "سريع"]
static var lean := Vector3.INF     # the checks put a leaning phone here
static var rider := false          # we sit beside the driver on another phone: look around, throw, lean out, change places
static var swipe := Vector2.ZERO  # how far a passenger's finger moved on the glass since somebody asked
var blind := 0.0                  # seconds without any word from the tilt sensors
var fingers := {}
var font: Font = load("res://assets/fonts/Cairo.ttf")
var crew := false                 # a second person shares the car: they may change places
var angle := 0.0                  # of the steering wheel on the glass
var gripped := -1                 # finger that holds it
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; layout_direction = LAYOUT_DIRECTION_LTR
func _exit_tree() -> void: Driver.touch = {}; rider = false; swipe = Vector2.ZERO
func clear() -> void: fingers.clear(); gripped = -1; angle = 0.0; Driver.touch = {}
func feel() -> float: return [0.7, 1.0, 1.4][Prefs.d.touch_feel]
func big() -> float: return [0.85, 1.0, 1.18][Prefs.d.touch_size]
func side(x: float) -> float: return size.x - x if Prefs.d.touch_flip else x
func unit() -> float: return minf(size.y, size.x / 1.5)   # a squarer glass is measured by its width
func way_() -> int: return 0 if Prefs.d.touch_way == 3 and blind > 1.5 else Prefs.d.touch_way   # no tilt sensor in this phone: the stick
func hub() -> Vector2: return Vector2(side(unit() * 0.29), size.y - unit() * 0.265)
func rim() -> float: return unit() * 0.195 * lerpf(1.0, big(), 0.6)
func spots() -> Dictionary:   # name -> middle, half size, words
	var h := unit(); var w := size.x; var b := big(); var way := way_(); var d := {}; var own: bool = Prefs.d.touch_gas
	if rider:
		d["fwd"] = [Vector2(w - h * 0.17, size.y - h * 0.24), h * 0.13 * b, "ارمي"]; d["win"] = [Vector2(w - h * 0.45, size.y - h * 0.16), h * 0.10 * b, "الشباك"]
		if Prefs.d.touch_flip: for k in d: d[k][0].x = w - d[k][0].x
		for q in [["stop", "وقفة", -0.14], ["cam", "كاميرا", 0.0], ["swap", "بدّل", 0.14]]: d[q[0]] = [Vector2(w * 0.5 + q[2] * h, h * 0.155), h * 0.055, q[1]]
		if Items.on: d["next"] = _next()
		else: d.erase("fwd")
		return d
	if not own: d["up"] = [Vector2(w - h * 0.17, h * 0.76), h * 0.13 * b, "بنزين"]
	d["down"] = [Vector2(w - h * 0.17, h * 0.76), h * 0.13 * b, "فرامل"] if own else [Vector2(w - h * 0.45, h * 0.84), h * 0.10 * b, "فرامل"]
	d["nitro"] = [Vector2(w - h * 0.42, h * 0.60), h * 0.075 * b, "نيترو"]; d["hand"] = [Vector2(w - h * (0.45 if own else 0.67), h * (0.84 if own else 0.89)), h * 0.07 * b, "يد"]
	if way == 0: d["fwd"] = [Vector2(h * 0.62, h * 0.54), h * 0.07 * b, "قدام"]; d["back"] = [Vector2(h * 0.80, h * 0.65), h * 0.07 * b, "ورا"]; d["horn"] = [Vector2(h * 0.41, h * 0.50), h * 0.07 * b, "كلاكس"]
	elif way == 3: d["fwd"] = [Vector2(h * 0.16, h * 0.80), h * 0.085 * b, "قدام"]; d["back"] = [Vector2(h * 0.38, h * 0.86), h * 0.085 * b, "ورا"]; d["horn"] = [Vector2(h * 0.34, h * 0.63), h * 0.07 * b, "كلاكس"]
	else: d["fwd"] = [Vector2(h * 0.64, h * 0.54), h * 0.07 * b, "قدام"]; d["back"] = [Vector2(h * 0.74, h * 0.74), h * 0.07 * b, "ورا"]; d["horn"] = [Vector2(h * 0.14, h * 0.47), h * 0.06 * b, "كلاكس"]
	if way == 1: d["left"] = [Vector2(h * 0.15, h * 0.79), h * 0.115 * b, "◄"]; d["right"] = [Vector2(h * (0.15 + 0.26 * maxf(1.0, b)), h * 0.79), h * 0.115 * b, "►"]
	if Prefs.d.touch_flip:
		for k in d: d[k][0].x = w - d[k][0].x
		if way == 1: var l: Vector2 = d.left[0]; d.left[0] = d.right[0]; d.right[0] = l   # left stays left of right
	if not Items.on: d.erase("fwd"); d.erase("back")   # a race without throwing
	for k in d: d[k][0].y += size.y - h   # from the bottom edge
	var top := [["stop", "وقفة"], ["cam", "كاميرا"], ["reset", "رجوع"], ["radio", "راديو"], ["sigl", "◄"], ["flip", "إشارات"], ["sigr", "►"]]; if crew: top.append(["swap", "بدّل"])
	for i in top.size(): d[top[i][0]] = [Vector2(w * 0.5 + (i - (top.size() - 1) * 0.5) * h * 0.125, h * 0.155), h * 0.05, top[i][1]]
	if Items.on: d["next"] = _next()
	return d
func _next() -> Array: return [Vector2(0.345, 0.262) * size.y, size.y * 0.05, "غيّر"]   # beside the plate with the tools
func _input(e: InputEvent) -> void:
	if get_tree().paused or not visible: return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.distance_to(spots().stop[0]) < unit() * 0.06:
			clear(); stop.emit(); return
		if e.pressed:
			fingers[e.index] = [e.position, e.position]
			if way_() == 2 and not rider and gripped < 0 and e.position.distance_to(hub()) < rim() * 1.35 and _under(e.position) == "": gripped = e.index
		else:
			fingers.erase(e.index)
			if e.index == gripped: gripped = -1
	elif e is InputEventScreenDrag and fingers.has(e.index):
		if e.index == gripped:
			var o := hub(); var a: Vector2 = fingers[e.index][1] - o; var b: Vector2 = e.position - o
			if a.length() > rim() * 0.15 and b.length() > rim() * 0.15: angle = clampf(angle + a.angle_to(b), -1.9, 1.9)
		if rider and _under(fingers[e.index][0]) == "": swipe += e.position - fingers[e.index][1]
		fingers[e.index][1] = e.position
	else: return
	_tell()
func _under(p: Vector2) -> String:   # nearest button a finger is on
	var s := spots(); var best := ""; var far := INF
	for k in s:
		var f: float = p.distance_to(s[k][0]) / s[k][1]
		if f < 1.25 and f < far: far = f; best = k
	return best
func _tell() -> void:
	var t := {}; var way := way_()
	for i in fingers:
		if i == gripped: continue
		var f: Array = fingers[i]; var k := _under(f[0] if rider else f[1])   # a passenger's finger stays what it was, however far it wanders
		if k != "": t[k] = 1.0
		elif rider: pass
		elif way == 0 and side(f[0].x) < size.x * 0.45: t["steer"] = clampf((f[1].x - f[0].x) / (unit() * 0.16) * feel(), -1, 1)
	if rider: Driver.touch = t; queue_redraw(); return
	if way == 2 and absf(angle) > 0.02: t["steer"] = clampf(angle / 1.5 * feel(), -1, 1)
	if way == 3: t["steer"] = tilt()
	if Prefs.d.touch_gas and not t.has("down") and not t.has("hand"): t["up"] = 1.0
	Driver.touch = t; queue_redraw()
func tilt() -> float:   # like turning a wheel: how far the phone's side edge points down
	var g := lean if lean != Vector3.INF else Input.get_gravity()
	if g.length() < 1.0: g = Input.get_accelerometer()
	if g.length() < 1.0: return 0.0
	var a := asin(clampf(g.x / g.length(), -1, 1)); return signf(a) * clampf((absf(a) - 0.035) / (0.50 / feel()), 0, 1)
var was_rider := false
func _process(d: float) -> void:
	if get_tree().paused: return
	if rider != was_rider: was_rider = rider; clear(); queue_redraw()   # other buttons now, and a finger still down belongs to the old ones
	if Prefs.d.touch_way == 3: blind = 0.0 if lean != Vector3.INF or Input.get_gravity().length() > 1.0 or Input.get_accelerometer().length() > 1.0 else blind + d
	if way_() == 2 and gripped < 0 and angle != 0.0: angle = move_toward(angle, 0.0, d * (3.0 + absf(angle) * 6.0))
	if Prefs.d.touch_way > 1 or Prefs.d.touch_gas: _tell()
func _draw() -> void:
	var s := spots(); var way := way_() if not rider else -1; var h := unit(); var H := size.y; var x: float = Driver.touch.get("steer", 0.0)
	for k in s:
		var lit: bool = Driver.touch.has(k); draw_circle(s[k][0], s[k][1], Color(1, 0.78, 0.3, 0.55) if lit else Color(0.03, 0.03, 0.04, 0.40)); draw_arc(s[k][0], s[k][1], 0, TAU, 40, Color(1, 1, 1, 0.45), 2.5, true)
		if k in ["left", "right", "sigl", "sigr"]: _arrow(s[k][0], s[k][1] * 0.45 * (-1.0 if k in ["left", "sigl"] else 1.0), Color(0.45, 1.0, 0.5, 0.95) if k.begins_with("sig") else Color(1, 1, 1, 0.85)); continue
		draw_string(font, s[k][0] + Vector2(-s[k][1], s[k][1] * 0.2), s[k][2], HORIZONTAL_ALIGNMENT_CENTER, s[k][1] * 2, int(s[k][1] * 0.45), Color(1, 1, 1, 0.85))
	if way == 0: var o := Vector2(side(h * 0.28), H - h * 0.22); draw_arc(o, h * 0.15, 0, TAU, 40, Color(1, 1, 1, 0.18), 5); draw_circle(o + Vector2(x * h * 0.15, 0), h * 0.055, Color(1, 1, 1, 0.35))
	elif way == 2:
		var o := hub(); var r := rim(); var c := Color(1, 0.78, 0.3, 0.75) if gripped >= 0 else Color(1, 1, 1, 0.50); draw_circle(o, r * 1.08, Color(0.03, 0.03, 0.04, 0.30)); draw_arc(o, r, 0, TAU, 64, Color(0.03, 0.03, 0.04, 0.55), r * 0.24, true); draw_arc(o, r, 0, TAU, 64, c, r * 0.13, true)
		for a in [0.0, PI, PI * 0.5]: var q := Vector2.from_angle(a + angle); draw_line(o + q * r * 0.22, o + q * r * 0.94, c, r * 0.12, true)
		draw_circle(o, r * 0.25, c); var m := Vector2.from_angle(angle - PI * 0.5); draw_line(o + m * r * 0.90, o + m * r * 1.10, Color(1, 0.76, 0.2), r * 0.09, true)
	elif way == 3: var o := Vector2(size.x * 0.5, H - h * 0.07); draw_line(o - Vector2(h * 0.20, 0), o + Vector2(h * 0.20, 0), Color(0.03, 0.03, 0.04, 0.5), h * 0.018, true); draw_line(o, o + Vector2(x * h * 0.20, 0), Color(1, 0.78, 0.3, 0.9), h * 0.018, true); draw_circle(o + Vector2(x * h * 0.20, 0), h * 0.018, Color(1, 1, 1, 0.8))
func _arrow(o: Vector2, r: float, c: Color) -> void: draw_colored_polygon(PackedVector2Array([o + Vector2(r, 0), o + Vector2(-r * 0.7, -absf(r) * 0.9), o + Vector2(-r * 0.7, absf(r) * 0.9)]), c)
