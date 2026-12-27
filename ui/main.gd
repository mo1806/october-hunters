extends Node
# October Hunters: loading, menu, lobby, race, results.
const GOLD := Color(1.0, 0.76, 0.22)
var world: Node3D
var net := Net.new()
var ui := CanvasLayer.new()
var page: Control
var font: FontVariation
var race: Race
var cam := Camera3D.new()
var show_car: Node3D
var who := 0                    # which player is choosing: 0 or 1
var spin := 0.0
var music := AudioStreamPlayer.new()
var last := {}                  # what the running race was started with
var bar: ProgressBar
var lobby := false
var pads: Control
func _ready() -> void:
	var da := OS.get_cmdline_user_args(); var di := da.find("--dev")
	if di >= 0 and get_parent() == get_tree().root: get_tree().change_scene_to_file.call_deferred("res://dev/%s.tscn" % da[di + 1]); return   # checks inside the exported game
	Prefs.read(); get_tree().auto_accept_quit = true; get_tree().paused = false; process_mode = PROCESS_MODE_ALWAYS
	for b in ["Cars", "Music"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	font = FontVariation.new(); font.base_font = load("res://assets/fonts/Cairo.ttf"); font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	net.name = "Net"; add_child(net); net.changed.connect(func(): if lobby and not race: _lobby()); net.launch.connect(_launch); net.lost.connect(func(w): _lost(w)); add_child(ui); ui.layer = 5; _loading(); Prefs.sound()
	await get_tree().process_frame; await get_tree().process_frame
	world = load("res://world/corridor.tscn").instantiate(); world.game = true; world.built.connect(func(x): bar.value = x); world.process_mode = PROCESS_MODE_PAUSABLE; add_child(world)
	while bar.value < 1.0: await get_tree().process_frame
	Prefs.apply(world, get_viewport()); add_child(cam); cam.far = 5000; cam.fov = 42; cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; cam.make_current(); music.stream = Voice.sound("music"); music.bus = "Music"; add_child(music); music.play()
	var city := AudioStreamPlayer.new(); city.stream = Voice.sound("city"); city.volume_db = -14; add_child(city); city.play()
	if Prefs.d.name == "": Prefs.d.name = ["نمس", "صقر", "فهد", "ديب", "غزال"].pick_random() + " " + str(randi_range(10, 99))
	net.listen(); _menu(); _args()
func _args() -> void:   # used by the automatic checks: --go solo|split|crew  --auto  --host  --join
	var a := OS.get_cmdline_user_args(); var auto := a.has("--auto")
	if a.has("--host"): net.open(); lobby = true; _lobby()
	if a.has("--join"):
		net.join("127.0.0.1"); lobby = true
		if a.has("--ride"): net.ride = 1
	if a.has("--host"):
		var n := int(a[a.find("--host") + 1])
		while net.people.size() < n: await get_tree().process_frame
		_go("net", auto)
	if a.has("--go"): _go(a[a.find("--go") + 1], auto)
func _process(d: float) -> void:
	if race or not show_car: return
	spin += d * 0.16; var o := show_car.global_position + Vector3(0, 0.62, 0); var b := Basis(Vector3.UP, show_car.global_rotation.y + PI + 0.75 + sin(spin) * 0.65); cam.global_position = o + b * Vector3(0, 0.75, 6.4); cam.look_at(o + b * Vector3(-0.35, -0.05, 0))
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START):
		if race and race.state != "done":
			if page: _resume()
			else: _pause()
		elif not race and page: net.stop(); lobby = false; _menu()
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_F11: Prefs.d.full = not Prefs.d.full; Prefs.save(); Prefs.apply(null, get_viewport())
# ---------- widgets ----------
func _clear() -> void:
	if page: page.queue_free(); page = null
