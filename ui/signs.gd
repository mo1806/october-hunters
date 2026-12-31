extends RefCounted
# The look of the pages: blue road signs with a white rim, a sign for every word, and drawn keyboards, pads and roads. Always loaded by its path: a small update cannot teach the game new class names.
# The signs are Tabler Icons (MIT), white, 144 points.
const DIR := "res://assets/ui/signs/"
const TOP := Color("1450b8"); const LOW := Color("0a3585"); const YELLOW := Color("ffc315"); const INK := Color("121418"); const PALE := Color("f5f6f3")
const DRIVE := Color("ffc315"); const THROW := Color("ff7a45"); const VIEW := Color("5fc8ff"); const CAR := Color("7fe08a"); const VOICE := Color("d79bff")
const GROUPS := [["السواقة", DRIVE], ["الرمي", THROW], ["الكاميرا", VIEW], ["العربية", CAR], ["الصوت", VOICE]]
class Pics:   # a class inside sees its neighbours, not the functions around it
	static var kept := {}
	static func pic(n: String) -> Texture2D:
		if not kept.has(n): kept[n] = load(DIR + n + ".svg") if ResourceLoader.exists(DIR + n + ".svg") else null
		return kept[n]
static func pic(n: String) -> Texture2D: return Pics.pic(n)
# what stands for which words: the longest beginning wins
const WORDS := {
	"غيّر المكان": "map-pin", "قواعد السباق": "adjustments", "ارجعوا للأوضة": "users", "شكلك": "shirt", "ابدأ سباق": "flag", "دراج": "traffic-cone", "اقبل": "check", "المسافة": "route", "رجوع للتجمّع": "users",
	"كمّل": "f-player-play", "كمل": "f-player-play", "من الأول": "refresh", "ظبّط السباق": "adjustments", "صوّر": "camera", "الإعدادات": "settings", "الرئيسية": "home", "المايك": "microphone", "الصوت": "volume", "على الخريطة": "map", "البنزينة": "gas-station", "طريقة التحكم": "device-gamepad-2",
	"ابدأ": "flag", "انطلق": "flag", "سباق تاني": "refresh", "السباق الجاي": "flag", "بطولة جديدة": "trophy", "دور تاني": "refresh", "سيب البطولة": "door-exit", "اخرج": "door-exit", "رجوع للأوضة": "users", "شوف أحسن": "photo", "غيّر العربية": "car", "غيّر الباقي": "refresh", "سواقتك": "steering-wheel", "انسخ الكود": "copy", "اتنسخ": "check", "الصق": "clipboard", "ادخل": "login", "افتح أوضة": "plus", "أنا جاهز": "circle-check", "استنى": "clock", "أوضة ": "users", "الورشة": "tools", "الشكل والنمرة": "paint", "افتح الأبواب": "car-suv", "سباق رقم": "flag", "ورشة": "tools", "سوق المستعمل": "car", "صيانة": "tools", "بيع": "star", "احفظ الصورة": "photo", "عزل الخلفية": "sparkles", "إخفاء": "eye", "استضافة": "plus", "انضمام": "login", "لاعب 1": "car", "لاعب 2": "car",
	# settings and rules
	"مستوى الجرافيك": "sparkles", "تكبير الصورة": "arrows-maximize", "موديل": "cpu", "إصدار": "cpu", "وضع الـ": "wand", "توليد الإطارات": "stack-2", "إضاءة شاملة": "bulb", "دقة اللعبة": "dimensions", "ثبّت على 60": "gauge", "ملء الشاشة": "maximize", "تثبيت الإطارات": "device-desktop", "اعرض عدد": "chart-bar", "نظام الرسم": "cpu", "المزيكا": "music", "كلام صحابك": "microphone", "بتسمع مين": "ear", "اسمك": "user", "الكاميرا": "camera", "التعليمات": "info-circle", "اسم المكان": "map-pin", "ابعت تقرير": "report", "بنزين لوحده": "gas-station", "حساسية": "steering-wheel", "حجم الزراير": "hand-finger", "البنزين": "arrows-exchange",
	"تبدأ من": "map-pin", "طول السباق": "route", "الطريق": "road", "النوع": "trophy", "المنافسين": "car", "عربيات بتجري": "car", "مستواهم": "brand-speedtest", "شرطة": "shield-star", "الزحمة": "traffic-cone", "السواقة": "steering-wheel", "الجو": "sun", "التكسير": "car-crash", "تكسير": "car-crash", "رادارات": "camera", "رمي": "target", "العربية اللي تتخبط": "car-crash", "راكب كمبيوتر": "user", "السواق": "user", "الراكب": "users", "التصوير السينمائي": "camera", "عربيتك": "car", "المعروض": "car"}
