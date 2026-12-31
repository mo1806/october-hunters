class_name Hud extends Control
# Everything drawn over one player's view.
var race: Race
var r: Racer
var small := false
var lines: Array = []           # [text, colour, seconds]
var spots: Array = []           # stains on the glass: [place 0..1, size, colour, seconds]
var font: Font
var shown_n := 0.0
var aim := Vector2.ZERO
var was_on := {}                # a passenger's keys a moment ago
var pose_t := 0.0
var told := false
var fps_t := 0.0
var made := [0, 0, 0.0]   # made-up frames: the count a second ago, how many in that second, when
func shown() -> String:   # what reaches the screen, and what was really drawn when frames are made in between
	var f := int(Engine.get_frames_per_second())
	if not Prefs.d.frames or not RenderingServer.has_method("get_frame_generation_presented_count"): return "%d fps" % f
	if Engine.has_singleton("Streamline") and Engine.get_singleton("Streamline").call("is_frame_generation_active"): return "%d fps (%d)" % [f * 2, f]
	var now := Time.get_ticks_msec() / 1000.0
	if now - made[2] >= 1.0: var c: int = RenderingServer.call("get_frame_generation_presented_count"); made = [c, roundi(maxi(0, c - made[0]) / (now - made[2])) if made[2] > 0.0 else 0, now]
	return "%d fps (%d)" % [f + made[1], f] if made[1] > 0 else "%d fps" % f
func _ready() -> void: font = race.world.font; mouse_filter = MOUSE_FILTER_IGNORE; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func now(word: String, t: String) -> void:   # a number that runs: one line that changes, not many
	for q in lines: if str(q[0]).begins_with(word): q[0] = word + t; q[2] = q[3]; return
	say(word + t, Color.WHITE, 0.9)
func say(t: String, c: Color, long := 1.6) -> void:
	lines.push_front([t, c, long, long])
	if lines.size() > 4: lines.pop_back()
const GOO := {"egg": [Color(0.86, 0.52, 0.05), Color(1.0, 0.80, 0.36), 1.0], "tomato": [Color(0.42, 0.015, 0.01), Color(0.80, 0.10, 0.04), 1.0], "flour": [Color(0.86, 0.84, 0.80), Color(0.97, 0.96, 0.93), 0.0]}
const CLEAR := 0.9              # seconds for the cover to run off after the blind time
var goo: ColorRect
var goo_t := 99.0
func _cover(d: float) -> void:
	if not goo: return
	goo_t += d; goo.visible = goo_t < Items.BLIND + CLEAR
	if not goo.visible: return
	var m: ShaderMaterial = goo.material; m.set_shader_parameter("grow", minf(1.0, goo_t / 0.09)); m.set_shader_parameter("gone", clampf((goo_t - Items.BLIND) / CLEAR, 0, 1)); m.set_shader_parameter("size", size / maxf(1.0, size.y) * 9.0)
func stain(kind: String) -> void:
	if not goo: goo = ColorRect.new(); goo.show_behind_parent = true; goo.mouse_filter = MOUSE_FILTER_IGNORE; goo.set_anchors_preset(PRESET_FULL_RECT); var n := ShaderMaterial.new(); n.shader = preload("res://shaders/goo.gdshader"); goo.material = n; add_child(goo)
	var g: Array = GOO[kind]; var m: ShaderMaterial = goo.material; m.set_shader_parameter("tint", g[0]); m.set_shader_parameter("thick", g[1]); m.set_shader_parameter("shine", g[2]); m.set_shader_parameter("seed", randf()); goo_t = 0.0; _cover(0.0)
	for i in 5: spots.append([Vector2(randf_range(0.12, 0.88), randf_range(0.08, 0.75)), randf_range(0.28, 0.62), {"egg": Color(0.95, 0.72, 0.16), "flour": Color(0.93, 0.91, 0.87)}.get(kind, Color(0.62, 0.04, 0.02)), 3.4 + randf(), kind == "egg"])
# ---------- letters ----------
# The first time a letter is drawn at some size it has to be made (a whole new line cost 27 ms). So all of them are drawn once, unseen, before the start.
var to_ink := []
var inked := false
func _ink(k: float) -> void:
	if not inked:
		inked = true; var a := {}
		for q in Places.names():
			if absf(q[0] - r.s) < 40000.0: a[q[2]] = true
		for s in a: to_ink.append([s, 28, false])
		for s in ["غرزة على الشعرة  ×0123456789   +", "الغرزة اتكسرت", "الرادار صوّرك  %d كم/س", "النقل غطّى عليك من الرادار", "وصلت! المركز", "اتمسكت!", "مش وإنت محاصر", "طلبت التبديل. مستني الموافقة", "صاحبك عايز يبدّل مكانك. دوس T للموافقة"]: to_ink.append([s, 44, true])
		for s in ["الكاوتش نايم", "زيت", "العربية عايمة", "الموتور بيقطّع", "اتزقيت"]: to_ink.append([s, 34, true])
		for q: Racer in race.racers: to_ink.append(["▼ %s  0123456789 م" % q.name, 26, true])
		for s in Items.ALL.values(): to_ink.append([s.title + "  ×0123456789", 42, true])
		to_ink.append_array([["غرز ×0123456789", 54, true], ["ارجع! الاتجاه غلط", 64, true], ["ارجع للطريق", 64, true], ["123", 150, true], ["0123456789", 78, true], ["R0123456789", 38, true], ["0123456", 118, true]])
	var t0 := Time.get_ticks_usec()
	while to_ink.size() and Time.get_ticks_usec() - t0 < 4000:
		var q: Array = to_ink.pop_back(); var clear := Color(1, 1, 1, 0.004); var z := int(q[1] * k)
		if q[2]: draw_string_outline(font, Vector2(0, 60), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(3, z / 7), Color(0, 0, 0, 0.004))
		draw_string(font, Vector2(0, 60), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z, clear)
