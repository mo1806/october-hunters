# The pages of the place where friends meet: the room before it, the pause in it, choosing another place, the picture booth.
# m is ui/main.gd; everything is built from its own plates and buttons.
const Yard := preload("res://world/yard.gd")
static func called(m: Node) -> bool: return m.net.on and (m.net.host and m.gathering or not m.net.people.get(1, {}).get("meet", {}).is_empty())
static func now(m: Node) -> Dictionary: return m.net.people.get(1, {}).get("meet", {"at": Prefs.d.meet_at, "sky": Prefs.d.meet_sky})
static func set_out(m: Node) -> void:   # host: everybody into the place
	var q: Dictionary = m.net.meet; m.net.gather({"mode": "net", "meet": int(q.at), "sky": int(q.sky), "seed": randi() % 100000, "stage": 0, "auto": OS.get_cmdline_user_args().has("--auto"), "damage": false, "throws": false, "radar": false})
static func choose(m: Node, at: int, sky: int) -> void:   # host
	Prefs.d.meet_at = at; Prefs.d.meet_sky = sky; Prefs.save(); m.net.call_meet({"at": at, "sky": sky})
# ---------- pieces ----------
static func code(m: Node, v: Node, high := 74) -> Button:   # the number plate with the code, and the button that copies it
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", m._flat(Color("f3f3ee"), 14, 5, m.INK, 6, 6)); v.add_child(p); var c: Label = m._text(p, " ".join(m.net.code.split("")), high if m.net.code.length() < 6 else high - 14, m.INK, true, true); c.text_direction = Control.TEXT_DIRECTION_LTR
	var b: Button = m._btn(v, "انسخ الكود", func(): pass); b.pressed.connect(func(): DisplayServer.clipboard_set(m.net.code); b.text = "اتنسخ. ابعته لصحابك"); return b
static func cards(m: Node, v: Node, at: int, wide: float, pick: Callable) -> Array:   # a picture of each place
	var h := HBoxContainer.new(); h.layout_direction = Control.LAYOUT_DIRECTION_RTL; h.add_theme_constant_override("separation", int(10 * m._k())); v.add_child(h); var out := []; var k: float = m._k(); var w := (wide - 40.0) / Yard.LIST.size(); var high := w * 0.62
	for i in Yard.LIST.size():
		var q: Dictionary = Yard.LIST[i]; var b: Button = m._btn(h, q.name, pick.bind(i)); b.custom_minimum_size = Vector2(w, high + 46.0) * k; b.clip_text = true; b.add_theme_font_size_override("font_size", int(22 * k)); b.tooltip_text = q.about
		for z in [["normal", m.YELLOW if i == at else Color("101d2deb"), Color("c2dae750")], ["hover", m.YELLOW if i == at else Color("24374d"), m.YELLOW], ["pressed", m.YELLOW, m.YELLOW], ["focus", m.YELLOW if i == at else Color.TRANSPARENT, m.PALE]]:
			var s: StyleBoxFlat = m._flat(z[1], 9, 4.0 if z[0] == "focus" else 1.5, z[2], 6, 0); s.content_margin_top = high * k; b.add_theme_stylebox_override(z[0], s)
		for c in ["font_focus_color", "font_hover_color", "font_color"]: b.add_theme_color_override(c, m.INK if i == at else m.PALE)
		var f := "res://assets/ui/meet/%s.webp" % q.id; var t := TextureRect.new(); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; b.add_child(t); t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); t.offset_left = 6 * k; t.offset_right = -6 * k; t.offset_top = 6 * k; t.offset_bottom = -44 * k
		if ResourceLoader.exists(f): t.texture = load(f)
		b.set_meta("id", "place%d" % i); out.append(b)
	return out
