class_name Touch extends Control
# On-screen controls for phones. Four ways to steer, gas by hand or by itself, any size, either hand.
signal stop
const WAYS := ["عصاية", "زراير", "دركسيون", "ميل الموبايل"]
const SIZES := ["صغير", "عادي", "كبير"]
const FEELS := ["هادي", "عادي", "سريع"]
static var lean := Vector3.INF     # the checks put a leaning phone here
static var rider := false          # we sit beside the driver on another phone: look around, throw, lean out, change places
static var swipe := Vector2.ZERO  # how far a passenger's finger moved on the glass since somebody asked
var show_only := false            # the small phone in the settings: only a picture of the buttons
var blind := 0.0                  # seconds without any word from the tilt sensors
var fingers := {}
var font := FontVariation.new()
var talk: Node                    # in an online room: the voices
var crew := false                 # a second person shares the car: they may change places
var angle := 0.0                  # of the steering wheel on the glass
var gripped := -1                 # finger that holds it
func _ready() -> void: font.base_font = load("res://assets/fonts/Cairo.ttf"); font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}; process_mode = Node.PROCESS_MODE_ALWAYS; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; layout_direction = LAYOUT_DIRECTION_LTR
func _exit_tree() -> void: if not show_only: Driver.touch = {}; rider = false; swipe = Vector2.ZERO
func clear() -> void: fingers.clear(); gripped = -1; angle = 0.0; Driver.touch = {}
func feel() -> float: return [0.7, 1.0, 1.4][Prefs.d.touch_feel]
func big() -> float: return [0.68, 0.82, 1.0][Prefs.d.touch_size]
func side(x: float) -> float: return size.x - x if Prefs.d.touch_flip else x
func unit() -> float: return minf(size.y, size.x / 1.5)   # a squarer glass is measured by its width
func way_() -> int: return 0 if Prefs.d.touch_way == 3 and blind > 1.5 else Prefs.d.touch_way   # no tilt sensor in this phone: the stick
func hub() -> Vector2: return Vector2(side(unit() * 0.235), size.y - unit() * 0.225)
func rim() -> float: return unit() * 0.175 * lerpf(1.0, big(), 0.6)
func spots() -> Dictionary:   # name -> middle, half size, words
	var h := unit(); var w := size.x; var b := big(); var way := way_(); var d := {}; var own: bool = Prefs.d.touch_gas
	if rider:
		d["fwd"] = [Vector2(w - h * 0.17, size.y - h * 0.24), h * 0.13 * b, "ارمي"]; d["win"] = [Vector2(w - h * 0.45, size.y - h * 0.16), h * 0.10 * b, "الشباك"]
		if Prefs.d.touch_flip: for k in d: d[k][0].x = w - d[k][0].x
		for q in [["cam", "كاميرا", -0.07], ["swap", "بدّل", 0.07]] + ([["mic", "مايك", 0.21], ["ears", "الكل" if talk.mode() == 2 else "قريب", 0.35]] if talk and talk.net.on else []): d[q[0]] = [Vector2(w * 0.5 + q[2] * h, h * 0.155), h * 0.055, q[1]]
		d["stop"] = _corner()
		if Items.on: d["next"] = _next()
		else: d.erase("fwd")
		return d
	# everything keeps to the two lower corners: the road in the middle stays free
	if not own: d["up"] = [Vector2(w - h * 0.14, h * 0.80), h * 0.13 * b, "بنزين"]
	d["down"] = [Vector2(w - h * 0.14, h * 0.80), h * 0.13 * b, "فرامل"] if own else [Vector2(w - h * 0.36, h * 0.87), h * 0.10 * b, "فرامل"]
	d["nitro"] = [Vector2(w - h * 0.345, h * 0.66), h * 0.075 * b, "نيترو"]; d["hand"] = [Vector2(w - h * (0.36 if own else 0.53), h * (0.87 if own else 0.91)), h * 0.07 * b, "يد"]
	d["fwd"] = [Vector2(w - h * 0.24, h * 0.535), h * 0.065 * b, "قدام"]; d["back"] = [Vector2(w - h * 0.10, h * 0.535), h * 0.065 * b, "ورا"]   # over the gas, under the speed
	d["horn"] = [Vector2(h * 0.13, h * 0.60), h * 0.055 * b, "كلاكس"]
	if way == 2: d["horn"] = [Vector2(h * 0.235, h * 0.775), rim() * 0.30, "كلاكس"]   # in the middle of the wheel, as in a car
	if way == 3: d["fwd"] = [Vector2(h * 0.12, h * 0.84), h * 0.08 * b, "قدام"]; d["back"] = [Vector2(h * 0.30, h * 0.87), h * 0.08 * b, "ورا"]; d["horn"] = [Vector2(h * 0.12, h * 0.67), h * 0.06 * b, "كلاكس"]   # the left thumb has nothing else to do
	if way == 1: d["left"] = [Vector2(h * 0.14, h * 0.80), h * 0.115 * b, "◄"]; d["right"] = [Vector2(h * 0.38, h * 0.80), h * 0.115 * b, "►"]
	if Prefs.d.touch_flip:
		for k in d: d[k][0].x = w - d[k][0].x
		if way == 1: var l: Vector2 = d.left[0]; d.left[0] = d.right[0]; d.right[0] = l   # left stays left of right
	if not Items.on: d.erase("fwd"); d.erase("back")   # a race without throwing
	for k in d: d[k][0].y += size.y - h   # from the bottom edge
	var top := [["cam", "كاميرا"], ["reset", "للطريق"], ["radio", "راديو"], ["sigl", "◄"], ["flip", "إشارات"], ["sigr", "►"]]; if crew: top.append(["swap", "بدّل"])
	if Driver.lift: top.append_array([["airup", "ارفع"], ["airdn", "نزّل"]])
	if talk and talk.net.on: top.append_array([["mic", "مايك"], ["ears", "الكل" if talk.mode() == 2 else "قريب"]])
	for i in top.size(): d[top[i][0]] = [Vector2(w * 0.5 + (i - (top.size() - 1) * 0.5) * h * 0.108, h * 0.145), h * (0.050 if top[i][0] in WORDED else 0.042), top[i][1]]
	d["stop"] = _corner()
	if Items.on: d["next"] = _next()
	return d