static func of(s: String) -> String:
	var best := ""; s = s.strip_edges()
	for w: String in WORDS: if s.begins_with(w) and w.length() > best.length(): best = w
	return WORDS.get(best, "")
# choices that are clear as a picture: only the chosen one also shows its word
const PICKS := {"نهار": "sun", "ليل": "moon", "شبورة": "cloud-fog", "مطر": "cloud-rain", "ليل ومطر": "cloud-storm", "شروق": "sunrise", "متغير": "refresh", "سباق": "flag", "بطولة 3": "trophy", "بطولة 5": "star", "مطاردة": "shield-star", "الصيد": "hand-finger", "ميكروباص": "bus", "كاميرا بعيدة": "car-suv", "كاميرا قريبة": "car", "الكبوت": "road", "من جوه العربية": "steering-wheel", "عصاية": "hand-finger", "زراير": "arrows-exchange", "دركسيون": "steering-wheel", "ميل الموبايل": "device-mobile"}
static func picks(opts: Array) -> bool: return opts.all(func(x): return PICKS.has(str(x)))
static func is_switch(opts: Array) -> bool: return opts.size() == 2 and opts[0] in ["أيوه", "شغال", "شغالة", "مفتوح"] and opts[1] in ["لأ", "مقفول", "مقفولة"]
static func is_road(opts: Array) -> bool: return opts.size() == 11 and str(opts[0]) == "0%"
# a sign: a coloured plate and a thin rim a little inside its edge
class Plate extends StyleBox:
	var out := StyleBoxFlat.new(); var rim := StyleBoxFlat.new(); var gap := 7.0
	func _init(c := TOP, r := 20.0, line := 4.0, lc := Color.WHITE, side := 26.0, top := 12.0, gap_ := 7.0) -> void:
		gap = gap_; out.bg_color = c; out.set_corner_radius_all(int(r)); out.shadow_color = Color(0, 0, 0, 0.32); out.shadow_size = int(r * 0.55); out.shadow_offset = Vector2(0, r * 0.22)
		rim.draw_center = false; rim.set_corner_radius_all(int(maxf(2.0, r - gap))); rim.set_border_width_all(int(maxf(1.0, line))); rim.border_color = lc; content_margin_left = side; content_margin_right = side; content_margin_top = top; content_margin_bottom = top
	func _draw(ci: RID, r: Rect2) -> void: out.draw(ci, r); rim.draw(ci, r.grow(-gap))
