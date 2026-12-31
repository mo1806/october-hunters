extends Control
# The leaderboards on the first page: one at a time, and they change by themselves. A mouse moving over it holds it still for a while; a click or Tab brings the next one.
const Records := preload("res://net/records.gd")
const Signs := preload("res://ui/signs.gd")
const STAY := 6.5
const MOVE := 0.55
const HEAD := 92.0
const FOOT := 40.0
const MEDALS := [Color("ffc315"), Color("cfd6de"), Color("d98a4b")]
const ALL := [["react", "أسرع رد فعل", "دراج ريس", "f-bolt"], ["drag201", "أسرع 201 متر", "دراج ريس", "flag"], ["drag402", "أسرع 402 متر", "دراج ريس", "flag"], ["speed", "أعلى سرعة", "دراج ريس، عند خط النهاية", "gauge"],
	["race", "أسرع سباق", "", "clock"], ["combo", "أحسن غرزة", "في سباق واحد", "flame"], ["catch", "أكتر واحد مسك", "في جيم صيد واحد", "hand-finger"], ["wins", "أكتر فوز", "كل السباقات", "trophy"], ["rate", "أعلى نسبة فوز", "من 10 سباقات أو أكتر", "star"], ["races", "أكتر سباقات", "كل السباقات", "road"]]
static var at := 0
static var key := "react"                        # which one is on show: it stays when the page is opened again or new records arrive
var m: Node                                      # ui/main.gd
var recs: Node
var under: Control                               # what hangs above us: the name, the present, the update
var list := []                                   # [key, title, about, sign, rows]
var old := -1                                    # the one on its way out
var t := 0.0
var way := 1.0
var k := 1.0
var hold := 0.0                                  # seconds
func setup(main: Node, r: Node, above: Control) -> void:
	m = main; recs = r; under = above; k = m._k(); clip_contents = true; mouse_filter = MOUSE_FILTER_STOP; focus_mode = FOCUS_NONE; mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_exited.connect(func(): hold = 0.0); recs.changed.connect(gather); gather(); recs.ask()
func gather() -> void:
	list = []
	for q in ALL:
		if q[0] == "race":
			var none := true; var st: Array = m.world.STAGES
			for i in st.size():
				var a := Records.shown("race:%d" % i)
				if a.size(): list.append(["race:%d" % i, q[1], st[i].name, q[3], a]); none = false
			if none: list.append(["race:0", q[1], "على كل طريق", q[3], []])
			continue
		var rows := Records.shown(q[0])
		if rows.size() or not q[0] in ["wins", "rate", "races"]: list.append([q[0], q[1], q[2], q[3], rows])   # the last three come from the server alone
	at = maxi(0, list.map(func(q): return q[0]).find(key)); old = -1; queue_redraw()
func turn(n: int) -> void: old = at; at = posmod(at + n, list.size()); key = list[at][0]; way = float(n); t = 0.0; queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and not Prefs.phone_like(): hold = 6.0   # a mouse that was only left lying there does not stop it for good
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: m._click(); turn(1 if e.position.x < size.x / 2 else -1); accept_event()
func _process(d: float) -> void:
	var y := under.position.y + under.size.y + 14 * k; var low := 968 * k
	if absf(position.y - y) > 0.5 or absf(size.y - low + y) > 0.5: position.y = y; size.y = low - y; queue_redraw()
	var was := t; t += d if hold <= 0.0 or t < 2.0 else 0.0; hold -= d
	if was < 1.6: queue_redraw()
	if t > STAY and list.size() > 1: turn(1)
func many() -> int: return clampi(int((size.y / k - HEAD - FOOT) / 44.0), 0, 10)
func _draw() -> void:
	var box: StyleBoxFlat = m._flat(Color(0.043, 0.055, 0.082, 0.80), 14, 3, Color(1, 1, 1, 0.9)); draw_style_box(box, Rect2(Vector2.ZERO, size))
	if list.is_empty(): return
	var f := 1.0 - pow(1.0 - clampf(t / MOVE, 0, 1), 3.0)
	if old >= 0 and old < list.size() and f < 1.0: _board(list[old], way * f * size.x, 1.0 - f, 9.0)
	_board(list[at], (f - 1.0) * way * size.x if old >= 0 else 0.0, f, t)
	var gap := 20 * k; var x := size.x / 2 + gap * (list.size() - 1) / 2.0
	for i in list.size(): draw_circle(Vector2(x - i * gap, size.y - 20 * k), (6.0 if i == at else 4.0) * k, Signs.YELLOW if i == at else Color(1, 1, 1, 0.4), true, -1.0, true)