func _corner() -> Array: return [Vector2(size.x - unit() * 0.066, unit() * 0.060), unit() * 0.044, "وقّف"]   # alone, away from everything that is pressed while driving
func _next() -> Array: return [Vector2(0.340, 0.262) * size.y, size.y * 0.040, "غيّر"]   # beside the plate with the tools
func _input(e: InputEvent) -> void:
	if show_only or get_tree().paused or not visible: return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.distance_to(spots().stop[0]) < unit() * 0.066:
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
var seen := 0
const Signs := preload("res://ui/signs.gd")
const PICS := {"up": "gas-station", "down": "brake", "nitro": "flame", "hand": "hand-stop", "fwd": "arrow-up", "back": "arrow-down", "horn": "speakerphone", "stop": "pause", "cam": "camera", "reset": "road-back", "radio": "radio", "flip": "alert-triangle", "swap": "users", "next": "arrows-exchange", "win": "window", "left": "arrow-left", "right": "arrow-right", "ears": "volume", "airup": "arrow-up", "airdn": "arrow-down"}
const WORDED := ["reset", "ears", "airup", "airdn"]   # small, but a picture alone does not say it
const GOLD := Color("ffc414"); const HOT := Color("ff8a4f"); const VOICE := Color("d9a6ff"); const DARK := Color("0b0d11"); const GREEN := Color("73ff80")
const TINT := {"nitro": GOLD, "fwd": HOT, "back": HOT, "next": HOT, "radio": VOICE, "ears": VOICE, "mic": VOICE}
var skin := StyleBoxFlat.new()
var was_talk := 0
var was_lift := false
func _process(d: float) -> void:
	if show_only:
		var now := hash([Prefs.d.touch_way, Prefs.d.touch_gas, Prefs.d.touch_size, Prefs.d.touch_flip, size])
		if now != seen: seen = now; queue_redraw()
		return
	if get_tree().paused: return
	if rider != was_rider: was_rider = rider; clear(); queue_redraw()   # other buttons now, and a finger still down belongs to the old ones
	if Driver.lift != was_lift: was_lift = Driver.lift; queue_redraw()
	if talk: var now: int = int(talk.open) + 2 * talk.mode(); if now != was_talk: was_talk = now; queue_redraw()
	if Prefs.d.touch_way == 3: blind = 0.0 if lean != Vector3.INF or Input.get_gravity().length() > 1.0 or Input.get_accelerometer().length() > 1.0 else blind + d
	if way_() == 2 and gripped < 0 and angle != 0.0: angle = move_toward(angle, 0.0, d * (3.0 + absf(angle) * 6.0))
	if Prefs.d.touch_way > 1 or Prefs.d.touch_gas: _tell()