func _page(dim := 0.0) -> Control:
	_clear(); page = Control.new(); page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.theme = _theme(); page.layout_direction = Control.LAYOUT_DIRECTION_RTL; ui.add_child(page)
	if dim > 0:
		var c := ColorRect.new(); c.color = Color(0.01, 0.01, 0.015, dim); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.add_child(c)
	return page
func _theme() -> Theme:
	var t := Theme.new(); t.default_font = font; t.default_font_size = int(27 * _k())
	for q in [["normal", Color(0.03, 0.03, 0.035, 0.72)], ["hover", Color(0.55, 0.05, 0.03, 0.92)], ["focus", Color(0.55, 0.05, 0.03, 0.92)], ["pressed", Color(0.8, 0.12, 0.04, 1)], ["disabled", Color(0.03, 0.03, 0.03, 0.35)]]:
		var s := StyleBoxFlat.new(); s.bg_color = q[1]; s.set_corner_radius_all(10); s.content_margin_left = 22; s.content_margin_right = 22; s.content_margin_top = 9 * _k(); s.content_margin_bottom = 9 * _k()
		for k in ["Button", "OptionButton", "LineEdit"]: t.set_stylebox(q[0], k, s)
	for q in [["background", Color(1, 1, 1, 0.12)], ["fill", GOLD]]:
		var s := StyleBoxFlat.new(); s.bg_color = q[1]; s.set_corner_radius_all(5); t.set_stylebox(q[0], "ProgressBar", s)
	var p := StyleBoxFlat.new(); p.bg_color = Color(0.02, 0.02, 0.025, 0.72); p.set_corner_radius_all(16); p.set_content_margin_all(24 * _k()); t.set_stylebox("panel", "PanelContainer", p); t.set_constant("separation", "VBoxContainer", int(9 * _k())); t.set_constant("separation", "HBoxContainer", int(12 * _k())); return t
func _k() -> float: return get_viewport().get_visible_rect().size.y / 1080.0
func _box(side: float, wide := 470.0) -> VBoxContainer:   # panel at the right (1) or left (0) edge
	var p := PanelContainer.new(); page.add_child(p); p.layout_direction = Control.LAYOUT_DIRECTION_LTR; p.anchor_left = side; p.anchor_right = side; p.anchor_top = 0.5; p.anchor_bottom = 0.5; p.custom_minimum_size.x = wide * _k(); p.grow_horizontal = Control.GROW_DIRECTION_BEGIN if side > 0.9 else Control.GROW_DIRECTION_END if side < 0.1 else Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var m := 60 * _k() * (-1 if side > 0.9 else 1 if side < 0.1 else 0); p.offset_left = m; p.offset_right = m; var v := VBoxContainer.new(); v.layout_direction = Control.LAYOUT_DIRECTION_RTL; p.add_child(v); return v
func _text(v: Node, s: String, size := 27, c := Color.WHITE, mid := false) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", int(size * _k())); l.add_theme_color_override("font_color", c); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_RIGHT; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.text_direction = Control.TEXT_DIRECTION_RTL; v.add_child(l); return l
func _btn(v: Node, s: String, f: Callable, first := false) -> Button:
	var b := Button.new(); b.text = s; b.pressed.connect(func(): _click(); f.call()); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(b)
	if first: b.grab_focus.call_deferred()
	return b
func _step(v: Node, title: String, say: Callable, move: Callable) -> void:   # title  < value >
	var h := HBoxContainer.new(); h.layout_direction = Control.LAYOUT_DIRECTION_RTL; v.add_child(h); _text(h, title, 25, Color(1, 1, 1, 0.75)); var l: Label
	var go := func(k: int) -> void: move.call(k); l.text = say.call(); Prefs.save()
	var a := Button.new(); a.text = "‹"; h.add_child(a); l = _text(h, say.call(), 26, GOLD, true); l.custom_minimum_size.x = 170 * _k(); var b := Button.new(); b.text = "›"; h.add_child(b); b.pressed.connect(func(): _click(); go.call(1)); a.pressed.connect(func(): _click(); go.call(-1)); a.focus_mode = Control.FOCUS_NONE
	b.gui_input.connect(func(e: InputEvent):
		for q in [["ui_left", 1], ["ui_right", -1]]:
			if e.is_action_pressed(q[0], true): _click(); go.call(q[1]); b.accept_event())