static func ic(n: String, s: float, c := Color.WHITE) -> TextureRect:
	var t := TextureRect.new(); t.texture = pic(n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(s, s); t.self_modulate = c; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; return t
# the steel bridge that carries the signs of the pause page
class Gantry extends Control:
	var k := 1.0; var hung: Array = []
	func _draw() -> void:
		var y := 250.0 * k; var a := Color("dfe3e7"); var b := Color("8b929a")
		for x in [95.0 * k, size.x - 131.0 * k]:
			draw_rect(Rect2(x, y - 20 * k, 36 * k, size.y), b); draw_rect(Rect2(x + 7 * k, y - 20 * k, 17 * k, size.y), a)
		var n := int((size.x - 120 * k) / (45 * k)); var step := (size.x - 120 * k) / n
		for i in n: draw_line(Vector2(60 * k + i * step, y + (12 if i % 2 else 56) * k), Vector2(60 * k + (i + 1) * step, y + (56 if i % 2 else 12) * k), Color("aab1b8"), 7 * k, true)
		for q in [0.0, 54.0]: draw_rect(Rect2(60 * k, y + q * k, size.x - 120 * k, 16 * k), b); draw_rect(Rect2(60 * k, y + q * k, size.x - 120 * k, 9 * k), a)
		for c: Control in hung:
			for q in [0.2, 0.8]: draw_rect(Rect2(c.position.x + c.size.x * q - 5 * k, y + 68 * k, 10 * k, 48 * k), Color("c5cad0"))
# on or off
class Switch extends Control:
	var on := false; var k := 1.0; var dark := false
	func _draw() -> void:
		var b := StyleBoxFlat.new(); b.set_corner_radius_all(int(size.y)); b.bg_color = Color("22a35a") if on else Color(0, 0, 0, 0.42); b.set_border_width_all(int(3 * k)); b.border_color = INK if dark else PALE; draw_style_box(b, Rect2(Vector2.ZERO, size))
		var r := size.y * 0.5; var c := Vector2(size.x - r if on else r, r); draw_circle(c, r * 0.68, PALE, true, -1.0, true); var s := r * 0.92; draw_texture_rect(Pics.pic("check" if on else "x"), Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color("148046") if on else Color("70757c"))
# how loud: a road with a car on it. A finger or the mouse drives it
class Road extends Control:
	signal went(i: int)
	var at := 0; var k := 1.0; var dark := false
	func _draw() -> void:
		var h := size.y; var r := Rect2(h * 0.5, h * 0.17, size.x - h, h * 0.66); var b := StyleBoxFlat.new(); b.set_corner_radius_all(int(h)); b.bg_color = Color("2b2f36"); b.set_border_width_all(int(3 * k)); b.border_color = INK if dark else PALE; draw_style_box(b, r.grow_individual(h * 0.3, 0, h * 0.3, 0))
		var x := r.position.x + r.size.x * at / 10.0; b.border_color = Color.TRANSPARENT; b.bg_color = Color("e0561f") if dark else YELLOW; b.set_border_width_all(0)
		if at > 0: draw_style_box(b, Rect2(r.position.x - h * 0.3 + 3 * k, r.position.y + 3 * k, x - r.position.x + h * 0.3, r.size.y - 6 * k))
		var d := r.position.x; while d < r.end.x: draw_rect(Rect2(d, h * 0.5 - 2.5 * k, 26 * k, 5 * k), Color(1, 1, 1, 0.85)); d += 48 * k
		draw_circle(Vector2(x, h * 0.5), h * 0.5, INK if dark else Color(0, 0, 0, 0.35), true, -1.0, true); draw_circle(Vector2(x, h * 0.5), h * 0.46, PALE, true, -1.0, true); var s := h * 0.64; draw_texture_rect(Pics.pic("car"), Rect2(x - s * 0.5, h * 0.5 - s * 0.5, s, s), false, Color("c4161c"))
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: went.emit(clampi(roundi((e.position.x - size.y * 0.5) / (size.x - size.y) * 10.0), 0, 10)); accept_event()
# ---------- the drawn controls. Each is laid out in points of its own and fills the place it gets
class Board extends Control:
	var font: Font; var full := Vector2(1400, 740); var u := 1.0; var o := Vector2.ZERO; var fb := StyleBoxFlat.new()
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; layout_direction = LAYOUT_DIRECTION_LTR; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _draw() -> void: u = minf(size.x / full.x, size.y / full.y); o = (size - full * u) * 0.5; paint()
	func paint() -> void: pass
	func box(x: float, y: float, w: float, h: float, c: Color, r := 14.0) -> void: fb.bg_color = c; fb.set_corner_radius_all(int(r * u)); draw_style_box(fb, Rect2(o + Vector2(x, y) * u, Vector2(w, h) * u))
	func sign_(n: String, x: float, y: float, s: float, c: Color) -> void: draw_texture_rect(Pics.pic(n), Rect2(o + Vector2(x - s * 0.5, y - s * 0.5) * u, Vector2(s, s) * u), false, c)
	func word(s: String, x: float, y: float, w: float, z: float, c: Color, al := HORIZONTAL_ALIGNMENT_CENTER) -> void: draw_string(font, o + Vector2(x, y) * u, s, al, w * u, maxi(1, int(z * u)), c)
	func disc(x: float, y: float, r: float, c: Color, edge := Color.TRANSPARENT) -> void:
		draw_circle(o + Vector2(x, y) * u, r * u, c, true, -1.0, true)
		if edge.a > 0.0: draw_arc(o + Vector2(x, y) * u, r * u, 0, TAU, 48, edge, 4 * u, true)
class Keys extends Board:
	const ROWS := [[["Esc", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "F11"], 0.0], [["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"], 0.5], [["A", "S", "D", "F", "G", "H", "J", "K", "L"], 0.8], [["Shift", "Z", "X", "C", "V", "B", "N", "M"], 0.0], [["Space"], 2.6]]
	var does := {"Esc": ["parking", "على جنب", CAR], "W": ["gas-station", "بنزين", DRIVE], "S": ["brake", "فرامل", DRIVE], "A": ["arrow-left", "شمال", DRIVE], "D": ["arrow-right", "يمين", DRIVE], "Space": ["hand-stop", "فرامل يد", DRIVE], "Shift": ["flame", "نيترو", DRIVE], "E": ["arrow-up", "ارمي قدام", THROW], "Q": ["arrow-down", "ارمي ورا", THROW], "G": ["arrows-exchange", "غيّر", THROW], "C": ["camera", "كاميرا", VIEW], "X": ["eye", "بص ورا", VIEW], "V": ["car", "المراية", VIEW], "P": ["photo", "صوّر", VIEW], "F11": ["maximize", "ملء الشاشة", VIEW], "1": ["arrow-left", "إشارة", CAR], "2": ["alert-triangle", "تقليب", CAR], "3": ["arrow-right", "إشارة", CAR], "H": ["speakerphone", "كلاكس", CAR], "R": ["arrow-back-up", "رجّعني", CAR], "T": ["users", "بدّلوا", CAR], "N": ["radio", "راديو", VOICE], "U": ["arrow-up", "ارفع", CAR], "I": ["arrow-down", "نزّل", CAR]}
	var down := ""   # the key a finger is on right now
	func _init() -> void: super(); full = Vector2(1392, 740)
	func _input(e: InputEvent) -> void:
		if e is InputEventKey and not e.echo: var n := OS.get_keycode_string(e.physical_keycode); var was := down; down = n if e.pressed else ""; if was != down: queue_redraw()
	func key(n: String, x: float, y: float, w: float, d: Array) -> void:
		var k := 106.0
		if d.is_empty(): box(x, y, w, k, Color(1, 1, 1, 0.12)); word(n, x, y + 64, w, 26, Color(1, 1, 1, 0.38)); return
		var hit := down != "" and (n == down or n == "" and down == str(d[3])); box(x, y + 7, w, k, Color(0, 0, 0, 0.36)); box(x, y + (6 if hit else 0), w, k, PALE if hit else d[2]); y += 6 if hit else 0; word(n, x + 9, y + 24, w, 21, Color(INK, 0.78), HORIZONTAL_ALIGNMENT_LEFT); sign_(d[0], x + w * 0.5 + (12 if n.length() > 1 and w < 120 else 0), y + 49, 46, INK); word(d[1], x - 10, y + 95, w + 20, 19 if d[1].length() < 9 else 17, INK)
	func paint() -> void:
		var y := 0.0
		for r in ROWS:
			var x: float = r[1] * 106.0
			for n: String in r[0]: var w := 551.0 if n == "Space" else 164.0 if n == "Shift" else 106.0; key(n, x, y, w, does.get(n, [])); x += w + 10.0
			y += 118.0
		for q in [["Up", 1160, 354, "gas-station", "بنزين"], ["Left", 1044, 472, "arrow-left", "شمال"], ["Down", 1160, 472, "brake", "فرامل"], ["Right", 1276, 472, "arrow-right", "يمين"]]: key("", q[1], q[2], 106, [q[3], q[4], DRIVE, q[0]])
		var gx := full.x
		for g in GROUPS: var w := font.get_string_size(g[0], 0, -1, 28).x; gx -= 30; box(gx, 664, 28, 28, g[1], 8); word(g[0], gx - w - 14, 688, w + 6, 28, PALE); gx -= w + 54
class Gamepad extends Board:
	func _init() -> void: super(); full = Vector2(1400, 740)
	func side_(y: float, n: String, s: String, c: Color, right: bool, tag := "") -> void:
		var x := 1130.0 if right else 198.0; box(x, y, 72, 72, c, 20); sign_(n, x + 36, y + 36, 46, INK)
		if right: word(s, x + 88, y + 47, 220, 29, PALE, HORIZONTAL_ALIGNMENT_LEFT)
		else: word(s, x - 236, y + 47, 220, 29, PALE, HORIZONTAL_ALIGNMENT_RIGHT)
		if tag != "": box(x - 58 if right else x + 82, y + 17, 48, 38, Color(0, 0, 0, 0.4), 10); word(tag, x - 58 if right else x + 82, y + 44, 48, 22, PALE)
	func paint() -> void:
		var c := PackedVector2Array(); var p := Curve2D.new(); var m := 700.0
		for q in [[-215, 122, -90, 6, 60, -4], [-110, 156, -40, 0, 40, 0], [110, 156, -40, 0, 40, 0], [215, 122, -60, -4, 90, 6], [368, 400, -20, -160, 14, 80], [300, 560, 60, 14, -66, -14], [130, 470, 60, 0, -40, 0], [-130, 470, 40, 0, -60, 0], [-300, 560, 66, -14, -60, 14], [-368, 400, -14, 80, 20, -160], [-215, 122, -90, 6, 60, -4]]: p.add_point(o + Vector2(m + q[0], q[1]) * u, Vector2(q[2], q[3]) * u, Vector2(q[4], q[5]) * u)
		c = p.tessellate(5, 2.0); draw_colored_polygon(c.slice(0, -1), Color("20242b")); draw_polyline(c, Color("9aa6b8"), 5 * u, true)
		for q in [["LT", -300, 0, 60, DRIVE], ["LB", -300, 66, 44, THROW], ["RT", 180, 0, 60, DRIVE], ["RB", 180, 66, 44, THROW]]: box(m + q[1], q[2], 120, q[3], q[4], 14); word(q[0], m + q[1], q[2] + q[3] * 0.5 + 10, 120, 28, INK)
		disc(m - 220, 236, 62, INK, Color("59616b")); sign_("steering-wheel", m - 220, 236, 78, DRIVE); disc(m + 112, 372, 54, INK, Color("59616b")); sign_("speakerphone", m + 112, 372, 56, CAR)
		for q in [["Y", 0, -58, CAR], ["X", -58, 0, VIEW], ["B", 58, 0, DRIVE], ["A", 0, 58, DRIVE]]: disc(m + 220 + q[1], 236 + q[2], 31, q[3]); word(q[0], m + 189 + q[1], 247 + q[2], 62, 30, INK)
		disc(m - 112, 372, 58, INK, Color("59616b")); box(m - 126, 332, 28, 80, Color("59616b"), 6); box(m - 152, 358, 80, 28, Color("59616b"), 6)
		for q in [[0, -28, VIEW], [0, 28, CAR], [-28, 0, CAR], [28, 0, VOICE]]: box(m - 112 + q[0] - 12, 372 + q[1] - 12, 24, 24, q[2], 5)
		for q in [[-52, "arrows-exchange", THROW], [52, "parking", CAR]]: disc(m + q[0], 236, 24, q[2]); sign_(q[1], m + q[0], 236, 30, INK)
		var l := [["brake", "فرامل", DRIVE, "LT"], ["arrow-down", "ارمي ورا", THROW, "LB"], ["arrows-exchange", "غيّر", THROW, ""], ["steering-wheel", "دركسيون", DRIVE, ""], ["car", "المراية", VIEW, "↑"], ["alert-triangle", "إشارات", CAR, "←"], ["users", "بدّلوا", CAR, "↓"], ["radio", "راديو", VOICE, "→"]]
		for i in l.size(): side_(i * 84.0, l[i][0], l[i][1], l[i][2], false, l[i][3])
		var r := [["gas-station", "بنزين", DRIVE, "RT"], ["arrow-up", "ارمي قدام", THROW, "RB"], ["parking", "على جنب", CAR, ""], ["arrow-back-up", "رجّعني", CAR, "Y"], ["camera", "كاميرا", VIEW, "X"], ["flame", "نيترو", DRIVE, "B"], ["hand-stop", "فرامل يد", DRIVE, "A"], ["speakerphone", "كلاكس", CAR, ""]]
		for i in r.size(): side_(i * 84.0, r[i][0], r[i][1], r[i][2], true, r[i][3])
		word("دوس على العصاية الشمال: بص ورا", m - 300, 690, 600, 26, Color(1, 1, 1, 0.75))
class Rider extends Board:   # sitting beside the driver: the mouse
	func paint() -> void:
		var m := 700.0; box(m - 150, 70, 300, 480, Color("9aa6b8"), 150); box(m - 144, 76, 288, 468, Color("20242b"), 146)
		var l := StyleBoxFlat.new(); l.bg_color = THROW; l.corner_radius_top_left = int(128 * u); draw_style_box(l, Rect2(o + Vector2(m - 130, 92) * u, Vector2(108, 180) * u)); l = StyleBoxFlat.new(); l.bg_color = CAR; l.corner_radius_top_right = int(128 * u); draw_style_box(l, Rect2(o + Vector2(m + 22, 92) * u, Vector2(108, 180) * u))
		box(m - 13, 120, 26, 90, Color("59616b"), 13); sign_("target", m - 72, 196, 66, INK); sign_("window", m + 72, 196, 66, INK); sign_("eye", m, 400, 110, VIEW)
		for q in [[m - 480, 160, "target", "ارمي", THROW, true], [m + 392, 160, "window", "الشباك", CAR, false], [m + 392, 356, "eye", "لف وبص", VIEW, false], [m - 480, 356, "arrows-exchange", "غيّر   G", THROW, true]]: box(q[0], q[1], 88, 88, q[4], 24); sign_(q[2], q[0] + 44, q[1] + 44, 56, INK); word(q[3], q[0] + (-256 if q[5] else 104), q[1] + 57, 240, 34, PALE, HORIZONTAL_ALIGNMENT_RIGHT if q[5] else HORIZONTAL_ALIGNMENT_LEFT)
		for q in [[m - 380, 144, m - 140, 178], [m + 380, 144, m + 140, 178]]: draw_line(o + Vector2(q[0], 204) * u, o + Vector2(q[2], 196) * u, Color(1, 1, 1, 0.4), 4 * u, true)