static func hours(m: Node, v: Node, sky: int, pick: Callable) -> Control: return m._row(v, "الوقت والجو", Weather.NAMES, sky, pick)
# ---------- the room ----------
static func lobby(m: Node) -> void:
	var had: Control = m.get_viewport().gui_get_focus_owner(); var keep: String = had.get_meta("id", "") if had and m.page_name == "lobby" else ""; m.rules_for = ""; m._page(0.45, "lobby"); m._preview(); var n: Net = m.net
	if n.host and n.meet.is_empty(): n.meet = {"at": clampi(Prefs.d.meet_at, 0, Yard.LIST.size() - 1), "sky": clampi(Prefs.d.meet_sky, 0, Weather.NAMES.size() - 1)}; n.people[1]["meet"] = n.meet
	var q := now(m); var left: float = m._wide() - 128 - 600; m._head("تجمّع " + n.people.get(1, {"name": "..."}).name, m._leave_room); var focus := {}
	if n.get("talk"): var mic := Button.new(); mic.focus_mode = Control.FOCUS_NONE; mic.pressed.connect(n.talk.toggle); m._put(mic, -254, 52, 230, 58); mic.add_child(m.Mic.new(n.talk, mic, Prefs.phone_like()))
	var c: VBoxContainer = m._box(64, 140, 560, true)
	if n.host:
		if n.code != "": focus["copy"] = code(m, c)
		var say: VBoxContainer = m._panel(c); m._text(say, n.code_note, 23, m.PALE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; m._text(say, "على نفس الواي فاي هيلاقوا الأوضة لوحدهم", 22, m.SOFT)
	focus["car"] = m._sign(c, "غيّر العربية", func(): m._garage(m._lobby), false, 76); focus["way"] = m._sign(c, "سواقتك: " + m.WAYS[Prefs.d.handling], func(): Prefs.d.handling = 1 - Prefs.d.handling; Prefs.save(); m._lobby(), false, 76)
	var looks := Person.LOOKS; focus["look"] = m._sign(c, "شكلك: " + {"hoodie": "أبو كنيش", "sport": "كابتن", "tee": "روك", "white": "الحاج", "hijab": "الأبلة"}.get(Prefs.d.look, ""), func(): Prefs.d.look = looks[(looks.find(Prefs.d.look) + 1) % looks.size()]; Prefs.save(); n.update(); m._lobby(), false, 76)
	var col: VBoxContainer = m._box(-64, 140, left, true); col.add_theme_constant_override("separation", int(12 * m._k())); var line := []
	if n.host:
		var v: VBoxContainer = m._panel(col); m._text(v, "هتتجمعوا فين؟", 30, m.PALE, false, true); var cs := cards(m, v, int(q.at), left - 64, func(i: int): choose(m, i, int(n.meet.sky)); m._lobby()); for b in cs: focus[b.get_meta("id")] = b
		var row := hours(m, v, int(q.sky), func(i: int): choose(m, int(n.meet.at), i)); row.set_meta("id", "sky"); focus["sky"] = row; line = [cs[int(q.at)], row]
	elif n.people.size() > 0:
		var v: VBoxContainer = m._panel(col); var h := HBoxContainer.new(); h.layout_direction = Control.LAYOUT_DIRECTION_RTL; v.add_child(h); var p: Dictionary = Yard.LIST[clampi(int(q.at), 0, 4)]; var t := TextureRect.new(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = Vector2(430, 262) * m._k(); h.add_child(t); var f := "res://assets/ui/meet/%s.webp" % p.id
		if ResourceLoader.exists(f): t.texture = load(f)
		var w := VBoxContainer.new(); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; w.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(w); m._text(w, p.name, 46, m.YELLOW, false, true); m._text(w, p.about, 27, m.PALE); m._text(w, Weather.NAMES[clampi(int(q.sky), 0, 5)], 27, m.SOFT)
	var who: VBoxContainer = m._panel(col); m._text(who, "بيوصّل بالأوضة، ثانية واحدة" if n.people.is_empty() else "إنت لوحدك لسه. ابعت الكود، أو ادخل وهم يحصّلوك" if n.people.size() == 1 else "%d صحاب" % n.people.size(), 28, m.PALE, false, true)
	var g := GridContainer.new(); g.columns = 2; g.layout_direction = Control.LAYOUT_DIRECTION_RTL; g.add_theme_constant_override("h_separation", int(40 * m._k())); who.add_child(g)
	for p in n.people:
		var h := HBoxContainer.new(); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(h); var cc := ColorRect.new(); cc.color = Garage.PAINTS[n.people[p].paint].linear_to_srgb(); cc.custom_minimum_size.x = 12 * m._k(); h.add_child(cc)
		for z in [[n.people[p].name + (" (إنت)" if p == n.id else ""), 24, m.PALE], [Garage.SPECS[n.people[p].car].title, 21, m.SOFT]]: var l: Label = m._text(h, z[0], z[1], z[2]); l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if n.host: focus["go"] = m._go_btn(col, "يلا نتجمّع", func(): set_out(m)); line.append(focus["go"])
	elif n.people.size() > 0: m._text(col, "صحابك في سباق دلوقتي. هتدخل معاهم أول ما يرجعوا" if q.get("racing", false) else "هتدخل لوحدك أول ما صاحب الأوضة يبدأ", 26, m.YELLOW, true)
	for id in focus: focus[id].set_meta("id", id)
	if line.size() > 1: m._chain(line)
	(focus.get(keep, focus.get("go", focus["car"])) as Control).grab_focus.call_deferred(); m._hints([["الأسهم", "اختار"], ["Enter", "تمام"], ["Esc", "اخرج من الأوضة"]])
# ---------- in the place ----------
static func pause(m: Node) -> void:
	m._page(0.45); m.page_name = ""; var v: VBoxContainer = m._mid(980); m._text(v, Yard.LIST[m.race.cfg.meet].name, 42, m.PALE, true, true); var ph := Prefs.phone_like()
	if m.net.host and m.net.code != "": code(m, v, 58)
	m._sign(v, "كمّل", m._resume, true, 78); var g := GridContainer.new(); g.columns = 2; g.layout_direction = Control.LAYOUT_DIRECTION_RTL; g.add_theme_constant_override("h_separation", int(30 * m._k())); g.add_theme_constant_override("v_separation", int(8 * m._k())); v.add_child(g); var a := [["صوّر" + ("" if ph else "   •   P"), func(): m._resume(); m.race.photo()]]
	if m.net.call_.is_empty(): a.append(["ابدأ سباق" + ("" if ph else "   •   G"), func(): m._resume(); m.race.call_race()])
	if m.net.duel.is_empty() and m.net.call_.is_empty(): a.append(["دراج مع صاحبك" + ("" if ph else "   •   Z"), duel.bind(m)])
	elif m.race.duel.asked(): a.append(["اقبل الدراج" + ("" if ph else "   •   Z"), func(): m._resume(); m.race.duel.key()])
	if m.net.host: a.append_array([["غيّر المكان أو الوقت", places.bind(m)], ["قواعد السباق", rules.bind(m)]])
	if m.has_method("_pause_talk"): a.append(["الصوت والمايك", Callable(m, "_pause_talk")])
	if m.pads: a.append(["طريقة التحكم", m._pause_touch])
	if m.net.host: a.append(["ارجعوا للأوضة", func(): m.net.back.rpc(); m.net.back()])
	a.append(["اقفل الأوضة واخرج" if m.net.host else "امشي", m._quit_race])
	for q in a: m._sign(g, q[0], q[1], false, 78)
static func places(m: Node) -> void:   # host, while everybody is there
	m._page(0.45); m.page_name = ""; var w := minf(1500.0, m._wide() - 160.0); var v: VBoxContainer = m._mid(w); m._text(v, "نروح فين؟", 42, m.PALE, true, true); var q: Dictionary = m.net.meet
	var go := func(at: int, sky: int) -> void: choose(m, at, sky); m.net.meet_to(at, sky)
	var cs := cards(m, v, int(q.at), w - 64, func(i: int): go.call(i, int(m.net.meet.sky)); m._resume()); cs[int(q.at)].grab_focus.call_deferred(); var row := hours(m, v, int(q.sky), func(i: int): go.call(int(m.net.meet.at), i)); var b: Button = m._sign(v, "كمّل", m._resume, false, 74); m._chain([cs[int(q.at)], row, b])
static func duel(m: Node) -> void:   # who against us, and how far. Nobody leaves the place
	if m.net.call_.size(): m.race.say(m.race.me, "فيه سباق بيتجمّع دلوقتي", Color(1, 0.8, 0.3), 2.0); return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; if m.pads: m.pads.clear()
	m._page(0.45); m.page_name = ""; var D: GDScript = m.race.Duel; var v: VBoxContainer = m._mid(1060); m._text(v, "دراج مع مين؟", 42, m.PALE, true, true); var line := [m._row(v, "المسافة", ["ربع ميل  402 متر", "تُمن ميل  201 متر"], D.long, func(i: int): D.long = i)]; var n := 0
	for r in m.race.racers:
		if r.gone or r == m.race.me: continue
		var to: int = r.peer; line.append(m._sign(v, "\u2068%s\u2069   •   \u2068%s\u2069" % [r.name, Garage.SPECS[r.car.id].title], func(): m._resume(); m.net.duel_ask(to, m.race.yard.Strip.LONG[D.long]), n == 0, 74 if m.race.here() < 8 else 56)); n += 1
	if n == 0: m._text(v, "لما حد من صحابك يدخل هتلاقي اسمه هنا", 28, m.SOFT, true)
	line.append(m._sign(v, "رجوع", m._resume, n == 0, 64)); m._chain(line); line[1].grab_focus.call_deferred()
static func rules(m: Node) -> void:   # of the race that starts from here
	m._page(0.45); m.page_name = ""; m.rules_for = ""; var v: VBoxContainer = m._mid(1060); m._text(v, "قواعد السباق", 40, m.PALE, true, true); m._rules(v, true, false); m._sign(v, "تمام", func(): Prefs.save(); m._resume(), false, 74)
# ---------- the picture booth ----------
static func booth(m: Node, r: Node) -> void:
	m._page(0, "photo"); m.page.get_child(0).hide(); m._head("صوّر", r.leave_photo); var ph := Prefs.phone_like(); var v: VBoxContainer = m._box(60, 839 if not ph else 800, minf(1400, m._wide() - 120))
	r.note = m._text(v, "اسحب للتدوير. بعد الإخفاء دوس على الشاشة عشان الزراير ترجع" if ph else "اسحب للتدوير  •  البكرة للتقريب  •  WASD للتحريك  •  Q و E للعدسة  •  ↑ ↓ للإضاءة  •  1 لـ 5 وقفتك", 24, m.PALE, true); r.booth = v; var row := HBoxContainer.new(); row.layout_direction = Control.LAYOUT_DIRECTION_RTL; v.add_child(row)
	for b in [m._btn(row, "احفظ الصورة" + ("" if ph else "  •  F8"), r.capture), m._btn(row, "بعد 3 ثواني", r.timer)]: b.focus_mode = Control.FOCUS_NONE
	var who: Button = m._btn(row, "على: " + r.targets()[0][0], func(): pass); who.focus_mode = Control.FOCUS_NONE; who.clip_text = true; who.custom_minimum_size.x = 190 * m._k(); who.pressed.connect(func(): who.text = "على: " + r.next_target())
	var more := [["عزل الخلفية", func(): r.lens.dof_blur_far_enabled = not r.lens.dof_blur_far_enabled], ["إخفاء" + ("" if ph else "  •  H"), func(): m.ui.hide()]]
	if r.foot(): more.push_front(["وقفتك", r.press.bind("pose")])
	if ph: more.append(["قرّب", r.zoom.bind(-2)]); more.append(["بعّد", r.zoom.bind(2)])
	for q in more: m._btn(row, q[0], q[1]).focus_mode = Control.FOCUS_NONE   # the arrows and Space belong to the camera here