func _click() -> void:
	var p := AudioStreamPlayer.new(); p.stream = Voice.sound("click"); p.volume_db = -8; add_child(p); p.play(); p.finished.connect(p.queue_free)
# ---------- pages ----------
func _loading() -> void:
	_page(); var c := ColorRect.new(); c.color = Color(0.012, 0.010, 0.012); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.add_child(c); var v := _box(0.5, 900); _text(v, "OCTOBER HUNTERS", 84, GOLD, true); _text(v, "محور ٢٦ يوليو. من مول العرب لهايبر وان.", 30, Color.WHITE, true); bar = ProgressBar.new(); bar.max_value = 1.0; bar.show_percentage = false; bar.custom_minimum_size.y = 10; v.add_child(bar); _text(v, "بنرص الأسفلت والعمدان...", 22, Color(1, 1, 1, 0.5), true)
func _preview() -> void:
	var id: String = Prefs.d["car" if who == 0 else "car2"]; var paint: int = Prefs.d["paint" if who == 0 else "paint2"]
	if show_car: show_car.queue_free()
	var mo := Car.model(id, Garage.PAINTS[paint], 0.03); show_car = mo.node; world.add_child(show_car); Car.people(show_car, id, Prefs.d.look, Prefs.d.mate_look if Prefs.d.mate else "")
	for m in mo.mats:
		if m.get_meta("kind", "") == "glass": m.set_shader_parameter("alpha", 0.40)
	show_car.global_transform = world.lane_frame(150.0, -1.8); show_car.position.y = 0.10; cam.make_current()
func _cars(v: Node) -> void:
	var ids := Garage.SPECS.keys(); var key := "car" if who == 0 else "car2"; var pk := "paint" if who == 0 else "paint2"; var s: Dictionary = Garage.SPECS[Prefs.d[key]]
	var title := _text(v, "", 32, GOLD, true); var bars := []
	for t in ["السرعة", "التسارع", "الثبات", "الفرامل"]:
		var h := HBoxContainer.new(); v.add_child(h); _text(h, t, 22, Color(1, 1, 1, 0.7)); var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1; b.custom_minimum_size = Vector2(230, 12) * _k(); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.fill_mode = ProgressBar.FILL_END_TO_BEGIN; h.add_child(b); bars.append(b)
	var show_ := func() -> void:
		s = Garage.SPECS[Prefs.d[key]]; title.text = s.title; var top: float = s.redline / 60 * TAU * 0.31 / (s.gears[-1] * s.final) * 3.6; var drag := pow(s.torque * s.redline / 9549.0 * 1000 * 0.62 / (0.6 * s.get("cda", 0.68)), 0.333) * 3.6
		for i in 4: bars[i].value = clampf([minf(top, drag) / 285.0, s.torque / s.mass * 3.4, (s.mu - 0.75) / 0.6, (s.brake - 7) / 5.5][i], 0.05, 1)
	_step(v, "العربية", func(): return "%d / %d" % [ids.find(Prefs.d[key]) + 1, ids.size()], func(k): Prefs.d[key] = ids[posmod(ids.find(Prefs.d[key]) + k, ids.size())]; _preview(); show_.call(); net.update())
	_step(v, "اللون", func(): return ["أحمر", "فضي", "أسود", "كحلي", "برتقالي", "رمادي", "أخضر", "دهبي", "نبيتي"][Prefs.d[pk]], func(k): Prefs.d[pk] = posmod(Prefs.d[pk] + k, Garage.PAINTS.size()); _preview(); net.update())
	if who == 0:
		var names := {"hoodie": "أبو كنيش", "sport": "كابتن", "tee": "روك", "white": "الحاج", "hijab": "الأبلة"}; var turn := func(k2: String, k: int) -> void: Prefs.d[k2] = Person.LOOKS[posmod(Person.LOOKS.find(Prefs.d[k2]) + k, 5)]; _preview(); net.update()
		_step(v, "السواق", func(): return names[Prefs.d.look], func(k): turn.call("look", k)); _step(v, "الراكب", func(): return names[Prefs.d.mate_look], func(k): turn.call("mate_look", k))
	show_.call()