func _draw() -> void:
	var s := spots(); var way := way_() if not rider else -1; var h := unit(); var H := size.y; var x: float = Driver.touch.get("steer", 0.0)
	for k in s:
		if k == "horn" and way == 2: continue   # drawn with the wheel
		var o: Vector2 = s[k][0]; var r: float = s[k][1]; var lit: bool = Driver.touch.has(k); var gold: bool = lit or k == "up"
		skin.bg_color = Color("ffe27a") if lit else Color(GOLD, 0.88) if k == "up" else Color(DARK, 0.62 if k == "stop" else 0.50); skin.set_corner_radius_all(int(r * 0.62)); skin.corner_detail = 6; draw_style_box(skin, Rect2(o - Vector2(r, r), Vector2(r, r) * 2.0))
		var c: Color = DARK if gold else TINT.get(k, Color.WHITE)
		if k in ["sigl", "sigr"]: _arrow(o, r * 0.45 * (-1.0 if k == "sigl" else 1.0), DARK if gold else GREEN); continue
		if k == "mic": preload("res://net/talk.gd").draw_mic(self, o, r * 0.72, GREEN if talk.open else c, not talk.open); continue
		var small: bool = k in WORDED; var word: bool = small or (r > h * 0.050 and not k in ["left", "right"]); var z := r * (1.02 if small else 0.98 if word else 1.2)
		draw_texture_rect(Signs.pic(PICS[k] if not rider or k != "fwd" else "target"), Rect2(o - Vector2(z * 0.5, z * (0.70 if word else 0.5)), Vector2(z, z)), false, c)
		if word: draw_string(font, o + Vector2(-r, r * 0.72), s[k][2], HORIZONTAL_ALIGNMENT_CENTER, r * 2, maxi(1, int(r * (0.42 if r < h * 0.07 else 0.36))), c)
	if way == 0:
		var o := Vector2(side(h * 0.28), H - h * 0.22); draw_circle(o, h * 0.125, Color(DARK, 0.15)); draw_arc(o, h * 0.125, 0, TAU, 48, Color(1, 1, 1, 0.40), h * 0.005, true); var n := o + Vector2(x * h * 0.125, 0); draw_circle(n, h * 0.05, Color(0.96, 0.965, 0.95, 0.82), true, -1.0, true); var z := h * 0.062; draw_texture_rect(Signs.pic("steering-wheel"), Rect2(n - Vector2(z, z) * 0.5, Vector2(z, z)), false, DARK)
	elif way == 2:
		var o := hub(); var r := rim(); var body := Color(DARK, 0.80); var line := GOLD if gripped >= 0 else Color(0.62, 0.68, 0.76, 0.75)
		for a in [0.0, PI, PI * 0.5]: var q := Vector2.from_angle(a + angle); draw_line(o + q * r * 0.32, o + q * r * 0.90, body, r * 0.17, true)
		draw_arc(o, r, 0, TAU, 72, body, r * 0.20, true); draw_arc(o, r * 0.99, 0, TAU, 72, line, r * 0.02, true)
		var m := Vector2.from_angle(angle - PI * 0.5); draw_line(o + m * r * 0.90, o + m * r * 1.10, GOLD, r * 0.18, true)
		var on: bool = Driver.touch.has("horn"); draw_circle(o, r * 0.32, GOLD if on else Color(DARK, 0.88), true, -1.0, true); draw_arc(o, r * 0.32, 0, TAU, 48, GOLD, r * 0.025, true); var z := r * 0.36; draw_texture_rect(Signs.pic("speakerphone"), Rect2(o - Vector2(z, z) * 0.5, Vector2(z, z)), false, DARK if on else GOLD)
	elif way == 3: var o := Vector2(size.x * 0.5, H - h * 0.07); draw_line(o - Vector2(h * 0.20, 0), o + Vector2(h * 0.20, 0), Color(0.03, 0.03, 0.04, 0.5), h * 0.018, true); draw_line(o, o + Vector2(x * h * 0.20, 0), Color(1, 0.78, 0.3, 0.9), h * 0.018, true); draw_circle(o + Vector2(x * h * 0.20, 0), h * 0.018, Color(1, 1, 1, 0.8))
func _arrow(o: Vector2, r: float, c: Color) -> void: draw_colored_polygon(PackedVector2Array([o + Vector2(r, 0), o + Vector2(-r * 0.7, -absf(r) * 0.9), o + Vector2(-r * 0.7, absf(r) * 0.9)]), c)
