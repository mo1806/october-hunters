extends Control
# What is written over the picture where friends meet: where we are, who called for a race, the keys. On a phone also the thumb stick and the buttons.
var meet: Node
var font: Font
var lines := []                  # [text, colour, seconds]
var stick := Vector2.ZERO
var swipe := Vector2.ZERO
var fingers := {}                # finger -> [from, now, button]
var phone := false
func _ready() -> void: font = meet.world.font; mouse_filter = MOUSE_FILTER_IGNORE; layout_direction = LAYOUT_DIRECTION_LTR; phone = Prefs.phone_like()
func say(t: String, c: Color, long := 1.6) -> void: lines.push_front([t, c, long]); lines = lines.slice(0, 4)
func did(_k: String) -> void: pass
func stain(_k: String) -> void: pass
func took() -> Vector2: var s := swipe; swipe = Vector2.ZERO; return s
func fresh() -> void: fingers.clear(); stick = Vector2.ZERO; swipe = Vector2.ZERO
func calls() -> Dictionary: return meet.net.call_ if meet.net else {}
func _process(d: float) -> void:
	for l in lines: l[2] -= d
	lines = lines.filter(func(l): return l[2] > 0.0)
	visible = not meet.busy()
	var pads: Control = meet.main.pads if meet.main else null
	if pads: pads.crew = false; var show_: bool = meet.foot() == null and not meet.busy() and not meet.duel.watching; if pads.visible != show_: pads.visible = show_; pads.clear()
	queue_redraw()
# ---------- the buttons of a phone ----------
func unit() -> float: return minf(size.y, size.x / 1.5)
func spots() -> Dictionary:   # name -> middle, half size, words
	var h := unit(); var w := size.x; var d := {}; var walk: bool = meet.foot() != null; var D: Node = meet.duel; var ds: String = D.st()
	if D.mine(): return d
	if ds == "ask" and meet.net.id in [meet.net.duel.by, meet.net.duel.to]:
		if D.asked(): d["yes"] = [Vector2(w * 0.5 + h * 0.12, h * 0.60), h * 0.08, "اقبل"]
		d["no"] = [Vector2(w * 0.5 - h * 0.12 if D.asked() else w * 0.5, h * 0.60), h * 0.08, "لأ" if D.asked() else "الغي"]
	if D.watching: d["duel"] = [Vector2(w * 0.5, h * 0.155), h * 0.062, "ارجع"]; return d
	if walk:
		if ds != "ask": d["duel"] = [Vector2(w * 0.5 + h * 0.28, h * 0.155), h * 0.055, "اتفرج" if D.pair.size() else "دراج"]
		d["step"] = [Vector2(w - h * 0.17, size.y - h * 0.22), h * 0.115, "اركب"]; d["pose"] = [Vector2(w - h * 0.41, size.y - h * 0.15), h * 0.085, "حركة"]; d["photo"] = [Vector2(w - h * 0.17, size.y - h * 0.49), h * 0.085, "صوّر"]; d["stop"] = [Vector2(w * 0.5, h * 0.155), h * 0.055, "وقفة"]; d["race"] = [Vector2(w * 0.5 + h * 0.14, h * 0.155), h * 0.055, _race_word()]
		if meet.net and meet.net.get("talk"): d["mic"] = [Vector2(w * 0.5 - h * 0.14, h * 0.155), h * 0.055, "مايك"]
	else:
		var flip: bool = Prefs.d.touch_flip
		for q in [["step", "انزل", 0.12], ["photo", "صوّر", 0.27], ["race", _race_word(), 0.42]] + ([["duel", "اتفرج" if D.pair.size() else "دراج", 0.57]] if ds != "ask" else []): d[q[0]] = [Vector2(h * q[2] if flip else w - h * q[2], h * 0.40), h * 0.062, q[1]]
	return d
func _keys(a: Array) -> String: return "   •   ".join(a.map(func(q): return "\u200f\u2066%s\u2069 %s" % q))   # each key stays beside its word
func _race_word() -> String: return "سباق" if calls().is_empty() else "اطلع" if calls()["in"].has(meet.net.id) else "ادخل"
func _input(e: InputEvent) -> void:
	if not phone or meet.busy(): return
	if e is InputEventScreenTouch:
		if e.pressed:
			var k := ""; var s := spots()
			for q in s: if e.position.distance_to(s[q][0]) < s[q][1] * 1.2: k = q
			fingers[e.index] = [e.position, e.position, k]
			if k == "": return
			get_viewport().set_input_as_handled()
			if k == "stop": fresh(); meet.main._back.call_deferred()
			elif k == "race": meet.call_race()
			elif k == "mic": meet.net.talk.toggle()
			else: meet.press.call_deferred(k)
		else: fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		if fingers[e.index][2] == "" and fingers[e.index][0].x > size.x * 0.42: swipe += e.relative * 1000.0 / unit()
		fingers[e.index][1] = e.position
	else: return
	stick = Vector2.ZERO
	for f in fingers.values(): if f[2] == "" and f[0].x <= size.x * 0.42 and meet.foot(): stick = ((f[1] - f[0]) / (unit() * 0.15)).limit_length(1.0)