func _word(s: String, right: float, base: float, w: float, z: float, c: Color, fat := false, how := HORIZONTAL_ALIGNMENT_RIGHT) -> void: draw_string(m.heavy if fat else m.font, Vector2(right - w, base), s, how, w, int(z * k), c)
func _board(q: Array, dx: float, a: float, age: float) -> void:
	var r := size.x - 22 * k + dx; var pale := Color(Signs.PALE, a); var pic: Texture2D = Signs.pic(q[3])
	var top: StyleBoxFlat = m._flat(Color(Signs.TOP, 0.92 * a), 11); top.corner_radius_bottom_left = 0; top.corner_radius_bottom_right = 0; draw_style_box(top, Rect2(3 * k + dx, 3 * k, size.x - 6 * k, 76 * k))
	if pic: draw_texture_rect(pic, Rect2(r - 50 * k, 16 * k, 50 * k, 50 * k), false, Color(Signs.YELLOW, a))
	_word(q[1], r - 64 * k, 39 * k, 460 * k, 31, pale, true); _word(q[2], r - 64 * k, 68 * k, 460 * k, 19, Color(pale, 0.8 * a))
	if q[4].is_empty():
		_word("لسه محدش سجّل رقم هنا", size.x - 20 * k + dx, HEAD * k + 60 * k, size.x - 40 * k, 27, pale, true, HORIZONTAL_ALIGNMENT_CENTER); _word("العب وخد المركز الأول", size.x - 20 * k + dx, HEAD * k + 100 * k, size.x - 40 * k, 23, Color(Signs.YELLOW, a), false, HORIZONTAL_ALIGNMENT_CENTER); return
	for i in mini(many(), q[4].size()):              # they come in one after the other
		var e := 1.0 - pow(1.0 - clampf((age - 0.18 - i * 0.07) / 0.45, 0, 1), 3.0); var b := a * e; var y := (HEAD + i * 44.0) * k; var x := r - (1.0 - e) * 90 * k; var row: Array = q[4][i]; var me: bool = row[0] == Account.title and Account.title != ""
		draw_rect(Rect2(14 * k + dx, y, (size.x - 28 * k) * e, 40 * k), Color(Signs.YELLOW, 0.20 * b) if me else Color(1, 1, 1, (0.10 if i % 2 == 0 else 0.05) * b))
		if i < 3: draw_circle(Vector2(x - 17 * k, y + 20 * k), 16 * k, Color(MEDALS[i], b), true, -1.0, true)
		_word(str(i + 1), x, y + 28 * k, 34 * k, 22, Color(Signs.INK if i < 3 else Signs.PALE, b), true, HORIZONTAL_ALIGNMENT_CENTER)
		_word(row[0], x - 48 * k, y + 29 * k, 200 * k, 25, Color(Signs.YELLOW if me else Signs.PALE, b), true)
		if Garage.SPECS.has(row[2]): _word(Garage.SPECS[row[2]].title, x - 254 * k, y + 27 * k, 150 * k, 17, Color(1, 1, 1, 0.65 * b))
		_word(said(q[0], row[1]), 160 * k + dx, y + 29 * k, 136 * k, 25, Color(Signs.PALE, b), true, HORIZONTAL_ALIGNMENT_LEFT)
static func said(b: String, v: float) -> String:
	if b == "react": return "%.3f ث" % v
	if b.begins_with("drag"): return "%.2f ث" % v
	if b.begins_with("race:"): return "%d:%05.2f" % [int(v) / 60, fmod(v, 60)]
	return {"speed": "%d كم/س", "combo": "×%d", "rate": "%d%%"}.get(b, "%d") % roundi(v)