# ---------- the name of a landmark, on the side it stands ----------
static var spots_on_road: Array = []
var chips: Array = []           # [name, side, seconds left]
var next_i := -1
func _landmarks(d: float) -> void:
	for q in chips: q[2] -= d
	chips = chips.filter(func(q): return q[2] > 0)
	if not Prefs.d.names or race.state != "go": return
	if spots_on_road.is_empty(): spots_on_road = Places.names()
	if next_i < 0 or (next_i > 0 and r.s < spots_on_road[next_i - 1][0] - 200):   # first look, or put back on the road
		next_i = 0
		while next_i < spots_on_road.size() and spots_on_road[next_i][0] < r.s: next_i += 1
	while next_i < spots_on_road.size() and spots_on_road[next_i][0] - 45.0 < r.s: chips.append([spots_on_road[next_i][2], spots_on_road[next_i][1], 3.0]); next_i += 1
	while chips.size() > 4: chips.pop_front()
func _draw_landmarks(W: float, H: float, k: float) -> void:
	var top := maxf(H * 0.24, 206 * k) if not Prefs.phone_like() else 430 * k; var y := {1.0: top - (80 * k if Prefs.phone_like() else 0.0), -1.0: top}   # below the points, also on half a screen
	var z := int(28 * k)
	for q in chips:
		var s: String = q[0]; var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x + 64 * k; var a := clampf(minf(q[2] * 3, (3.0 - q[2]) * 6), 0, 1); var x := 46 * k - (1 - a) * 40 * k if q[1] > 0 else W - 46 * k - w + (1 - a) * 40 * k; var at_: float = y[q[1]]
		draw_rect(Rect2(x, at_, w, 48 * k), Color(0.02, 0.02, 0.025, (0.88 if Prefs.phone_like() else 0.70) * a)); draw_rect(Rect2(x if q[1] > 0 else x + w - 6 * k, at_, 6 * k, 48 * k), Color(1, 0.76, 0.22, a))
		draw_string(font, Vector2(x + 32 * k, at_ + 34 * k), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(1, 1, 1, a)); y[q[1]] += 56 * k
func _process(d: float) -> void:
	flash = maxf(0.0, flash - d * 3.0)
	for l in lines: l[2] -= d
	if not lines.is_empty(): lines = lines.filter(func(l): return l[2] > 0)
	_cover(d)
	for q in spots: q[3] -= d; q[0].y += d * 0.02
	if not spots.is_empty(): spots = spots.filter(func(q): return q[3] > 0)
	Touch.rider = race.mate_seat == r and r.brain == null
	if race.mate_seat == r:
		if r.brain: _passenger(d)
		else: _beside(d)
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_teach(d); _landmarks(d)
	queue_redraw()
# ---------- lessons: one short line at a time, gone once the player has done it ----------
const LESSONS := [["gas", ["up"], "دوس بنزين"], ["steer", ["left", "right"], "لف وعدّي من بين العربيات"], ["pass", [], "عدّي لازق في العربيات وإنت أسرع: نقط ونيترو"], ["nitro", ["nitro"], "دوس نيترو"], ["box", [], "خد الصندوق اللي في الطريق، جواه أداة"], ["throw", ["fwd", "back"], "ارمي: قدام أو ورا"], ["hand", ["hand"], "فرامل يد للّفة الجامدة"], ["cam", ["cam"], "غيّر الكاميرا، وجرّب من جوه العربية"], ["flip", ["flip"], "قلّب إشاراتك يمين وشمال"]]
var lesson := []                # the line on screen now
var on_for := 0.0
var rest := 1.5
var stuck := 0.0
var tally := 0.0
func did(k: String) -> void:
	if Prefs.d.learned.has(k) or not (r.brain is Driver): return
	Prefs.d.learned.append(k); Prefs.save()
	if lesson and lesson[0] == k: rest = 1.4; lesson = []