func _menu() -> void:
	lobby = false; get_tree().paused = false; _page(); _preview(); var v := _box(1.0); _text(v, "OCTOBER HUNTERS", 46, GOLD, true); _text(v, "صيادين أكتوبر", 30, Color.WHITE, true)
	_btn(v, "سباق لوحدك", func(): _go("solo"), true); _btn(v, "شاشة مقسومة، لاعبين", func(): _setup("split")); _btn(v, "سواق وراكب، نفس العربية", func(): _go("crew")); _btn(v, "واي فاي وأونلاين", func(): lobby = true; _lobby()); _btn(v, "الإعدادات", _settings); _btn(v, "المفاتيح", _keys)
	if not OS.has_feature("mobile"): _btn(v, "خروج", func(): get_tree().quit())
	var w := _box(0.0); _cars(w); _rules(w)
	if not OS.has_feature("mobile"): _hint()
func _hint() -> void:
	var l := _text(page, "↑ ↓ اختار     ← → غيّر     Enter تمام     Tab القايمة التانية     Esc رجوع", 23, Color(1, 1, 1, 0.75), true); l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); l.offset_top = -52 * _k(); l.offset_bottom = -14 * _k(); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); l.add_theme_constant_override("outline_size", 6)
func _rules(v: Node) -> void:
	_step(v, "المنافسين", func(): return str(Prefs.d.rivals), func(k): Prefs.d.rivals = clampi(Prefs.d.rivals + k, 0, 7)); _step(v, "الزحمة", func(): return ["خفيفة", "عادية", "ساعة ذروة"][Prefs.d.traffic], func(k): Prefs.d.traffic = posmod(Prefs.d.traffic + k, 3)); _step(v, "مستواهم", func(): return ["سهل", "متوسط", "صعب"][Prefs.d.level], func(k): Prefs.d.level = posmod(Prefs.d.level + k, 3))
	_step(v, "تكسير العربيات", func(): return "شغال" if Prefs.d.damage else "مقفول", func(_k): Prefs.d.damage = not Prefs.d.damage)
	_step(v, "راكب كمبيوتر بيرمي معاك", func(): return "أيوه" if Prefs.d.mate else "لأ", func(_k): Prefs.d.mate = not Prefs.d.mate)
func _setup(mode: String) -> void:
	_page(); var v := _box(1.0); _text(v, "لاعب %d" % (who + 1), 40, GOLD, true); _text(v, "W A S D والمسافة وShift" if who == 0 else "الأسهم وEnter و/", 25, Color(1, 1, 1, 0.7), true); _text(v, "أو دراع لكل لاعب", 22, Color(1, 1, 1, 0.5), true); _preview()
	_btn(v, "اختار للاعب %d" % (2 - who), func(): who = 1 - who; _setup(mode)); _btn(v, "ابدأ", func(): who = 0; _go(mode), true); _btn(v, "رجوع", func(): who = 0; _menu()); _cars(_box(0.0))