# ---------- drawing ----------
const Signs := preload("res://ui/signs.gd")
var skin := StyleBoxFlat.new()
static var plate_: StyleBoxFlat
func _plate(o: Rect2, k: float) -> void:
	if not plate_: plate_ = StyleBoxFlat.new(); plate_.bg_color = Color(0.043, 0.055, 0.082, 0.66)
	plate_.set_corner_radius_all(int(10 * k)); draw_style_box(plate_, o)
func t(s: String, p: Vector2, z: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	z = maxi(z, 1)
	draw_string_outline(font, p, s, al, w, z, maxi(2, z / 8), Color(0, 0, 0, 0.55 * c.a)); draw_string(font, p, s, al, w, z, c)
func _draw() -> void:
	var W := size.x; var H := size.y; var k := minf(H / 1080.0, W / 1728.0); var y: float = 60 * k if not phone else 250 * k; var c := HORIZONTAL_ALIGNMENT_CENTER; var gold := Color("ffc315")
	var top: String = meet.Yard.LIST[meet.cfg.meet].name + "   •   " + ("لوحدك" if meet.here() == 1 else "%d صحاب" % meet.here()); var code: String = meet.net.code if meet.net and meet.net.host else ""
	if code != "": top += "   •   الكود  \u2066%s\u2069" % code
	var z := maxi(1, int(27 * k)); var tw := font.get_string_size(top, 0, -1, z).x + 50 * k
	if not phone or code != "": var ty := 26 * k; _plate(Rect2(W / 2 - tw / 2, ty, tw, 50 * k), k); draw_string(font, Vector2(0, ty + 35 * k), top, c, W, z, Color.WHITE)
	y = 150 * k if not phone else 290 * k
	var q := calls()
	if not q.is_empty():   # who comes along for a race
		var mine: bool = q["in"].has(meet.net.id); var who := "، ".join(q["in"].filter(func(p): return meet.net.people.has(p)).map(func(p): return meet.net.people[p].name)); var bw := 760 * k; var bx := W / 2 - bw / 2
		_plate(Rect2(bx, y - 48 * k, bw, 176 * k), k); draw_rect(Rect2(bx, y + 122 * k, bw * clampf(q.left / q.of, 0, 1), 6 * k), gold); t("%d" % ceili(maxf(0, q.left)), Vector2(bx + 24 * k, y + 60 * k), int(100 * k), gold, HORIZONTAL_ALIGNMENT_LEFT)
		t("سباق! مين داخل؟", Vector2(bx, y + 4 * k), int(42 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, bw - 26 * k); t(who, Vector2(bx + 170 * k, y + 52 * k), int(27 * k), Color(0.6, 1, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, bw - 196 * k)
		t(("إنت داخل" if mine else "إنت مش داخل، هتتفرج") + ("" if phone else ("   •   G  اطلع" if mine else "   •   G  ادخل السباق")), Vector2(bx, y + 98 * k), int(28 * k), gold if mine else Color(1, 0.72, 0.6), HORIZONTAL_ALIGNMENT_RIGHT, bw - 26 * k); y += 200 * k
	y = _duel(W, y, k, gold)
	for i in lines.size(): t(lines[i][0], Vector2(0, y + i * 50 * k), int(38 * k), Color(lines[i][1], clampf(lines[i][2] * 2.0, 0, 1)), c, W)
	var walk: bool = meet.foot() != null
	if not phone:
		var keys: String = _keys([["F", "اركب"], ["Shift", "اجري"], ["1-5", "وقفات"], ["P", "صوّر"], ["G", "سباق"], ["Z", "دراج"]]) if walk else _keys([["F", "انزل"], ["P", "صوّر"], ["G", "سباق"], ["Z", "دراج"], ["H", "كلاكس"], ["R", "مكانك"]])
		if meet.net and meet.net.get("talk"): keys += "   •   " + _keys([["B", "المايك"]])
		if meet.duel.watching: keys = _keys([["Z", "ارجع مكانك"]])
		elif meet.duel.mine() and meet.duel.st() == "end": keys = "راجعين للتجمّع"
		elif meet.duel.mine(): keys = _keys([["W", "بنزين"], ["Shift", "نيترو"], ["R", "انسحب"]])
		elif meet.duel.pair.size(): keys = keys.replace("دراج", "اتفرج من جنبهم")
		var kz := maxi(1, int(24 * k)); var kw := font.get_string_size(keys, 0, -1, kz).x + 44 * k; _plate(Rect2(W / 2 - kw / 2, H - 66 * k, kw, 44 * k), k); draw_string(font, Vector2(0, H - 36 * k), keys, c, W, kz, Color(1, 1, 1, 0.86))
		if not walk and not meet.duel.watching: t("%d" % roundi(absf(meet.me.car.speed) * 3.6), Vector2(W - 300 * k, H - 50 * k), int(84 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 150 * k); t("كم/س", Vector2(W - 140 * k, H - 54 * k), int(26 * k), Color(1, 1, 1, 0.7))
	else:
		if meet.busy(): return
		var h := unit(); var s := spots()
		for n in s:
			if n == "mic": continue   # drawn below
			var lit := fingers.values().any(func(f): return f[2] == n); var o: Vector2 = s[n][0]; var r: float = s[n][1]; var gold_: bool = lit or n == "yes" or n == "step" and walk; var ink := Color("0b0d11"); var pc := ink if gold_ else Color.WHITE; var iz := r * 0.98   # the same skin as the driving buttons
			skin.bg_color = Color("ffe27a") if lit else Color(1, 0.768, 0.078, 0.88) if gold_ else Color(ink, 0.5); skin.set_corner_radius_all(int(r * 0.62)); skin.corner_detail = 6; draw_style_box(skin, Rect2(o - Vector2(r, r), Vector2(r, r) * 2.0))
			draw_texture_rect(Signs.pic({"step": "car" if walk else "door-exit", "pose": "user", "photo": "camera", "race": "flag", "stop": "pause", "duel": "eye" if meet.duel.pair.size() else "traffic-cone", "yes": "check", "no": "x"}[n]), Rect2(o - Vector2(iz * 0.5, iz * 0.70), Vector2(iz, iz)), false, pc); draw_string(font, o + Vector2(-r, r * 0.72), s[n][2], c, r * 2, maxi(1, int(r * 0.42)), pc)
		if walk and not meet.duel.watching: var o := Vector2(h * 0.28, H - h * 0.24); draw_arc(o, h * 0.15, 0, TAU, 40, Color(1, 1, 1, 0.22), 5); draw_circle(o + stick * h * 0.15, h * 0.055, Color(1, 1, 1, 0.4))
	if meet.net and meet.net.get("talk") and (not phone or s_has_mic()):   # our own microphone, always in sight
		var st: int = meet.Mic.state(meet.net, meet.net.id); var o := Vector2(74 * k, H - 74 * k) if not phone else Vector2(spots().mic[0]); var rr := (40.0 * k if not phone else unit() * 0.055) * (1.0 + 0.10 * absf(sin(Time.get_ticks_msec() * 0.007)) if st == 3 else 1.0); draw_texture_rect(meet.Mic.sign_(maxi(1, st)), Rect2(o - Vector2(rr, rr), Vector2(rr, rr) * 2), false)

func s_has_mic() -> bool: return spots().has("mic")
# ---------- two of them race ----------
func _iso(n: Variant) -> String: return "\u2068%s\u2069" % n
func _duel(W: float, y: float, k: float, gold: Color) -> float:
	var D: Node = meet.duel; var q: Dictionary = D.now(); var c := HORIZONTAL_ALIGNMENT_CENTER; var rt := HORIZONTAL_ALIGNMENT_RIGHT; var lf := HORIZONTAL_ALIGNMENT_LEFT
	if q.is_empty(): return y
	var a: String = q.names.get(q.by, "؟"); var b: String = q.names.get(q.to, "؟")
	if q.st == "ask":
		var bw := 760 * k; var bx := W / 2 - bw / 2; var me_: int = meet.net.id; _plate(Rect2(bx, y - 48 * k, bw, 176 * k), k); draw_rect(Rect2(bx, y + 122 * k, bw * clampf(q.left / 15.0, 0, 1), 6 * k), gold); t("%d" % ceili(maxf(0, q.left)), Vector2(bx + 24 * k, y + 60 * k), int(100 * k), gold, lf)
		t("تحدي دراج من " + _iso(a) + "!" if me_ == q.to else "مستنيين رد " + _iso(b) if me_ == q.by else "دراج: %s ضد %s" % [_iso(a), _iso(b)], Vector2(bx + 150 * k, y + 4 * k), int(40 * k), Color.WHITE, rt, bw - 176 * k); t("ربع ميل، 402 متر" if q.len > 300 else "تُمن ميل، 201 متر", Vector2(bx + 150 * k, y + 52 * k), int(27 * k), Color(0.6, 1, 0.7), rt, bw - 176 * k)
		if not phone: t(_keys([["Z", "اقبل"], ["X", "ارفض"]]) if me_ == q.to else _keys([["X", "الغي"]]) if me_ == q.by else "هتتفرجوا من مكانكم", Vector2(bx + 150 * k, y + 98 * k), int(28 * k), gold, rt, bw - 176 * k)
		return y + 200 * k
	if q.st == "run":
		var n: int = D.step(q); var foul: bool = D.mine() and D.react < 0.0
		if D.mine() and q.t < q.go + 1.4:   # the lamps, large
			var r := 40 * k; _plate(Rect2(W / 2 - 250 * k, y - 48 * k, 500 * k, 118 * k), k)
			for i in 4: draw_circle(Vector2(W / 2 + (i - 1.5) * 116 * k, y + 11 * k), r, (Color(1, 0.12, 0.08) if foul else Color(0.1, 1, 0.25)) if i == 3 and (n == 4 or foul) else Color(1, 0.6, 0.05) if i < 3 and n > i and n < 4 else Color(1, 1, 1, 0.12))
			t("طلعت بدري!" if foul else "انطلق!" if n == 4 else "استنى الأخضر، اللي يطلع بدري يخسر", Vector2(0, y + 118 * k), int(34 * k), Color(1, 0.4, 0.3) if foul else Color(0.5, 1, 0.6) if n == 4 else Color.WHITE, c, W); y += 170 * k
		else:
			var bw := 860 * k; var bx := W / 2 - bw / 2; _plate(Rect2(bx - 24 * k, y - 44 * k, bw + 48 * k, 132 * k), k)
			for i in D.pair.size():   # how far each has come
				var r: Racer = D.pair[i]; var ry: float = y - 4 * k + i * 56 * k; var f: float = 0.0 if r.gone else clampf((D.strip().where(r.car.global_position).x + r.car.size.z / 2) / q.len, 0, 1); var cc := gold if r == meet.me else Color(0.55, 0.85, 1.0) if i else Color.WHITE
				t(r.name, Vector2(bx, ry), int(26 * k), cc, rt, 190 * k); draw_rect(Rect2(bx + 210 * k, ry - 14 * k, 500 * k, 10 * k), Color(1, 1, 1, 0.16)); draw_rect(Rect2(bx + 210 * k, ry - 14 * k, 500 * k * f, 10 * k), cc)
				var done: Array = q.res.get(r.peer, []); t(_time(done) if done.size() else "%.1f" % maxf(0.0, q.t - q.go), Vector2(bx + 730 * k, ry), int(28 * k), cc, lf)
			y += 130 * k
		return y
	var bw := 900 * k; var bx := W / 2 - bw / 2; _plate(Rect2(bx, y - 48 * k, bw, 262 * k), k); var win: String = q.names.get(q.win, "")   # who won
	t("تعادل، محدش وصل" if win == "" else "كسبت!" if q.win == meet.net.id else "الفوز لـ " + _iso(win), Vector2(bx, y + 14 * k), int(52 * k), gold, c, bw)
	for z in [[640, 230, "الاسم"], [430, 190, "الوقت"], [230, 190, "رد الفعل"], [20, 200, "السرعة"]]: t(z[2], Vector2(bx + z[0] * k, y + 66 * k), int(23 * k), Color(1, 1, 1, 0.6), c, z[1] * k)
	for i in 2:
		var p: int = q.to if i else q.by; var v: Array = q.res.get(p, [0.0, 9999.0, 0.0, false]); var ry: float = y + (116 + i * 52) * k; var cc := gold if p == q.win else Color.WHITE; var there: bool = v[1] < 9000.0
		for z in [[640, 230, q.names.get(p, "؟")], [430, 190, _time(v)], [230, 190, "طلع بدري" if v[3] else "%.3f" % v[0] if there else "-"], [20, 200, "%d كم/س" % roundi(v[2]) if there else "-"]]: t(z[2], Vector2(bx + z[0] * k, ry), int(30 * k), Color(1, 0.4, 0.3) if v[3] and z[0] == 230 else cc, c, z[1] * k)
	return y + 290 * k
func _time(v: Array) -> String: return "%.3f" % v[1] if v[1] < 9000.0 else "ما وصلش"