func _teach(d: float) -> void:
	if Prefs.d.tips == 2 or not (r.brain is Driver) or race.state != "go" or r.time > 0: lesson = []; return
	var b: Driver = r.brain; var c := r.car
	if c.speed > 9: did("gas")
	if absf(c.steer) > 0.3 and c.speed > 9: tally += d
	if tally > 1.0: did("steer")
	if r.combo > 0: did("pass")
	if c.nitro_on: did("nitro")
	if r.item != "": did("box")
	if b.on("hand") and c.speed > 8: did("hand")
	if (b.on("fwd") or b.on("back")) and lesson and lesson[0] == "throw": did("throw")
	stuck = stuck + d if absf(c.speed) < 1.5 and race.clock > 3 else 0.0
	if stuck > 2.5: lesson = ["reset", ["reset"], "رجّعني للطريق"]; return
	if lesson and lesson[0] == "reset": lesson = []
	if lesson:
		on_for += d
		if on_for > 9 and lesson[0] != "gas": rest = 6.0; lesson = []   # said enough; comes back later
		return
	rest -= d
	if rest > 0: return
	for q in LESSONS:
		var k: String = q[0]
		if Prefs.d.learned.has(k) or (k in ["box", "throw"] and not Items.on) or (k == "nitro" and c.nitro < 0.25) or (k == "throw" and r.item == "") or (k == "box" and race.clock < 12) or (k == "hand" and race.clock < 35) or (k == "cam" and race.clock < 25) or (k == "flip" and race.clock < 45) or (k == "pass" and race.clock < 6): continue
		lesson = q; on_for = 0.0; return
const KEYS := {"up": "W", "down": "S", "left": "A", "right": "D", "hand": "المسافة", "nitro": "Shift", "fwd": "E", "back": "Q", "reset": "R", "cam": "C", "rear": "X", "horn": "H", "flip": "2", "next": "G"}
const KEYS2 := {"up": "↑", "down": "↓", "left": "←", "right": "→", "hand": "Enter", "nitro": "/", "fwd": ".", "back": ",", "reset": "Backspace", "cam": "L", "rear": "M", "horn": "K", "flip": "'", "next": ";"}
const KEYSP := {"up": "RT", "down": "LT", "left": "◄", "right": "►", "hand": "A", "nitro": "B", "fwd": "RB", "back": "LB", "reset": "Y", "cam": "X", "rear": "LS", "horn": "RS", "flip": "✚◄", "next": "Back"}
func key(a: String) -> String:
	if Prefs.phone_like(): return {"up": "بنزين", "left": "◄", "right": "►", "hand": "يد", "nitro": "نيترو", "fwd": "قدام", "back": "ورا", "reset": "رجوع", "cam": "كاميرا", "horn": "كلاكس", "flip": "إشارات", "next": "غيّر"}.get(a, "")
	if Input.get_connected_joypads().size() > (r.seat if race.huds.size() > 1 else 0) and Input.is_joy_known(0): return KEYSP[a]
	return (KEYS if r.seat == 0 else KEYS2)[a]
func cap(p: Vector2, s: String, k: float, lit := false) -> float:   # one key; gives its width
	var z := int(26 * k); var w := maxf(46 * k, font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x + 24 * k); draw_style_box(_key(lit), Rect2(p, Vector2(w, 46 * k))); draw_string(font, p + Vector2(0, 33 * k), s, HORIZONTAL_ALIGNMENT_CENTER, w, z, Color(0.05, 0.05, 0.06) if lit else Color.WHITE); return w
static var kb := {}
static func _key(lit: bool) -> StyleBoxFlat:
	if not kb.has(lit): var s := StyleBoxFlat.new(); s.bg_color = Color(1, 0.78, 0.3) if lit else Color(0.14, 0.14, 0.16, 0.92); s.border_color = Color(1, 1, 1, 0.35); s.set_border_width_all(2); s.border_width_bottom = 5; s.set_corner_radius_all(9); kb[lit] = s
	return kb[lit]
func _lesson(W: float, H: float, k: float) -> void:
	if not lesson: return
	var z := int(32 * k); var tw := font.get_string_size(lesson[2], HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var kw := 0.0
	for a in lesson[1]: kw += maxf(46 * k, font.get_string_size(key(a), HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k)).x + 24 * k) + 8 * k
	var w := tw + kw + 60 * k; var p := Vector2((W - w) / 2, H * 0.685); draw_style_box(_panel(), Rect2(p, Vector2(w, 74 * k))); t(lesson[2], p + Vector2(w - tw - 26 * k, 49 * k), z); var x := p.x + 22 * k; var b: Driver = r.brain
	for a in lesson[1]: x += cap(Vector2(x, p.y + 13 * k), key(a), k, b.on(a) or fmod(on_for, 1.0) < 0.5) + 8 * k
func _strip(W: float, H: float, k: float) -> void:   # all the keys, while waiting for the start
	var list := [["up", "بنزين"], ["down", "فرامل"], ["left", "شمال"], ["right", "يمين"], ["hand", "فرامل يد"], ["nitro", "نيترو"], ["fwd", "ارمي قدام"], ["back", "ارمي ورا"], ["cam", "كاميرا"], ["reset", "رجّعني"]]; var cell := minf(150 * k, (W - 80 * k) / list.size()); var x := (W - cell * list.size()) / 2; var y := H * 0.70
	draw_style_box(_panel(), Rect2(x - 14 * k, y - 16 * k, cell * list.size() + 28 * k, 122 * k))
	for i in list.size():
		var q: Array = list[list.size() - 1 - i]; var s := key(q[0]); var w := maxf(46 * k, font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k)).x + 24 * k); cap(Vector2(x + i * cell + (cell - w) / 2, y), s, k, r.brain is Driver and (r.brain as Driver).on(q[0])); t(q[1], Vector2(x + i * cell, y + 86 * k), int(22 * k), Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, cell)