func _settings() -> void:
	_page(); var v := _box(1.0, 620); _text(v, "الإعدادات", 40, GOLD, true); var ap := func() -> void: Prefs.apply(world, get_viewport())
	_step(v, "الجرافيك", func(): return Prefs.LEVELS[Prefs.d.quality], func(k): Prefs.d.quality = clampi(Prefs.d.quality + k, 0, 2); ap.call())
	var ups := Prefs.ups()
	if ups.size() > 1: _step(v, "تكبير الصورة", func(): return Prefs.UPS[Prefs.d.up if ups.has(Prefs.d.up) else 0], func(k): Prefs.d.up = ups[posmod(ups.find(Prefs.d.up) + k, ups.size())]; ap.call())
	if Prefs.can_make_frames(get_viewport()): _step(v, "توليد الإطارات", func(): return "شغال" if Prefs.d.frames else "مقفول", func(_k): Prefs.d.frames = not Prefs.d.frames; ap.call())
	if ups.size() > 1: _step(v, "إضاءة شاملة، تقيلة", func(): return "أيوه" if Prefs.d.gi else "لأ", func(_k): Prefs.d.gi = not Prefs.d.gi; ap.call())
	_step(v, "الكاميرا", func(): return Prefs.VIEWS[Prefs.d.view], func(k): Prefs.d.view = posmod(Prefs.d.view + k, 4)); _step(v, "التعليمات وإنت سايق", func(): return ["", "شغالة", "مقفولة"][Prefs.d.tips], func(_k): Prefs.d.tips = 3 - Prefs.d.tips; Prefs.d.learned = [])
	_step(v, "ملء الشاشة", func(): return "أيوه" if Prefs.d.full else "لأ", func(_k): Prefs.d.full = not Prefs.d.full; ap.call()); _step(v, "ثبّت الإطارات (VSync)", func(): return "أيوه" if Prefs.d.vsync else "لأ", func(_k): Prefs.d.vsync = not Prefs.d.vsync; ap.call()); _step(v, "اعرض عدد الإطارات", func(): return "أيوه" if Prefs.d.fps else "لأ", func(_k): Prefs.d.fps = not Prefs.d.fps)
	_step(v, "الصوت", func(): return "%d%%" % roundi(Prefs.d.volume * 100), func(k): Prefs.d.volume = clampf(Prefs.d.volume + k * 0.1, 0, 1); Prefs.sound()); _step(v, "المزيكا", func(): return "%d%%" % roundi(Prefs.d.music * 100), func(k): Prefs.d.music = clampf(Prefs.d.music + k * 0.1, 0, 1); Prefs.sound())
	_btn(v, "رجوع", func(): Prefs.save(); _menu(), true)
func _keys() -> void:
	_page(); var v := _box(1.0, 640); _text(v, "المفاتيح", 40, GOLD, true)
	for q in [["بنزين / فرامل", "W / S أو ↑ / ↓"], ["دركسيون", "A / D أو ← / →"], ["فرامل يد", "المسافة"], ["نيترو", "Shift"], ["ارمي قدام / ورا", "E / Q"], ["رجّعني للطريق", "R"], ["الكاميرا", "C"], ["بص ورا", "X"], ["كلاكس", "H"], ["الراكب", "الماوس: شمال قدام، يمين ورا"], ["دراع", "RT / LT، وA يد، وB نيترو، وRB / LB رمي"]]:
		var h := HBoxContainer.new(); v.add_child(h); _text(h, q[0], 25, Color(1, 1, 1, 0.75)); _text(h, q[1], 25, GOLD)
	_btn(v, "رجوع", _menu, true)