# ---------- beside the driver, on a computer or phone of our own: the head turns all the way round, the window, the tools ----------
const LOOK := 0.0024            # radians for a point of the mouse
func _input(e: InputEvent) -> void:
	if race.mate_seat != r or r.brain or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
	if e is InputEventMouseMotion: race.cams[r].turn(-e.screen_relative * LOOK)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _other_tool(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
func _other_tool(way: int) -> void:
	if race.net and r.bag.size(): race.net.ask_next(race.racers.find(r), way)
func _tap(k: String, now: bool) -> bool: var o: bool = was_on.get(k, false); was_on[k] = now; return now and not o
func _beside(d: float) -> void:
	var cam: Chase = race.cams[r]; var tc := Driver.touch; var free := Input.mouse_mode != Input.MOUSE_MODE_VISIBLE or Prefs.phone_like()   # a page is open: its clicks are not ours
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and not Prefs.phone_like(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Touch.swipe != Vector2.ZERO: cam.turn(-Touch.swipe * 3.2 / maxf(1.0, size.y)); Touch.swipe = Vector2.ZERO
	var st := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if st.length() > 0.15 and free: cam.turn(-st * st.length() * d * 3.4)
	var mouse := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED; var pad := func(b: int) -> bool: return Input.is_joy_button_pressed(0, b)
	if _tap("swap", free and (Input.is_physical_key_pressed(KEY_T) or pad.call(JOY_BUTTON_DPAD_DOWN) or tc.has("swap"))): race.swap(r)
	if _tap("cam", free and (Input.is_physical_key_pressed(KEY_C) or pad.call(JOY_BUTTON_X) or tc.has("cam"))): cam.outside = not cam.outside; say("من بره" if cam.outside else "من مكانك", Color.WHITE, 1.0)
	if _tap("win", free and (Input.is_physical_key_pressed(KEY_SPACE) or mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or pad.call(JOY_BUTTON_LEFT_SHOULDER) or tc.has("win"))): cam.window = not cam.window
	if _tap("next", free and (Input.is_physical_key_pressed(KEY_G) or pad.call(JOY_BUTTON_RIGHT_SHOULDER) or tc.has("next"))): _other_tool(1)
	if race.state == "go" and not told: told = true; say("حرّك صباعك وبص حواليك   •   زرار الشباك يطلّعك بره" if Prefs.phone_like() else "الماوس: بص حواليك   •   شمال: ارمي   •   يمين: اطلع من الشباك", Color(0.6, 1, 0.7), 6.0)
	pose_t += d
	if race.net and pose_t > 0.1: pose_t = 0.0; race.net.pose(race.racers.find(r), cam.window, cam.look)
	if race.net and race.state == "go" and free and (mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or tc.has("fwd")): race.net.ask_throw(race.racers.find(r), 1.0, throw_way(cam))
func throw_way(cam: Chase) -> Vector3:   # from the hand to whatever is under the cross
	var from := cam.global_position; var v := -cam.global_basis.z; var q := PhysicsRayQueryParameters3D.create(from, from + v * 60.0, 1 | 2 | 4); q.exclude = [r.car.get_rid()]
	var h := cam.get_world_3d().direct_space_state.intersect_ray(q); var at: Vector3 = h.position if h else from + v * 60.0; var hand := r.car.mate.hand() if r.car.mate else r.car.global_position + Vector3.UP
	return (at - hand).normalized() if at.distance_to(hand) > 1.5 else v
func _passenger(d: float) -> void:   # the same computer: mouse or second pad, free aim over the driver's picture
	var mid := size / 2; var pad := int(not race.flipped) if race.cfg.get("mode") == "crew" else 0; var st := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
	if st.length() > 0.15: aim += st * d * 1100
	elif not Prefs.phone_like(): aim = get_local_mouse_position() - mid if Input.get_last_mouse_velocity().length() > 1 or aim == Vector2.ZERO else aim
	var glass := Prefs.phone_like()
	aim = aim.clamp(-mid * 0.95, mid * 0.95); var hit := Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.5; var back := false
	if not glass: hit = hit or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT); back = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)   # a finger also counts as a mouse, so not on a phone
	if hit or back:
		var cam: Camera3D = race.cams[r]; var v := cam.project_ray_normal(mid + aim)
		race.items.throw(r, 1.0 if hit else -1.0, v if hit else Vector3.ZERO)
func t(s: String, p: Vector2, z: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	if z < 4: return
	draw_string_outline(font, p, s, al, w, z, maxi(3, z / 7), Color(0, 0, 0, 0.55)); draw_string(font, p, s, al, w, z, c)
const SHORT := {"egg": "بيض", "tomato": "طماطم", "oil": "زيت", "nails": "مسامير", "water": "ميه", "smoke": "دخان", "flour": "دقيق", "melon": "بطيخ", "shield": "درع"}
func _how(beside: bool) -> String:   # the keys for the tool in the hand
	var more := "    %s غيّر" % ("G" if beside and not Prefs.phone_like() else key("next")) if r.bag.size() and not Prefs.phone_like() else ""
	if beside: return "ارمي مكان ما بتبص" if Prefs.phone_like() else "شمال الماوس ارمي" + more
	if Prefs.phone_like(): return "ارمي قدام أو ورا" if r.item != "shield" else "دوس قدام يشتغل"
	return ("%s قدام    %s ورا" % [key("fwd"), key("back")] if r.item != "shield" else "%s شغّله" % key("fwd")) + more
func _tool(H: float, k: float) -> void:
	var box := Rect2(46 * k, H - 214 * k if not Prefs.phone_like() else 200 * k, 306 * k if not Prefs.phone_like() else 268 * k, 146 * k); draw_style_box(_panel(), box); var beside: bool = race.mate_seat == r and not r.brain
	var cw := (box.size.x - 20 * k) / Racer.HOLDS; var all := [[r.item, r.left]] if r.item != "" else []; all.append_array(r.bag)
	for i in Racer.HOLDS:   # what we carry: the first one is in the hand
		var c := Rect2(box.position + Vector2(10 * k + i * cw + 2 * k, 104 * k), Vector2(cw - 4 * k, 34 * k)); var full: bool = i < all.size(); draw_rect(c, Color(1, 0.78, 0.3, 0.95) if full and i == 0 else Color(1, 1, 1, 0.20 if full else 0.07))
		if full: draw_string(font, c.position + Vector2(0, 25 * k), SHORT[all[i][0]], HORIZONTAL_ALIGNMENT_CENTER, c.size.x, int(20 * k), Color(0.05, 0.05, 0.06) if i == 0 else Color.WHITE)
	if r.fx.has("shield"): t("الدرع شغال", box.position + Vector2(0, -16 * k), int(26 * k), Color(0.5, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	if r.item != "": t(Items.ALL[r.item].title + ("  ×%d" % r.left if r.left > 1 else ""), box.position + Vector2(0, 50 * k), int(40 * k), Color(1, 0.85, 0.4), HORIZONTAL_ALIGNMENT_CENTER, box.size.x); t(_how(beside), box.position + Vector2(0, 88 * k), int(22 * k), Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	else: t("مفيش أداة", box.position + Vector2(0, 56 * k), int(30 * k), Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, box.size.x); t("خد صندوق أو 5 غرز", box.position + Vector2(0, 88 * k), int(22 * k), Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
func _fare(W: float, H: float, k: float, drop: float) -> void:   # the job: who is inside, the money, the next stop
	var f := race.fare; var p := Rect2(40 * k, 40 * k, 400 * k, 178 * k); draw_style_box(_panel(), p); var x := p.position.x + 22 * k; var w := p.size.x - 44 * k
	t("%d كوينز" % f.total(), Vector2(x, p.position.y + 50 * k), int(42 * k), Color(1, 0.82, 0.3), HORIZONTAL_ALIGNMENT_RIGHT, w); t("%d / %d راكب" % [f.aboard(), Fare.SEATS], Vector2(x, p.position.y + 92 * k), int(28 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, w)
	for i in Fare.SEATS:
		var c := Color(1, 1, 1, 0.16)
		if i < f.riders.size(): var l: float = f.riders[i].left; c = Color(0.4, 0.9, 0.45) if l > 15 else Color(1, 0.75, 0.2) if l > 0 else Color(1, 0.3, 0.2)
		draw_circle(Vector2(p.end.x - (32 + i * 25) * k, p.position.y + 118 * k), 8 * k, c)
	var u := f.hurry()
	if f.aboard(): t("أقرب معاد: %d ث" % int(u) if u > 0 else "في راكب متأخر", Vector2(x, p.position.y + 160 * k), int(25 * k), Color.WHITE if u > 12 else Color(1, 0.5, 0.3), HORIZONTAL_ALIGNMENT_RIGHT, w)
	else: t("العربية فاضية", Vector2(x, p.position.y + 160 * k), int(25 * k), Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT, w)
	if f.at >= f.stops.size() - 1: return
	var g := f.left_to(f.at); var off := f.getting_off(f.at); var on_: int = f.stops[f.at].wait.size(); var y := 118 * k + drop
	if g > 300 or r.time > 0: return
	var s := "%s بعد %d م" % [f.next_name(), int(maxf(0, g))] if g > Fare.ZONE else "اقف جوه الخط الأصفر" if absf(r.car.speed) > 1.0 or r.off > -3.3 else "استنى"; var more := PackedStringArray()
	if off: more.append("%d نازل" % off)
	if on_: more.append("%d راكب" % on_)
	if more.is_empty(): more.append("مفيش حد، كمّل")
	var z := int(36 * k); var tw := maxf(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x, 260 * k) + 60 * k; var b := Rect2((W - tw) / 2, y, tw, 100 * k); draw_style_box(_panel(), b); t(s, b.position + Vector2(0, 42 * k), z, Color(1, 0.82, 0.3), HORIZONTAL_ALIGNMENT_CENTER, tw); t("، ".join(more) + ("     خليك في أقصى اليمين" if r.off > -3.3 and g > Fare.ZONE else ""), b.position + Vector2(-100 * k, 82 * k), int(26 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, tw + 200 * k)
	if f.park > 0: draw_rect(Rect2(b.position.x + 14 * k, b.end.y - 8 * k, (tw - 28 * k) * minf(1, f.park / 0.5), 4 * k), Color(0.4, 0.9, 0.45))
func _hunt(W: float, H: float, k: float) -> void:   # the hunt: which side we are on, how many are left, how near the other side is
	var h: Node = race.hunt; var prey: Array = h.running(); var side := Color(0.35, 0.6, 1.0) if r.cop else Color(1, 0.84, 0.35); var n := prey.size()
	t("صياد" if r.cop else "هارب", Vector2(46, 104) * k, int(64 * k), side); t("مفيش هاربين" if n == 0 else "فاضل %s" % ("هارب واحد" if n == 1 else "هاربين اتنين" if n == 2 else "%d هاربين" % n), Vector2(50, 146) * k, int(30 * k), Color.WHITE)
	if r.cop and r.catches > 0: t("مسكت %d" % r.catches, Vector2(50, 184) * k, int(30 * k), Color(0.5, 1, 0.5))
	if race.state in ["count", "wait"]:
		var who: Array = h.hunters()
		t("إنت الصياد" if r.cop else "اهرب!  الصياد: %s" % who[0].name if who.size() else "اهرب!", Vector2(0, H * 0.31), int(64 * k), side, HORIZONTAL_ALIGNMENT_CENTER, W)
		t("خليك جنب أي هارب 4 ثواني عشان تمسكه" if r.cop else "اللي يتمسك يبقى شرطة. وصّل لآخر الطريق", Vector2(0, H * 0.31 + 52 * k), int(32 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, W); return
	if r.time > 0 or race.state != "go": return
	var o: Racer = h.nearest(r, prey if r.cop else h.hunters())
	if o == null: return
	var far: float = o.car.global_position.distance_to(r.car.global_position); var close := clampf(1.0 - far / h.FEAR, 0.0, 1.0)
	if not r.cop and close > 0.0:   # the edges beat red, faster the nearer
		var a := close * (0.35 + 0.30 * absf(sin(race.clock * (3.0 + 5.0 * close)))); var w := W * 0.11; var on_ := Color(1, 0.05, 0.03, a); var off_ := Color(1, 0.05, 0.03, 0)
		for x in [[0.0, w], [W, W - w]]: draw_polygon(PackedVector2Array([Vector2(x[0], 0), Vector2(x[1], 0), Vector2(x[1], H), Vector2(x[0], H)]), PackedColorArray([on_, off_, off_, on_]))
	var held: float = o.held if r.cop else r.held
	if held > 0.05 and (not r.cop or far < h.REACH * 2.0):   # how much is missing until caught
		var bw := 420.0 * k; var b := Rect2((W - bw) / 2, H * 0.42, bw, 20 * k); var f := clampf(held / h.GRAB, 0.0, 1.0); var c := Color(0.4, 1, 0.5) if r.cop else Color(1, 0.25, 0.15)
		t("بتمسك %s" % o.name if r.cop else "بيمسكك! ابعد عنه", Vector2(0, b.position.y - 14 * k), int(40 * k), c, HORIZONTAL_ALIGNMENT_CENTER, W)
		draw_rect(b.grow(4 * k), Color(0, 0, 0, 0.55)); draw_rect(Rect2(b.position, Vector2(bw * f, b.size.y)), c)
	elif r.cop: t("%s %s  %d م" % ["▲" if o.s > r.s else "▼", o.name, int(far)], Vector2(0, H * 0.42), int(34 * k), Color(1, 0.84, 0.35), HORIZONTAL_ALIGNMENT_CENTER, W)
func _draw() -> void:
	var W := size.x; var H := size.y; var k := H / 1080.0 * (1.5 if small else 1.0); var c := r.car
	for q in spots:
		var z: float = q[1] * H; var a := clampf(q[3], 0, 1); var tex := Items.splat_tex(); var o0: Vector2 = q[0] * size
		if q[4]: draw_texture_rect(tex, Rect2(o0 - Vector2(z, z) * 0.62, Vector2(z, z) * 1.24), false, Color(0.93, 0.95, 0.92, a * 0.42)); draw_texture_rect(tex, Rect2(o0 - Vector2(z, z) * 0.27, Vector2(z, z) * 0.54), false, Color(1.0, 0.66, 0.08, a * 0.95))
		else: draw_texture_rect(tex, Rect2(o0 - Vector2(z, z) / 2, Vector2(z, z)), false, Color(q[2], a * 0.92))
	# speed dial
	var ph := Prefs.phone_like(); var o := Vector2(W - 190 * k, H - 175 * k) if not ph else Vector2(W - 190 * k, 262 * k);   # thumbs cover the lower corners of a phone
	var R := 128 * k; var a0 := deg_to_rad(140); var a1 := deg_to_rad(400); var x := clampf(c.rpm / c.spec.redline, 0, 1)
	draw_circle(o, R + 14 * k, Color(0.02, 0.02, 0.025, 0.55)); draw_arc(o, R, a0, a1, 48, Color(1, 1, 1, 0.16), 11 * k, true); draw_arc(o, R, lerpf(a0, a1, 0.88), a1, 12, Color(0.9, 0.1, 0.05, 0.8), 11 * k, true); draw_arc(o, R, a0, lerpf(a0, a1, x), 48, Color(1, 0.72, 0.2) if x < 0.88 else Color(1, 0.2, 0.1), 11 * k, true)
	draw_arc(o, R - 17 * k, a0, lerpf(a0, a1, clampf(c.nitro, 0, 1)), 40, Color(0.25, 0.7, 1.0) if not c.nitro_on else Color(0.8, 0.95, 1), 7 * k, true)
	t(str(int((c.linear_velocity.length() if c.trip and c.trip.on() else absf(c.speed)) * 3.6)), o + Vector2(-100 * k, 26 * k), int(78 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 200 * k); t("كم/س", o + Vector2(-60 * k, 58 * k), int(22 * k), Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 120 * k)
	t(c.gear_name(), o + Vector2(-30 * k, 104 * k), int(38 * k), Color(1, 0.8, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 60 * k)
	if c.health < 0.97: draw_rect(Rect2(o.x - 80 * k, o.y - R - 32 * k, 160 * k, 7 * k), Color(0, 0, 0, 0.5)); draw_rect(Rect2(o.x - 80 * k, o.y - R - 32 * k, 160 * k * c.health, 7 * k), Color(0.3, 0.9, 0.35) if c.health > 0.55 else Color(1, 0.35, 0.1))
	if c.blink:   # the arrows at the shoulders of the dial
		var l := c.lit()
		for i in [1, 2]: var e := -1.0 if i == 1 else 1.0; var p := o + Vector2(e * 118, -124) * k; draw_circle(p, 25 * k, Color(0.02, 0.02, 0.025, 0.55)); draw_colored_polygon(PackedVector2Array([p + Vector2(e * 17, 0) * k, p + Vector2(-e * 11, -15) * k, p + Vector2(-e * 11, 15) * k]), Color(0.25, 1.0, 0.35) if l == i else Color(1, 1, 1, 0.18))
	# mirror
	var drop := 0.0
	if Rear.now and Rear.now.car == c:
		var eye_: Chase = race.cams[r]; var inside: bool = eye_.within(); Rear.now.wanted = Prefs.d.mirror or inside
		if Prefs.d.mirror and not inside:
			var mw := 620.0 * k; var mh := 145.0 * k; var mr := Rect2((W - mw) / 2, 16 * k, mw, mh); drop = 158.0 * k; draw_style_box(_frame(), mr.grow(5 * k)); draw_set_transform(Vector2(mr.end.x, mr.position.y), 0, Vector2(-1, 1)); draw_texture_rect(Rear.now.get_texture(), Rect2(0, 0, mw, mh), false); draw_set_transform(Vector2.ZERO)
	if flash > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash * 0.75))
	# place, distance, progress along the road
	if race.cfg.get("roam",false): t("جولة حرة   •   P تصوير",Vector2(46,88)*k,int(32*k),Color(1,.84,.35))
	elif race.fare: _fare(W, H, k, drop)
	elif race.hunt: _hunt(W, H, k)
	else: t("%d" % r.place, Vector2(46, 128) * k, int(118 * k), Color(1, 0.84, 0.35) if r.place == 1 else Color.WHITE); t("/ %d" % race.runners(), Vector2(118, 128) * k, int(42 * k), Color(1, 1, 1, 0.75)); t("%d نقطة" % r.score, Vector2(50, 178) * k, int(30 * k), Color(1, 1, 1, 0.85))
	var mm := int(race.clock) / 60; t("%d:%05.2f" % [mm, fmod(race.clock, 60)], Vector2(W - (335 if Prefs.phone_like() else 250) * k, 66 * k), int(40 * k), Color.WHITE)   # the corner of a phone holds the button that stops the game
	var bar := Rect2(W * 0.28, 40 * k + drop, W * 0.44, 6 * k); draw_rect(bar, Color(1, 1, 1, 0.25))
	for q: Racer in race.racers:
		if q.gone: continue
		var f := clampf((q.s - race.START) / (race.FINISH - race.START), 0, 1); draw_circle(bar.position + Vector2(bar.size.x * f, 3 * k), (11 if q == r else 7) * k, Color(1, 0.75, 0.15) if q == r else (Color(0.15, 0.35, 1) if fmod(race.clock, 0.6) < 0.3 else Color(1, 0.1, 0.1)) if q.cop else Color(0.95, 0.3, 0.2) if not q.human else Color(0.3, 0.8, 1))
	t(race.stretch.to + "  %.1f كم" % maxf(0, (race.FINISH - r.s) / 1000.0), bar.position + Vector2(0, 42 * k), int(24 * k), Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x)
	# tool in hand
	if not race.fare and Items.on: _tool(H, k)
	if r.combo > 1: t("غرز ×%d" % r.combo, Vector2(0, 178 * k + drop), int(54 * k), Color(1, 0.8, 0.25, clampf(r.combo_t, 0.2, 1)), HORIZONTAL_ALIGNMENT_CENTER, W)
	var y := H * (0.42 if race.fare else 0.30)
	for l in lines: t(l[0], Vector2(0, y), int(44 * k), Color(l[1], clampf(l[2] * 3, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, W); y += 56 * k
	# who is close behind
	var near: Racer; var ng := 60.0
	for q: Racer in race.racers:
		var g := r.s - q.s
		if q != r and not q.gone and g > 2 and g < ng: near = q; ng = g
	if near: t("▼ %s  %d م" % [near.name, ng], Vector2(W / 2 + clampf((r.off - near.off) * 70 * k, -W * 0.25, W * 0.25) - 150 * k, H - 40 * k), int(26 * k), Color(1, 0.5, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 300 * k)
	for e in r.fx: t({"flat": "الكاوتش نايم", "oil": "زيت", "wet": "العربية عايمة", "cough": "الموتور بيقطّع", "shove": "اتزقيت"}.get(e, ""), Vector2(0, H * 0.80), int(34 * k), Color(1, 0.4, 0.25), HORIZONTAL_ALIGNMENT_CENTER, W)
	_draw_landmarks(W, H, k); _lesson(W, H, k)
	if race.net: _voices(W, H, k)
	if race.state in ["count", "wait"]: _ink(k)
	if race.state == "count" and r.brain is Driver and Prefs.d.tips < 2 and not Prefs.phone_like(): _strip(W, H, k)
	if race.state == "count":
		var n := ceili(race.count); t(str(n) if n <= 3 else "استعد", Vector2(0, H * 0.55), int((230 if n <= 3 else 120) * k), Color(1, 0.8, 0.25), HORIZONTAL_ALIGNMENT_CENTER, W)
	elif race.state == "wait": t("مستنيين الباقي...", Vector2(0, H * 0.5), int(60 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, W)
	elif race.clock < 1.2: t("يلا!", Vector2(0, H * 0.55), int(230 * k), Color(0.4, 1, 0.45, 1.2 - race.clock), HORIZONTAL_ALIGNMENT_CENTER, W)
	if r.away > 0.35:
		t("ارجع! الاتجاه غلط" if r.why == "against" else "ارجع للطريق", Vector2(0, H * 0.40), int(64 * k), Color(1, 0.25, 0.15), HORIZONTAL_ALIGNMENT_CENTER, W)
		t(str(maxi(1, ceili(Race.PATIENCE - r.away))), Vector2(0, H * 0.40 + 150 * k), int(150 * k), Color(1, 0.8, 0.25), HORIZONTAL_ALIGNMENT_CENTER, W)
	if r.held > 0.2 and r.time == 0 and not race.hunt: t("الشرطة بتمسكك! اتحرك", Vector2(0, H * 0.40), int(60 * k), Color(1, 0.25, 0.15), HORIZONTAL_ALIGNMENT_CENTER, W); t(str(maxi(1, ceili(Race.CUFFS - r.held))), Vector2(0, H * 0.40 + 150 * k), int(150 * k), Color(1, 0.8, 0.25), HORIZONTAL_ALIGNMENT_CENTER, W)
	if race.mate_seat == r:
		var m := size / 2 + aim; draw_arc(m, 20 * k, 0, TAU, 24, Color(1, 1, 1, 0.9), 3 * k, true); draw_circle(m, 3.5 * k, Color(1, 0.3, 0.2))
	if race.cfg.get("fps", false): t(shown(), Vector2(50 * k, H - 24 * k), int(22 * k), Color(0.7, 1, 0.7))
const Talk := preload("res://net/talk.gd")
func _voices(W: float, H: float, k: float) -> void:   # our microphone, whom we hear, and who is speaking
	var v: Node = race.net.talk; var ph := Prefs.phone_like(); var at := Vector2(50 * k, 222 * k) if not ph else Vector2(W * 0.5 - 150 * k, 258 * k); var said: String = "الكل" if v.mode() == 2 else "القريبين"
	if not ph:   # a phone has its two round buttons for this
		draw_style_box(_panel(), Rect2(at + Vector2(-4, -26) * k, Vector2(250, 44) * k)); Talk.draw_mic(self, at + Vector2(20, -4) * k, 15 * k, Color(1, 0.84, 0.35) if v.mouth > 0.0 else Color(0.45, 1, 0.5) if v.open else Color(1, 1, 1, 0.6), not v.open)
		t("B", at + Vector2(38, 5) * k, int(22 * k), Color(1, 1, 1, 0.55)); t("بسمع " + said, at + Vector2(66, 5) * k, int(22 * k), Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 150 * k); t("Y", at + Vector2(222, 5) * k, int(22 * k), Color(1, 1, 1, 0.55)); at.y += 50 * k
	for n in v.names().slice(0, 4):
		draw_style_box(_panel(), Rect2(at + Vector2(-4, -26) * k, Vector2(250, 40) * k)); Talk.draw_mic(self, at + Vector2(20, -6) * k, 14 * k, Color(0.45, 1, 0.5), false); t(n, at + Vector2(42, 4) * k, int(24 * k), Color(0.75, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, 196 * k); at.y += 46 * k
var flash := 0.0
static var fb: StyleBoxFlat
static func _frame() -> StyleBoxFlat:
	if not fb: fb = StyleBoxFlat.new(); fb.bg_color = Color(0.03, 0.03, 0.035); fb.set_corner_radius_all(16)
	return fb
static var sb: StyleBoxFlat
static func _panel() -> StyleBoxFlat:
	if not sb: sb = StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.02, 0.025, 0.55); sb.set_corner_radius_all(14)
	return sb