var _rooms_seen := ""
func _lobby() -> void:
	_page(); _preview(); var v := _box(1.0, 560); _text(v, "واي فاي وأونلاين", 40, GOLD, true)
	var h := HBoxContainer.new(); v.add_child(h); _text(h, "اسمك", 25); var e := LineEdit.new(); e.text = Prefs.d.name; e.max_length = 16; e.custom_minimum_size.x = 260 * _k(); h.add_child(e); e.text_submitted.connect(func(_t): e.release_focus()); e.focus_exited.connect(func(): if e.text.strip_edges() != "" and e.text != Prefs.d.name: Prefs.d.name = e.text.strip_edges(); Prefs.save(); net.update())
	if not net.on:
		_btn(v, "افتح أوضة", func(): net.open(), true); _text(v, "أوض على نفس الواي فاي", 24, Color(1, 1, 1, 0.7)); var list := VBoxContainer.new(); v.add_child(list); var fill := func() -> void:
			for c in list.get_children(): c.queue_free()
			if net.rooms.is_empty(): _text(list, "لسه مفيش", 22, Color(1, 1, 1, 0.45))
			for ip in net.rooms: _btn(list, "%s، %d لاعب" % [net.rooms[ip].name, net.rooms[ip].n], func(): net.join(ip))
		fill.call(); var tm := Timer.new(); tm.wait_time = 1.0; tm.autostart = true; list.add_child(tm); _rooms_seen = str(net.rooms.keys()); tm.timeout.connect(func():
			if str(net.rooms.keys()) != _rooms_seen: _lobby())
		var j := HBoxContainer.new(); v.add_child(j); var c := LineEdit.new(); c.placeholder_text = "كود الأوضة"; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; j.add_child(c); _btn(j, "ادخل", func(): net.join(c.text))
	else:
		if net.host: _text(v, "عنوانك على الواي فاي: " + _ip(), 23, Color(1, 1, 1, 0.7)); _text(v, net.code_note + ("" if net.code == "" else ": " + net.code), 25, GOLD if net.code != "" else Color(1, 1, 1, 0.5))
		if net.people.is_empty(): _text(v, "بيوصّل...", 26, Color(1, 1, 1, 0.6), true)
		for p in net.people:
			var q: Dictionary = net.people[p]; _text(v, "%s%s، %s" % [q.name, " (إنت)" if p == net.id else "", Garage.SPECS[q.car].title if q.ride == 0 else "راكب مع " + net.people.get(q.ride, {"name": "?"}).name], 26)
		for p in net.people:
			if p != net.id and net.people[p].ride == 0: _btn(v, "اركب مع " + net.people[p].name if net.ride != p else "ارجع سواق", func(): net.ride = p if net.ride != p else 0; net.update())
		if net.host: _btn(v, "ابدأ السباق", func(): _go("net"), true)
	_btn(v, "رجوع", func(): net.stop(); _menu()); var w := _box(0.0); _cars(w)
	if net.host or not net.on: _rules(w)
func _ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and not a.begins_with("172.17")): return a
	return "؟"
func _lost(w: String) -> void:
	if race: _end_race()
	lobby = true; _lobby(); var l := _text(page, w, 34, Color(1, 0.4, 0.3), true); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); l.position.y = 40 * _k()
# ---------- race ----------
func _go(mode: String, auto := false) -> void:
	var da := OS.get_cmdline_user_args(); var cfg := {"mode": mode, "seed": randi() % 100000, "traffic": Prefs.CROWD[Prefs.d.traffic], "level": Prefs.d.level, "damage": Prefs.d.damage, "auto": auto, "from": float(da[da.find("--from") + 1]) if da.has("--from") else Race.START, "fps": Prefs.d.fps or auto}; var bots := []; var ids := Garage.SPECS.keys(); ids.shuffle(); var names := ["حودة", "كيمو", "الأسطى عبده", "بوجي", "زيزو", "شيكا", "تامر", "ميدو"]; names.shuffle(); var top: int = Garage.SPECS[Prefs.d.car].price
	ids.sort_custom(func(a, b): return absi(Garage.SPECS[a].price - top) < absi(Garage.SPECS[b].price - top))
	for i in Prefs.d.rivals: bots.append({"name": names[i], "car": ids[i % 5], "paint": randi() % Garage.PAINTS.size(), "human": false, "mate": true})
	if mode == "net": net.begin(cfg, bots); return
	var list := [{"name": Prefs.d.name, "car": Prefs.d.car, "paint": Prefs.d.paint, "human": true, "mate": Prefs.d.mate and mode == "solo", "look": Prefs.d.look}]
	if list[0].mate or mode == "crew": list[0]["mate_look"] = Prefs.d.mate_look
	if mode == "split": list[0].name = "لاعب 1"; list[0].mate = Prefs.d.mate; list.append({"name": "لاعب 2", "car": Prefs.d.car2, "paint": Prefs.d.paint2, "human": true, "mate": Prefs.d.mate})
	_launch(cfg, list + bots)
func _launch(cfg: Dictionary, list: Array) -> void:
	if list.is_empty(): _end_race(); lobby = true; _lobby(); return
	_end_race(); last = {"cfg": cfg, "list": list}; _clear()
	if show_car: show_car.queue_free(); show_car = null
	race = Race.new(); race.process_mode = PROCESS_MODE_PAUSABLE; add_child(race); cfg.fps = Prefs.d.fps or cfg.auto; race.setup(world, cfg, list, net if cfg.mode == "net" else null); race.over.connect(_results); music.volume_db = -16
	if DisplayServer.is_touchscreen_available() and OS.has_feature("mobile"): pads = Touch.new(); ui.add_child(pads)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	for i in 6: await get_tree().process_frame
	if not race: return
	if cfg.mode == "net": net.loaded(race)
	else: race.start()
func _end_race() -> void:
	if pads: pads.queue_free(); pads = null
	get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; music.volume_db = 0; net.race = null
	if race: race.queue_free(); race = null
func _pause() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().paused = not net.on; _page(0.45); var v := _box(0.5); _text(v, "وقفة", 44, GOLD, true); _btn(v, "كمل", _resume, true)
	if not net.on: _btn(v, "من الأول", func(): _launch(last.cfg, last.list))
	_btn(v, "القايمة", _quit_race)
func _resume() -> void: _clear(); get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
func _quit_race() -> void:
	if net.on: net.stop()
	_end_race(); _menu()
func _results() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _page(0.4); var v := _box(0.5, 860); var a := race.racers.duplicate(); a.sort_custom(func(x, y): return x.place < y.place); var me: Racer
	for r: Racer in a:
		if r.human and r.local and (me == null or r.place < me.place): me = r
	_text(v, "كسبت السباق!" if me and me.place == 1 else "المركز %d" % me.place if me else "السباق خلص", 58, GOLD, true); var g := GridContainer.new(); g.columns = 6; g.layout_direction = Control.LAYOUT_DIRECTION_RTL; g.add_theme_constant_override("h_separation", int(26 * _k())); v.add_child(g)
	for t in ["", "السواق", "العربية", "الوقت", "أحسن غرزة", "نقط"]: _text(g, t, 22, Color(1, 1, 1, 0.5))
	for r: Racer in a:
		var c := GOLD if r.human and r.local else Color.WHITE
		for t in [str(r.place), r.name, Garage.SPECS[r.info.car].title, "%d:%05.2f" % [int(r.time) / 60, fmod(r.time, 60)] if r.time < 9000 else "خرج", "×%d" % r.best if r.best > 0 else "-", str(r.score) if r.human else "-"]: _text(g, t, 25, c)
	if not net.on: _btn(v, "سباق تاني", func(): last.cfg.seed = randi() % 100000; _launch(last.cfg, last.list), true); _btn(v, "القايمة", _quit_race)
	elif net.host: _btn(v, "رجوع للأوضة", func(): net.back.rpc(); net.back(), true)
	else: _text(v, "مستنيين صاحب الأوضة", 25, Color(1, 1, 1, 0.6), true); _btn(v, "اخرج", _quit_race)
	print("RESULTS ", a.map(func(r): return "%s %s %d %.1fs best%d score%d crashes%d resets%d" % [r.name, r.info.car, r.place, r.time, r.best, r.score, r.crashes, r.resets]))
