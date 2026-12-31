extends Node
# October Hunters: loading, menu, lobby, race, results.
const GOLD := Color("ffc315")
var world: Node3D
var net := Net.new()
var ui := CanvasLayer.new()
var page: Control
var font: FontVariation
var race: Race
var fuel
var cam := Camera3D.new()
var show_car: Node3D
const Bay := preload("res://visual/bay.gd")
var bay: Bay
var inside := false
var club=preload("res://visual/club.gd").new()
var suns: Array[DirectionalLight3D] = []
func _studio(on: bool) -> void:
	if inside == on: return
	inside = on
	eye[2] = 0.0
	if on:
		var fresh := not is_instance_valid(bay)
		if fresh:
			bay = Bay.new()
			add_child(bay)
		bay.global_transform = world.lane_frame(world.spot(), -1.8)
		bay.position.y += .10 + Bay.HEIGHT
		if fresh: bay.build(heavy)
		bay.show()
		for n in world.get_children():
			if n is DirectionalLight3D and n.visible:
				suns.append(n)
				n.hide()
		cam.environment = bay.env
		cam.far = 28
		cam.attributes = null
	else:
		bay.hide()
		for light in suns: light.show()
		suns.clear()
		cam.environment = null
		cam.far = 5000
		_lens()

var who := 0                    # which player is choosing: 0 or 1
var spin := 0.0
const BACK_SONG := "res://assets/sound/cipher.mp3"
var music := AudioStreamPlayer.new()
var city := AudioStreamPlayer.new()
var last := {}                  # what the running race was started with
var bar: ProgressBar

var lobby := false
var acc := Account.new()
const Boards := preload("res://ui/boards.gd")
var recs := preload("res://net/records.gd").new(acc)   # the leaderboards
var board: Control
var news := Updates.new()
const Notice := preload("res://ui/notice.gd")
var notice := Notice.new(self)
var pads: Control
const Reports := preload("res://ui/reports.gd")
var reports := Reports.new()
const Gather := preload("res://ui/gather.gd")
var gathering := false          # the room we open is for meeting, not for racing
const Talk := preload("res://net/talk.gd")
const Light := preload("res://ui/light.gd")   # by its path: a small update cannot teach the game new class names
func _ready() -> void:
	if get_parent() == get_tree().root and Light.again(get_tree()): set_process(false); return
	get_tree().quit_on_go_back = false; get_viewport().size_changed.connect(_resized)
	_pads()
	club.m=self
	add_child(club)
	add_child(reports); add_child(news); add_child(notice)
	var da := OS.get_cmdline_user_args(); var di := da.find("--dev")
	if di >= 0 and get_parent() == get_tree().root: get_tree().change_scene_to_file.call_deferred("res://dev/%s.tscn" % da[di + 1]); return   # checks inside the exported game
	Prefs.read(); get_tree().auto_accept_quit = false; get_tree().paused = false; process_mode = PROCESS_MODE_ALWAYS
	for b in ["Cars", "Music"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	font = FontVariation.new(); font.base_font = load("res://assets/fonts/Cairo.ttf"); font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}; heavy = FontVariation.new(); heavy.base_font = font.base_font; heavy.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	net.name = "Net"; add_child(net); net.changed.connect(func(): if lobby and not race and page_name == "lobby": _lobby()); net.launch.connect(_launch); net.race_time.connect(func(): _go("net")); net.lost.connect(func(w): _lost(w)); net.talk.said.connect(_talk_said); add_child(acc); add_child(recs); acc.swapped.connect(func(): if page_name == "main": _menu()); add_child(ui); ui.layer = 5; Prefs.sound(); await _died()
	var opening: bool = get_parent() == get_tree().root and (OS.get_cmdline_user_args().has("--film") or (not net.testing() and OS.get_cmdline_user_args().is_empty()))   # at every start, not only the first
	var known: bool = Prefs.d.film; _loading(opening)   # known: played before, so what is new is news to them
	await get_tree().process_frame; await get_tree().process_frame
	world = load("res://world/corridor.tscn").instantiate(); world.game = true; world.built.connect(func(x): if is_instance_valid(bar): bar.value = x); world.process_mode = PROCESS_MODE_PAUSABLE; add_child(world)
	if opening: await world.built; await get_tree().process_frame; _film(false)   # it plays while the road is being built
	while bar.value < 1.0:
		world.gentle = film != null
		if film: film.share = bar.value
		await get_tree().process_frame
	world.gentle = false
	if film: film.share = 1.0   # from here a key may end it
	if film and not film.told: await film.calm   # what is left takes a moment: it is done while the screen is black
	Prefs.apply(world, get_viewport()); add_child(cam); cam.far = 5000; cam.fov = 42; cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; cam.make_current(); add_child(Radio.new(music))
	var bg: AudioStream = load(BACK_SONG) if ResourceLoader.exists(BACK_SONG) else null
	if bg:
		bg.loop = true
		music.stream = bg
		Radio.now.song = true
		Radio.now.level(false)
	else:
		music.stream = Voice.sound("music")
	music.bus = "Music"; Radio.now.back(); add_child(music); music.play(); music.stream_paused = film != null
	city.stream = Voice.sound("city"); city.volume_db = -14; add_child(city); city.play(); city.stream_paused = film != null
	if Prefs.d.name == "": Prefs.d.name = ["نمس", "صقر", "فهد", "ديب", "غزال"].pick_random() + " " + str(randi_range(10, 99))
	net.listen()
	_menu()
	if film: film.ready_ = true
	if opening and not known: Prefs.d.told_v = Updates.label(); Prefs.save()   # somebody new: everything is new to them
	elif Prefs.d.told_v != Updates.label() and not net.testing() and OS.get_cmdline_user_args().is_empty(): _fresh()
	_args()
const FRESH := [["الصيد: نوع جديد من السباق", "واحد فيكم الصياد والباقي يهرب. اللي يتمسك يبقى شرطة ويصيد معاه. لوحدك أو أونلاين"],
	["دراج ريس في تجمّع صحابك", "دوس Z واختار صاحبك، 402 أو 201 متر، والباقي بيتفرج. اللي يطلع بدري يخسر"],
	["3 عربيات جديدة، وتقدر تبيع", "إلنترا HD، وفورد فييستا، وكورولا 2020 معدلة. ومن الجراج بيع أي عربية، ويرجعلك 80% من تمنها"],
	["إير ساسبنشن ووقفة على مزاجك", "من الورشة: بُعد العجل وميلانه، قدام وورا لوحدهم. وإنت سايق دوس مطوّل: U ترفع و I تنزّل"],
	["24 جنط مشهور، وعجل جديد لكل العربيات", "BBS و Volk و Enkei وغيرهم، ولون الجنط بقى للجنط بس"],
	["M3 و 340 من جديد", "فوانيس بتفاصيلها ولون النور على مزاجك، وشكمان كروم أو أسود أو تيتانيوم أو دهبي"],
	["46 تابلوه جديد", "كل عربية من جوه شبه الحقيقية. والقطعة الجديدة بقت بتشيل القديمة"],
	["المود بصورة، واللعب لوحدك أخف", "بعد أركيد أو واقعية بتختار هتلعب إيه. والناحية التانية من الطريق بقت فاضية في السباق الفردي"]]
func _died() -> void:   # the game closed by itself the last time. Before the road is built: a phone that dies while building it never gets any further
	if not Reports.died(): return
	if Prefs.d.reports == 0:
		var said := [false]; var pick := func(i: int) -> void: Prefs.d.reports = i; Prefs.save(); said[0] = true
		_page(0.0, "report"); var c := ColorRect.new(); c.color = Color(0.03, 0.036, 0.05); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.add_child(c); var v := _mid(980)
		v.add_theme_constant_override("separation", int(18 * _k())); _text(v, "اللعبة قفلت لوحدها آخر مرة", 40, YELLOW, false, true)
		for s in ["ابعتلنا تقرير صغير علشان نعرف السبب ونصلّحه.", "فيه نوع جهازك، وإعدادات اللعبة، وآخر خطواتها قبل ما تقفل. مفيهوش اسمك ولا حسابك.", "لو وافقت، التقرير هيتبعت لوحده لو ده حصل تاني. وتقدر توقفه من الإعدادات، من قسم اللعب."]: _text(v, s, 25, PALE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_go_btn(v, "ابعت التقرير", pick.bind(1), true); _btn(v, "لأ، كمّل من غيره", pick.bind(2)); on_back = pick.bind(2)
		while not said[0]: await get_tree().process_frame
		on_back = Callable()
	if Prefs.d.reports == 1: reports.sent.connect(func(): notice.tell("تقرير المشكلة وصلنا، شكرًا • رقمه %s" % reports.code), CONNECT_ONE_SHOT); reports.send()
	else: Reports.forget()
func _fresh() -> void:   # what an update brought, shown once after it
	Prefs.d.told_v = Updates.label(); Prefs.save(); _page(0.55, "fresh"); _head("إيه الجديد", _menu); var v := _box(64, 143, 1060); v.add_theme_constant_override("separation", int((0 if Prefs.phone_like() else 1) * _k()))
	for q in FRESH:
		_text(v, q[0], 24, YELLOW, false, true); var l := _text(v, q[1], 21, PALE); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text(v, "عشان تلعبوا أونلاين مع بعض لازم كلكم تنزّلوا التحديث", 23, SOFT, true); _go_btn(v, "يلا نلعب", _menu, true).custom_minimum_size.y = 52 * _k(); _hints([["Enter", "تمام"], ["Esc", "رجوع"]])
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
# where the camera stands for each page: [from the car: right, up, forward], [looks at], angle of view
const POSES := {"plate": [Vector3(-1.9, 0.95, 4.9), Vector3(-0.72, 0.50, 1.7), 30.0], "mods": [Vector3(-5.6, 1.15, 5.6), Vector3(-1.75, 0.70, -1.9), 41.0], "main": [Vector3(-3.7, 0.85, 6.3), Vector3(-1.45, 0.78, -0.75), 40.0], "solo": [Vector3(-5.2, 0.7, 4.6), Vector3(-1.3, 0.70, -1.5), 42.0], "garage": [Vector3(-4.7, 1.15, 4.6), Vector3(-0.9, 0.22, -0.9), 41.0],
	"friends": [Vector3(-3.0, 1.5, 6.2), Vector3(-1.2, 0.8, -0.55), 42.0], "way": [Vector3(-3.0, 1.5, 6.2), Vector3(-1.2, 0.8, -0.55), 42.0], "kind": [Vector3(-3.0, 1.5, 6.2), Vector3(-1.2, 0.8, -0.55), 42.0], "lobby": [Vector3(3.0, 1.1, 6.4), Vector3(-0.8, 0.8, 0), 44.0], "set": [Vector3(-5.0, 1.0, -3.6), Vector3(1.1, 0.7, -1.5), 42.0]}
var pose := "main"
var eye := [Vector3.ZERO, Vector3.ZERO, 0.0]
var slow := Vector2.ZERO           # seconds and frames counted since the last look at the speed
func _keep_up(d: float) -> void:   # a card that cannot draw the menu at full size smoothly gets it a step smaller, effects stay
	if d > 0.15: slow = Vector2.ZERO; return   # a car was just loaded
	slow += Vector2(d, 1.0)
	if slow.x < 1.5: return
	var vp := get_viewport(); var fps := slow.y / slow.x; slow = Vector2.ZERO
	if fps < 45.0 and not Prefs.fixed() and vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and Prefs.stage_scale > 0.75: Prefs.stage_scale -= 0.13; vp.scaling_3d_scale = Prefs.stage_scale; Prefs.scale = Prefs.stage_scale
var menu_idle := 0.0
var preview_road: Node3D
var preview_spot := -1.0
var preview_shift := Vector2.INF
var preview_base := Transform3D.IDENTITY
var best := false               # the menu is drawn at the highest level, a race at the chosen one
func _process(d: float) -> void:
	if not Tiles.pending.is_empty(): Tiles.collect()
	if film: return
	# Steady owns the race cap. Let menus animate at 60 while the player is interacting.
	if not race and Prefs.phone_like():
		menu_idle += d
		var cap := 30 if menu_idle >= 5.0 and page_name in ["main", "friends", "club"] else 60
		if Engine.max_fps != cap: Engine.max_fps = cap
	var fine := show_car != null and not race and not film and not (page_name == "set" and tab_now == 0)   # the graphics page shows what was chosen
	if fine != best and world: best = fine; Prefs.apply(world, get_viewport(), best); _lens(); slow = Vector2.ZERO
	if best and not still and Prefs.d.steady: _keep_up(d)
	if race or film or not show_car or page_name in ["walk","meet","service","visits","workshop"]: return
	spin += d; var q: Array = POSES[pose]; var f := 1.0 - exp(-d * 4.0)
	if eye[2] == 0.0: f = 1.0
	if still: return # 3D is disabled on pages with an animated backdrop.
	var spot: float = world.spot()
	if preview_road != world or preview_spot != spot or preview_shift != world.shift:
		preview_road = world
		preview_spot = spot
		preview_shift = world.shift
		preview_base = world.lane_frame(spot, -1.8)
	eye[0] = (eye[0] as Vector3).lerp(q[0], f); eye[1] = (eye[1] as Vector3).lerp(q[1], f); eye[2] = lerpf(eye[2], q[2], f); var b := preview_base; b.origin.y += 0.10 + (Bay.HEIGHT if inside else 0.0)
	var o: Vector3 = eye[0].rotated(Vector3.UP, sin(spin * 0.13) * 0.10); cam.fov = eye[2]; cam.global_position = b * Vector3(o.x, o.y + sin(spin * 0.21) * 0.05, -o.z); cam.look_at(b * Vector3(eye[1].x, eye[1].y, -eye[1].z))
func _pads() -> void:   # make sure a pad can walk the menus: A, B, the cross and the left stick
	for q in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN], ["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT]]:
		var e := InputEventJoypadButton.new(); e.button_index = q[1]; e.device = -1
		if not InputMap.action_has_event(q[0], e): InputMap.action_add_event(q[0], e)
func _input(e: InputEvent) -> void:   # before the page takes Tab as "next item"
	menu_idle = 0.0
	if page_name == "set" and page and (e.is_action_pressed("ui_focus_next") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER])): _click(); _next_tab(-1 if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1); get_viewport().set_input_as_handled()
	if page_name == "main" and page and is_instance_valid(board) and (e.is_action_pressed("ui_focus_next") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER])): _click(); board.turn(-1 if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1); get_viewport().set_input_as_handled()
	if page_name == "garage" and page and (e.is_action_pressed("ui_focus_next") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER])): other_model.call(-1 if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1); get_viewport().set_input_as_handled()
func _back() -> void:   # Esc, Start, the phone's own back key, the pause button on the glass
	if is_instance_valid(fuel) and fuel.active: fuel.leave(); return
	if club.shooting: club.leave_photo(); return
	if race and race.has_method("go_back") and race.call("go_back"): return
	if race and race.film and race.film.is_processing(): race.film.leave(); return
	if page and page_name=="loading_map": return
	if race and race.state != "done":
		if page and page_name == "set": _click(); Prefs.save(); _pause()
		elif page: _resume()
		else: _pause()
	elif not race and page and on_back.is_valid(): _click(); on_back.call()
	elif not race and page_name == "main" and OS.has_feature("mobile"): get_tree().quit()
var quitting:=false
func _close():   # lets the piece of road that is being built finish first
	if quitting: return
	quitting=true
	if world:
		world.showcase=true
		world.wanted.clear()
		while world.thread and world.thread.is_alive(): await get_tree().process_frame
	get_tree().quit()
func _notification(w: int) -> void:
	if w==NOTIFICATION_WM_CLOSE_REQUEST: _close(); return
	if w == NOTIFICATION_WM_GO_BACK_REQUEST: _back()
	elif w == NOTIFICATION_APPLICATION_PAUSED and OS.has_feature("mobile") and race and race.state != "done" and not page: _pause()   # a call came in
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B and race and race.state != "done" and not page and not club.shooting and not (is_instance_valid(fuel) and fuel.active): return   # while driving B is the nitro; Start stops the game
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START):
		_back()
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_F11: Prefs.d.full = not Prefs.d.full; Prefs.save(); Prefs.apply(null, get_viewport())
# ---------- widgets ----------
# The look of the corridor's own road signs: blue plates with a white rim; what is selected turns yellow.
const BLUE := Color("0c2f78")
const PALE := Color("f5f6f3")
const YELLOW := Color("ffc315")
const INK := Color("121418")
const SOFT := Color(0.96, 0.965, 0.95, 0.78)
const BOARD := Color("0c3b96f2")   # the big sign a page is written on
var heavy: FontVariation
var page_name := ""
var rules_for := ""             # solo, split, crew, or nothing for the online room
const STILL := ["main", "friends", "way", "kind", "fresh"]   # pages over a still picture, where the 3D road is not drawn at all: nearly free for the card
var still := false
func _still(on: bool) -> void:
	if still == on: return
	still = on
	if not film: get_viewport().disable_3d = on   # a film has it switched off already and gives it back as `still` says
var back_: ShaderMaterial
func _moving() -> ShaderMaterial:   # one for all pages: the picture goes on moving from page to page
	if not back_:
		back_ = ShaderMaterial.new(); back_.shader = load("res://shaders/menu_back.gdshader")
		for q in [["mask_a", "back_a"], ["mask_b", "back_b"], ["noise", "back_n"]]: back_.set_shader_parameter(q[0], load("res://assets/ui/menu/%s.png" % q[1]))
	return back_
func _clear() -> void:
	_still(false)
	Prefs.trying = ""; _huds(true)
	if page: page.queue_free(); page = null
func _huds(on: bool) -> void:   # the dials do not shine through the signs of a stopped race
	if race and race.state != "done":
		for q in race.huds.values(): if is_instance_valid(q): q.modulate.a = 1.0 if on else 0.0
	if pads and is_instance_valid(pads): pads.modulate.a = 1.0 if on else 0.0
var kk := 1.0                   # the measure the open page was laid out with
func _now_k() -> float: var z := get_viewport().get_visible_rect().size; return minf(z.y / 1080.0, z.x / 1728.0)   # squarer than 16:10: the width decides
func _k() -> float: return kk if page else _now_k()
func _wide() -> float: return get_viewport().get_visible_rect().size.x / _k()   # width in design pixels, height is 1080 or more
var turn := 0
func _resized() -> void:   # F11, or the window was pulled: the open page grows or shrinks with it at once, and is laid out again when the size rests
	if not page or not is_instance_valid(page): return
	var f := _now_k() / kk; page.set_anchors_preset(Control.PRESET_TOP_LEFT); page.position = Vector2.ZERO; page.scale = Vector2.ONE * f; page.size = get_viewport().get_visible_rect().size / f
	turn += 1; var mine := turn; await get_tree().create_timer(0.35).timeout
	if mine != turn or not page or race or film or not show_car: return
	var again: Callable = {"main": _menu, "friends": _friends, "solo": func(): _ready_to(rules_for), "way": func(): _choose(rules_for), "kind": func(): _pick_kind(rules_for), "set": func(): _settings(tab_now), "fresh": _fresh}.get(page_name, _lobby if page_name == "lobby" and net.on else Callable())
	if not again.is_valid(): return
	var at := _stops().find(get_viewport().gui_get_focus_owner()); again.call(); await get_tree().process_frame
	if page and at >= 0 and at < _stops().size(): _stops()[at].grab_focus()
func _stops() -> Array: return page.find_children("*", "Control", true, false).filter(func(c): return c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree())
func _chain(list: Array) -> void:   # up and down walk these one after the other, also where they stand in two columns
	for i in list.size() - 1: list[i].focus_neighbor_bottom = list[i].get_path_to(list[i + 1]); list[i + 1].focus_neighbor_top = list[i + 1].get_path_to(list[i])
func _flat(c: Color, r := 12.0, rim := 0.0, rc := Color.WHITE, side := 26.0, top := 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(r * _k())); s.set_border_width_all(int(rim * _k())); s.border_color = rc; s.content_margin_left = side * _k(); s.content_margin_right = side * _k(); s.content_margin_top = top * _k(); s.content_margin_bottom = top * _k(); return s
func _plate_(c := Signs.TOP, r := 20.0, line := 4.0, lc := Color.WHITE, side := 26.0, top := 12.0) -> StyleBox:   # a road sign
	var k := _k(); return Signs.Plate.new(c, r * k, line * k, lc, side * k, top * k, 7.0 * k)
func _theme() -> Theme:
	var t := Theme.new(); t.default_font = font; t.default_font_size = int(27 * _k())
	for q in [["normal", _flat(Color(1, 1, 1, 0.12))], ["hover", _flat(Color(1, 1, 1, 0.24))], ["focus", _flat(YELLOW)], ["pressed", _flat(YELLOW.darkened(0.15))], ["disabled", _flat(Color(1, 1, 1, 0.05))]]:
		for k in ["Button", "LineEdit"]: t.set_stylebox(q[0], k, q[1])
	t.set_stylebox("normal", "LineEdit", _flat(Color(1, 1, 1, 0.12))); t.set_stylebox("focus", "LineEdit", _flat(Color(1, 1, 1, 0.12), 12, 4, YELLOW)); t.set_color("font_color", "LineEdit", PALE)
	for q in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: t.set_color(q, "Button", INK)
	t.set_color("font_color", "Button", PALE); t.set_color("font_hover_color", "Button", PALE)
	t.set_stylebox("background", "ProgressBar", _flat(Color(1, 1, 1, 0.13), 3)); t.set_stylebox("fill", "ProgressBar", _flat(YELLOW, 3)); t.set_stylebox("panel", "PanelContainer", _plate_(BOARD, 24, 4, Color.WHITE, 36, 28))
	t.set_constant("separation", "VBoxContainer", int(8 * _k())); t.set_constant("separation", "HBoxContainer", int(14 * _k())); return t
func _page(dim := 0.0, name_ := "") -> Control:
	menu_idle = 0.0
	Prefs.trim_trying = null; Prefs.coat_trying = -1   # nothing unpaid goes along to another page
	_studio(name_ in ["garage","mods","plate","service","workshop"]); if name_ != "workshop": Prefs.kit_trying = null
	if world: world.showcase=name_ in ["visits","meet"]
	if name_ != risen: risen = ""
	page_name = name_; reports.step("page " + name_); _clear(); kk = _now_k(); page = Control.new(); page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.theme = _theme(); page.layout_direction = Control.LAYOUT_DIRECTION_LTR; page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; ui.add_child(page); _huds(not name_ in ["", "set"])
	if name_ in STILL:
		_still(true); var p := TextureRect.new(); p.texture = load("res://assets/ui/menu/back.webp"); p.material = _moving(); p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.add_child(p)
	if POSES.has(name_): pose = name_
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0.043, 0.055, 0.082, dim if name_ != "main" and name_ != "solo" and name_ != "garage" and name_ != "friends" and name_ != "way" and name_ != "kind" else 0.0)); gr.set_color(1, Color(0.043, 0.055, 0.082, maxf(dim, 0.80))); gr.set_offset(0, 0.42)
	if name_ in ["", "lobby", "set"]: gr.set_color(1, gr.get_color(0))
	gt.gradient = gr; gt.width = 256; gt.height = 4; g.texture = gt; g.stretch_mode = TextureRect.STRETCH_SCALE; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.add_child(g); return page
func _put(c: Control, x: float, y: float, w: float, h := 0.0) -> Control:   # x from the right edge when positive, from the left when negative
	page.add_child(c); var k := _k()
	if c.layout_direction == Control.LAYOUT_DIRECTION_RTL: x = -x
	var a := 1.0 if x > 0 else 0.0; c.anchor_left = a; c.anchor_right = a; c.offset_left = (-x - w) * k if x > 0 else -x * k; c.offset_right = c.offset_left + w * k; c.offset_top = y * k; c.offset_bottom = (y + h) * k; return c
func _box(x: float, y: float, w: float, plain := false) -> VBoxContainer:
	var v := VBoxContainer.new(); v.layout_direction = Control.LAYOUT_DIRECTION_RTL
	if plain: _put(v, x, y, w); return v
	var p := PanelContainer.new(); p.layout_direction = Control.LAYOUT_DIRECTION_RTL; _put(p, x, y, w); p.add_child(v); return v
func _panel(v: Node) -> VBoxContainer:   # a dark plate inside a column of plates
	var p := PanelContainer.new(); p.layout_direction = Control.LAYOUT_DIRECTION_RTL; v.add_child(p); var o := VBoxContainer.new(); p.add_child(o); return o
func _mid(w: float) -> VBoxContainer:   # one panel in the middle of the screen
	var o := CenterContainer.new(); o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(o); var p := PanelContainer.new(); o.add_child(p); p.layout_direction = Control.LAYOUT_DIRECTION_RTL; p.custom_minimum_size.x = w * _k(); var v := VBoxContainer.new(); p.add_child(v); return v
func _text(v: Node, s: String, size := 27, c := Color.WHITE, mid := false, fat := false) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", int(size * _k())); l.add_theme_color_override("font_color", c); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_RIGHT; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.text_direction = Control.TEXT_DIRECTION_RTL; l.layout_direction = Control.LAYOUT_DIRECTION_LTR; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if fat: l.add_theme_font_override("font", heavy)
	v.add_child(l); return l
func _btn(v: Node, s: String, f: Callable, first := false) -> Button:
	var b := Button.new(); b.text = s; b.pressed.connect(func(): _click(); f.call()); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.focus_entered.connect(_tick); v.add_child(b); var n := Signs.of(s)
	if n != "" and v != page: _pic(b, n, 34)
	if first: b.grab_focus.call_deferred()
	return b
func _pic(b: Button, n: String, big: float) -> void:   # a sign beside the words of a button, in their colour
	b.icon = Signs.pic(n); b.add_theme_constant_override("icon_max_width", int(big * _k())); b.add_theme_constant_override("h_separation", int(12 * _k())); b.layout_direction = Control.LAYOUT_DIRECTION_RTL
	for q in ["icon_focus_color", "icon_pressed_color", "icon_hover_pressed_color"]: b.add_theme_color_override(q, INK)
	for q in ["icon_normal_color", "icon_hover_color"]: b.add_theme_color_override(q, PALE)
func _sign(v: Node, s: String, f: Callable, first := false, high := 92.0, _about := "") -> Button:   # a road sign over the whole width: what it is as a picture, its word, an arrow
	var b := _btn(v, s, f, first); var k := _k(); b.icon = null; b.custom_minimum_size.y = high * k; b.layout_direction = Control.LAYOUT_DIRECTION_LTR; b.alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.text_direction = Control.TEXT_DIRECTION_RTL; b.add_theme_font_override("font", heavy); b.add_theme_font_size_override("font_size", int(high * 0.36 * k)); var n := Signs.of(s)
	for q in [["normal", Signs.TOP, PALE], ["hover", Signs.TOP.lightened(0.14), YELLOW], ["pressed", YELLOW, INK], ["focus", YELLOW, INK]]: var st := _plate_(q[1], 16, 3.5, q[2], 30, 4); st.content_margin_right = (high * 0.55 + 46 if n != "" else 30.0) * k; b.add_theme_stylebox_override(q[0], st)
	var a := Signs.ic("arrow-left", high * 0.42 * k, PALE); b.add_child(a); a.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); a.offset_left = 26 * k; a.offset_right = a.offset_left + high * 0.42 * k; var pics := [a]
	if n != "": var i := Signs.ic(n, high * 0.55 * k, PALE); b.add_child(i); i.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); i.offset_right = -28 * k; i.offset_left = i.offset_right - high * 0.55 * k; pics.append(i)
	_ink(b, pics); return b
func _ink(b: Button, pics: Array) -> void:   # white on blue, black on yellow
	var normal := b.get_theme_stylebox("normal"); var on := b.get_theme_stylebox("focus")
	b.focus_entered.connect(func(): b.add_theme_stylebox_override("normal", on); b.add_theme_color_override("font_hover_color", INK); for i in pics: i.self_modulate = INK)
	b.focus_exited.connect(func(): b.add_theme_stylebox_override("normal", normal); b.add_theme_color_override("font_hover_color", PALE); for i in pics: i.self_modulate = PALE)
func _post(x: float, y: float, w: float, h: float, n: String, s: String, f: Callable, first := false, on := false) -> Button:   # a sign that stands by itself: the picture above its word
	var b := _btn(page, s, f, first); page.remove_child(b); _put(b, x, y, w, h); var k := _k(); var z := minf(h * 0.46, w * 0.52); b.add_theme_font_override("font", heavy); b.add_theme_font_size_override("font_size", int(minf(36.0, w * 0.142) * k)); b.text_direction = Control.TEXT_DIRECTION_RTL
	for q in [["normal", YELLOW if on else Signs.TOP, INK if on else PALE], ["hover", (YELLOW if on else Signs.TOP).lightened(0.14), YELLOW if not on else INK], ["pressed", YELLOW, INK], ["focus", YELLOW, INK]]: var st := _plate_(q[1], 22, 5, q[2], 8, 0); st.content_margin_top = h * 0.60 * k; b.add_theme_stylebox_override(q[0], st)
	var i := Signs.ic(n, z * k, INK if on else PALE); b.add_child(i); i.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); i.offset_top = h * 0.15 * k; i.offset_bottom = i.offset_top + z * k; _ink(b, [i]); return b
const Tiles := preload("res://ui/tiles.gd")
const Signs := preload("res://ui/signs.gd")
func _tile(x: float, y: float, w: float, h: float, pic: String, s: String, about: String, f: Callable, place: int, many: int, first := false) -> Button:   # a moving picture from the game, and under it what it is and what it does
	var b := _btn(page, s, f, first); page.remove_child(b); _put(b, x, y, w, h); var k := _k(); var low := 104.0 if h > 270 else 92.0; var big := 35 if h > 270 else 31
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.text_direction = Control.TEXT_DIRECTION_RTL; b.add_theme_font_override("font", heavy); b.add_theme_font_size_override("font_size", int(big * k))
	for q in [["normal", PALE, 3.0], ["hover", YELLOW, 4.0], ["pressed", YELLOW, 4.0], ["focus", YELLOW, 4.0]]:
		var st := _flat(Color.TRANSPARENT, 10, q[2], q[1], 22, 0); st.content_margin_top = (h - low) * k; st.content_margin_bottom = 38 * k; b.add_theme_stylebox_override(q[0], st)
	b.add_theme_color_override("font_pressed_color", PALE)
	var l := Label.new(); l.text = about; l.text_direction = Control.TEXT_DIRECTION_RTL; l.layout_direction = Control.LAYOUT_DIRECTION_LTR; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.clip_text = true; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_font_size_override("font_size", int(22 * k)); b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); l.offset_left = 14 * k; l.offset_right = -22 * k; l.offset_top = -47 * k; l.offset_bottom = -7 * k
	var t := Tiles.new(); t.plate = low * k; t.round_ = 10 * k; t.place = place; t.many = many; b.add_child(t); t.setup(pic, Prefs.phone_like()); _lit(b, t, l); _rise(b, place); b.set_meta("tile", true); return b
func _small(h: Node, sign_: String, s: String, f: Callable) -> Button:   # the row under the tiles: a drawn sign over one word
	var b := _btn(h, s, f); var k := _k(); b.icon = null; b.layout_direction = Control.LAYOUT_DIRECTION_LTR; b.custom_minimum_size.y = 104 * k; b.size_flags_stretch_ratio = 1.0; b.add_theme_font_size_override("font_size", int(24 * k))
	for q in [["normal", Signs.TOP, PALE], ["hover", Signs.TOP.lightened(0.14), YELLOW], ["pressed", YELLOW, YELLOW], ["focus", YELLOW, YELLOW]]:
		var st: StyleBox = _plate_(q[1], 16, 3, q[2] if q[0] != "pressed" else INK, 6, 0) if q[0] != "focus" else _flat(Color.TRANSPARENT, 10, 0, PALE, 6, 0); st.content_margin_top = 50 * k; st.content_margin_bottom = 12 * k; b.add_theme_stylebox_override(q[0], st)
	var plain := b.get_theme_stylebox("normal"); var on := b.get_theme_stylebox("pressed")
	var t := Tiles.new(); t.glyph = sign_; t.ink = PALE; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(t); t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _lit(b, t, null)
	b.focus_entered.connect(func(): b.add_theme_stylebox_override("normal", on); b.add_theme_stylebox_override("hover", on)); b.focus_exited.connect(func(): b.add_theme_stylebox_override("normal", plain); b.remove_theme_stylebox_override("hover")); return b
func _lit(b: Button, t: Control, l: Label) -> void:
	var to := func(on: bool) -> void:
		t.light(on); b.add_theme_color_override("font_hover_color", INK if on else PALE)
		if l: l.add_theme_color_override("font_color", INK if on else SOFT)
	to.call(false); b.focus_entered.connect(to.bind(true)); b.focus_exited.connect(to.bind(false))
func _grid(rows: Array) -> void:   # the arrows walk the tiles as they are seen: each row from the right, up and down to the nearest one
	for i in rows.size():
		for j in rows[i].size():
			var c: Control = rows[i][j]
			if j > 0: c.focus_neighbor_right = c.get_path_to(rows[i][j - 1]); rows[i][j - 1].focus_neighbor_left = rows[i][j - 1].get_path_to(c)
			for q in [i - 1, i + 1]:
				if q < 0 or q >= rows.size(): continue
				var near: Control = rows[q][0]
				for o: Control in rows[q]: if absf(o.get_global_rect().get_center().x - c.get_global_rect().get_center().x) < absf(near.get_global_rect().get_center().x - c.get_global_rect().get_center().x) - 1.0: near = o
				c.set("focus_neighbor_top" if q < i else "focus_neighbor_bottom", c.get_path_to(near))
func _tiles() -> Array: return page.find_children("*", "Button", false, false).filter(func(b): return b.has_meta("tile"))
var risen := ""
func _rise(b: Button, i: int) -> void:   # the tiles come in one after the other, once for each visit of a page
	if i == 0: Tiles.turn_from = Time.get_ticks_msec()
	if risen == page_name: return
	b.modulate.a = 0.0; b.pivot_offset = b.size / 2.0; b.scale = Vector2.ONE * 0.94; var w := b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	w.tween_property(b, "modulate:a", 1.0, 0.22).set_delay(i * 0.05); w.tween_property(b, "scale", Vector2.ONE, 0.26).set_delay(i * 0.05)
	w.chain().tween_callback(func(): risen = page_name)
func _go_btn(v: Node, s: String, f: Callable, first := false) -> Button:   # the one yellow button that starts things
	var b := _btn(v, s, f, first); b.custom_minimum_size.y = 88 * _k(); b.add_theme_font_override("font", heavy); b.add_theme_font_size_override("font_size", int(36 * _k()))
	b.add_theme_stylebox_override("normal", _plate_(YELLOW.darkened(0.08), 20, 4, INK)); b.add_theme_stylebox_override("hover", _plate_(YELLOW, 20, 4, INK)); b.add_theme_stylebox_override("focus", _plate_(YELLOW.lightened(0.12), 20, 7, PALE)); b.add_theme_color_override("font_color", INK); b.add_theme_color_override("font_hover_color", INK)
	if b.icon: b.add_theme_constant_override("icon_max_width", int(48 * _k()))
	for q in ["icon_normal_color", "icon_hover_color"]: b.add_theme_color_override(q, INK)
	return b
# one setting: its name and every choice in view. Left and right change it, a click picks. More than eight choices show as ‹ value ›
class Row extends PanelContainer:
	var opts: Array; var at := 0; var pick: Callable; var tags: Array = []; var arrows: Array = []; var say: Label; var name_l: Label; var m: Node; var tight := false; var sign_: TextureRect; var flip: Control; var road: Control; var pics := false
	func paint() -> void:
		var f := has_focus(); add_theme_stylebox_override("panel", m._flat(YELLOW if f else Color(1, 1, 1, 0.0), 12, 0, PALE, 14, 1 if tight else 5)); name_l.add_theme_color_override("font_color", INK if f else PALE)
		if sign_: sign_.self_modulate = INK if f else YELLOW
		for i in tags.size():
			var on: bool = i == at; tags[i].add_theme_stylebox_override("normal", m._flat((INK if f else PALE) if on else (Color(0, 0, 0, 0.12) if f else Color(1, 1, 1, 0.14)), 9, 0, PALE, 15 if pics else 17, 0 if tight else 3)); var c: Color = (YELLOW if f else INK) if on else (INK if f else PALE); tags[i].add_theme_color_override("font_color", c); tags[i].add_theme_color_override("icon_normal_color", c)
			if pics: tags[i].text = str(opts[i]) if on else ""
		if flip: flip.on = at == 0; flip.dark = f; flip.queue_redraw()
		if road: road.at = at; road.dark = f; road.queue_redraw(); say.text = str(at * 10); say.add_theme_color_override("font_color", INK if f else PALE)
		elif say:
			for b: Button in arrows: b.add_theme_stylebox_override("normal", m._flat(Color(0, 0, 0, 0.14) if f else Color(1, 1, 1, 0.14), 9, 0, PALE, 14, 1)); b.add_theme_color_override("icon_normal_color", INK if f else PALE)
			say.text = str(opts[at]); say.add_theme_color_override("font_color", INK if f else YELLOW)
	func to(i: int) -> void:
		i = clampi(i, 0, opts.size() - 1) if opts.size() > 3 else posmod(i, opts.size())
		if i == at: return
		at = i; m._click(); pick.call(i); Prefs.save(); paint()
	func _gui_input(e: InputEvent) -> void:
		var one := -1 if road else 1   # a road is driven from the left to the right
		if e.is_action_pressed("ui_left", true): to(at + one); accept_event()
		elif e.is_action_pressed("ui_right", true): to(at - one); accept_event()
		elif e.is_action_pressed("ui_accept"): to(at + 1 if at < opts.size() - 1 else 0); accept_event()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: grab_focus()
var tight := false             # the rows made now stand closer: many of them on one page
func _row(v: Node, title: String, opts: Array, at: int, pick: Callable, first := false, step := false) -> Row:
	var r := Row.new(); r.m = self; r.tight = tight; r.opts = opts; r.at = clampi(at, 0, opts.size() - 1); r.pick = pick; r.focus_mode = Control.FOCUS_ALL; r.layout_direction = Control.LAYOUT_DIRECTION_RTL; r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(r); var k := _k()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", int(6 * k)); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(h); var n := Signs.of(title)
	if n != "": r.sign_ = Signs.ic(n, (32 if tight else 42) * k); h.add_child(r.sign_); var gap := Control.new(); gap.custom_minimum_size.x = 4 * k; h.add_child(gap)
	r.name_l = _text(h, title, 25 if tight else 29)
	if Signs.is_switch(opts):
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(86, 40 if tight else 46) * k; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.pressed.connect(func(): r.grab_focus(); r.to(r.at + 1)); h.add_child(b); r.flip = Signs.Switch.new(); r.flip.k = k; r.flip.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(r.flip); r.flip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for q in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(q, StyleBoxEmpty.new())
	elif Signs.is_road(opts):
		r.road = Signs.Road.new(); r.road.k = k; r.road.custom_minimum_size = Vector2(760, 72) * k; r.road.went.connect(func(i: int): r.grab_focus(); r.to(i)); h.add_child(r.road); r.say = _text(h, "", 30, PALE, true, true); r.say.custom_minimum_size.x = 80 * k; r.say.size_flags_horizontal = Control.SIZE_SHRINK_END
	elif opts.size() <= 8 and not step:
		r.pics = Signs.picks(opts)
		for i in opts.size():
			var b := Button.new(); b.text = str(opts[i]); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", int((23 if tight else 24) * k)); b.pressed.connect(func(): r.grab_focus(); r.to(i)); h.add_child(b); r.tags.append(b)
			if r.pics: _pic(b, Signs.PICKS[str(opts[i])], 30 if tight else 36); b.tooltip_text = str(opts[i]); b.add_theme_color_override("icon_hover_color", INK)
			for q in ["hover", "pressed"]: b.add_theme_stylebox_override(q, _flat(PALE.darkened(0.25), 9, 0, PALE, 15 if r.pics else 17, 0 if tight else 3))
			b.add_theme_color_override("font_hover_color", INK)
	else:
		for q in [["arrow-right", -1], ["", 0], ["arrow-left", 1]]:
			if q[1] == 0: r.say = _text(h, "", 24 if tight else 26, YELLOW, true); r.say.custom_minimum_size.x = 150 * k; r.say.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; continue
			var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; _pic(b, q[0], 28); b.custom_minimum_size.y = (34 if tight else 42) * k; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.pressed.connect(func(): r.grab_focus(); r.to(r.at + q[1])); h.add_child(b); r.arrows.append(b)
	r.focus_entered.connect(func(): _tick(); r.paint()); r.focus_exited.connect(r.paint); r.paint()
	if first: r.grab_focus.call_deferred()
	return r
func _yes(v: Node, title: String, key: String, words: Array = ["أيوه", "لأ"], after := Callable()) -> Row:
	return _row(v, title, words, 0 if Prefs.d[key] else 1, func(i): Prefs.d[key] = i == 0; after.call() if after.is_valid() else null)
func _head(title: String, back: Callable) -> void:
	var l := _text(page, title, 52, PALE, false, true); page.remove_child(l); _put(l, 64, 44, 900, 76); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45)); l.add_theme_constant_override("outline_size", int(8 * _k())); _leave_btn(back)
func _leave_btn(back: Callable) -> void:   # the sign on the left that leads out of a page
	var b := Button.new(); b.text = "رجوع"; b.focus_mode = Control.FOCUS_NONE; _pic(b, "arrow-left", 36); b.layout_direction = Control.LAYOUT_DIRECTION_LTR; b.add_theme_stylebox_override("normal", _plate_(Signs.TOP, 16, 3.5, PALE, 24, 6)); b.add_theme_stylebox_override("hover", _plate_(Signs.TOP.lightened(0.14), 16, 3.5, YELLOW, 24, 6)); b.add_theme_stylebox_override("pressed", _plate_(YELLOW, 16, 3.5, INK, 24, 6)); b.pressed.connect(func(): _click(); back.call()); _put(b, -64, 44, 190, 76); on_back = back
var on_back := Callable()
func _hints(list: Array, right := false) -> void:   # [key, what it does]
	if Prefs.phone_like(): return
	var h := HBoxContainer.new(); _put(h, 64 if right else -64, 1010, 560 if right else 600, 44); h.add_theme_constant_override("separation", int(10 * _k()))
	for q in list:
		var c := Label.new(); c.text = q[0]; c.add_theme_stylebox_override("normal", _flat(PALE, 6, 0, PALE, 12, 0)); c.add_theme_color_override("font_color", INK); c.add_theme_font_size_override("font_size", int(22 * _k())); h.add_child(c)
		var l := Label.new(); l.text = q[1]; l.add_theme_font_size_override("font_size", int(23 * _k())); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); l.add_theme_constant_override("outline_size", int(6 * _k())); h.add_child(l); var g := Control.new(); g.custom_minimum_size.x = 14 * _k(); h.add_child(g)
var tick_t := 0
func _tick() -> void:   # a soft sound as the selection moves; not for the first focus of a page
	if Time.get_ticks_msec() - tick_t > 60 and page and page.is_inside_tree() and Input.is_anything_pressed(): _click(-20.0)
	tick_t = Time.get_ticks_msec()
func _click(db := -8.0) -> void:
	var p := AudioStreamPlayer.new(); p.stream = Voice.sound("click"); p.volume_db = db; add_child(p); p.play(); p.finished.connect(p.queue_free)
# ---------- pages ----------
func _logo(v: Node, size: int, mid := false) -> void:
	var c := Control.new(); c.layout_direction = Control.LAYOUT_DIRECTION_LTR; c.custom_minimum_size.y = size * 1.95 * _k(); v.add_child(c); var f := FontVariation.new(); f.base_font = heavy.base_font; f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 1000}; f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.16, 1), Vector2.ZERO)
	c.draw.connect(func():
		for i in 2: c.draw_string(f, Vector2(-8 * _k(), size * (0.80 + 0.90 * i) * _k()), ["OCTOBER", "HUNTERS"][i], HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_RIGHT, c.size.x, int(size * _k()), [PALE, YELLOW][i]))
func _loading(dark := false) -> void:   # the key art, which already carries the name, and how far the road is. dark: the opening film comes, so nothing but black before and after it
	_page(); page_name = "loading_map"; var c := ColorRect.new(); c.color = Color.BLACK if dark else Color(0.03, 0.036, 0.05); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.add_child(c)
	var p := TextureRect.new(); p.texture = load("res://assets/icon/loading.png"); p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); page.add_child(p)
	var v := VBoxContainer.new(); page.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BEGIN; v.offset_left = -450 * _k(); v.offset_right = 450 * _k(); v.offset_top = -26 * _k(); v.offset_bottom = -26 * _k(); v.add_theme_constant_override("separation", int(6 * _k()))
	_text(v, "محور ٢٦ يوليو. من أكتوبر لميدان لبنان.", 30, PALE, true); bar = ProgressBar.new(); bar.max_value = 1; bar.show_percentage = false; bar.custom_minimum_size.y = 12 * _k(); v.add_child(bar); p.visible = not dark; v.visible = not dark
var seen := ["", -1, "", "", false]
func _preview(id := "", force := false) -> void:
	if id == "": id = Prefs.d["car" if who == 0 else "car2"]
	var paint: int = Prefs.coat(who); var now := [id, paint, Prefs.d.look, Prefs.d.mate_look, Prefs.d.mate, inside, hash(Prefs.trim(id))]
	if show_car and now == seen and not force: return
	seen = now
	if show_car: show_car.queue_free()
	var mo := Car.model(id, Garage.PAINTS[paint], 0.03); show_car = mo.node; world.add_child(show_car); var trm := Prefs.trim(id); Car.fit(show_car, mo.mats, trm); Car.people(show_car, id, Prefs.d.look, Prefs.d.mate_look if Prefs.d.mate else "")
	if Prefs.phone_like() and id in ["cerato","carens"]: preload("res://visual/kia.gd").showroom(show_car,id)
	if not Prefs.phone_like(): var cab := Cabin.new(); show_car.add_child(cab); cab.build(show_car, id)   # seats and dashboard behind the glass
	for m in mo.mats:
		m.set_shader_parameter("studio", inside)   # every part, or some of them mirror the sky of the street
		if m.get_meta("kind", "") == "glass" and not int(trm.get("kit", {}).get("glass", 0)): m.set_shader_parameter("alpha", .51 if inside else .44)   # tinted glass shows its own darkness
	var down: float = club.Custom.air_drop(id) if trm.get("kit", {}).get("air", 0) else Garage.LOWS[trm.low]   # with air suspension it lies down when it stands
	show_car.global_transform = world.lane_frame(world.spot(), -1.8); show_car.position.y += 0.10 + (Bay.HEIGHT if inside else 0.0) - down; for i in 4:
		var w := show_car.get_node_or_null(["FL", "FR", "RL", "RR"][i]) as Node3D
		if w: var lie := Car.settle(show_car, i, down); w.position += lie.origin + Vector3(0, down, 0); w.basis = lie.basis * w.basis
	show_car.get_node("Under").position.y = .028 + down
	cam.make_current(); _shine()
func _lens() -> void:   # in the menu the far side of the road goes soft, like through a real lens
	var a: CameraAttributesPractical = null
	if best and not inside and not Prefs.phone_like(): a = CameraAttributesPractical.new(); a.dof_blur_far_enabled = true; a.dof_blur_far_distance = 13.0; a.dof_blur_far_transition = 30.0; a.dof_blur_amount = 0.055
	cam.attributes = a
func _shine() -> void:   # by night the car on show gets its lamps and a light above
	if not show_car or inside: return
	for n in show_car.get_children(): if n.has_meta("shine"): n.queue_free()
	if Weather.night == 0.0:   # by day: a soft box in front, a warm edge from behind
		for q in [[Vector3(-3.4, 2.6, -5.2), Color(1.0, 0.97, 0.92), 3.0, 9.0], [Vector3(-3.8, 2.2, 3.4), Color(1.0, 0.80, 0.58), 2.2, 8.0]]:
			var o := OmniLight3D.new(); o.position = q[0]; o.light_color = q[1]; o.light_energy = q[2]; o.omni_range = q[3]; o.light_size = 1.2; o.light_specular = 0.0; o.light_cull_mask = Weather.OUT; o.set_meta("shine", true); show_car.add_child(o)
		return
	var z: Vector3 = show_car.get_meta("size"); var id_ := show_car.scene_file_path.get_file().get_basename(); var tint: Color = preload("res://visual/bmw_lamps.gd").of(id_, Prefs.trim(id_).get("kit", {})); var a := [preload("res://visual/lamps.gd").beam(id_, z, tint), Weather.headlights(z, true, tint), OmniLight3D.new(), OmniLight3D.new()]
	for i in [2, 3]: a[i].light_color = Color(1.0, 0.84, 0.66) if i == 2 else Color(0.62, 0.74, 1.0); a[i].light_energy = 5.0; a[i].omni_range = 11.0; a[i].light_specular = 0.15; a[i].position = Vector3(3.2, 3.6, -2.6) if i == 2 else Vector3(-3.0, 3.2, 2.8); a[i].light_cull_mask = Weather.OUT
	for n in a: n.set_meta("shine", true); show_car.add_child(n)
func _walk(mode:=5) -> void:
	if world.ready_for != 0:
		show_car.queue_free()
		show_car=null
		await _travel(0)
		_preview()
	_page(0.0,"walk")
	page.get_child(0).hide()
	show_car.hide()
	Weather.apply(world,mode)
	cam.attributes=null
	cam.make_current()
	cam.fov=54
	var a:Transform3D=world.face(6009.2+1269.0,47.5)
	cam.global_position=a*Vector3(-11,2.15,23.5)
	cam.look_at(a*Vector3(1.6,3.52,0))
	_head("ممشى زايد", club.visit)
	var row:=HBoxContainer.new()
	_put(row,(_wide()-642)*.5,942,642,70)
	for sky in [0,5,1]:
		_btn(row,Weather.NAMES[sky],func(): _walk(sky),mode==sky)
func _menu() -> void:
	if page_name=="walk":
		show_car.show()
		_lens()
		eye[2]=0.0
	if world and Weather.kind != 5: Weather.apply(world, 5); _shine()
	Items.on = true; lobby = false; who = 0; on_back = Callable(); get_tree().paused = false; _page(0.0, "main"); _preview(); var t := _box(64, 34, 860, true); t.add_theme_constant_override("separation", 0); _logo(t, 82)
	_tile(64, 212, 423, 340, "solo", "العب لوحدك", "سباق وبطولة ومطاردة، على %d طرق" % world.STAGES.size(), _choose.bind("solo"), 0, 5, true)
	_tile(501, 212, 423, 340, "friends", "العب مع صحابك", "أونلاين، أو على نفس الجهاز", _friends, 1, 5)
	_tile(64, 566, 277, 284, "roam", "جولة حرة", "سوق على مزاجك", _choose.bind("roam"), 2, 5)
	_tile(355, 566, 278, 284, "garage", "الجراج", "%d عربية، والورشة" % Garage.SPECS.size(), func(): _garage(_menu), 3, 5)
	_tile(647, 566, 277, 284, "visits", "عالم أكتوبر", "طريق البطل والمعالم", club.home, 4, 5)
	var h := HBoxContainer.new(); h.layout_direction = Control.LAYOUT_DIRECTION_RTL; _put(h, 64, 864, 860, 104); h.offset_left = h.offset_right - 860 * _k()
	_small(h, "set", "الإعدادات", _settings); _small(h, "me", "حسابي", _account); _small(h, "film", "الإنترو", _intro)
	if not Prefs.phone_like(): _small(h, "out", "خروج", _close)
	var ti := _tiles(); h.sort_children.connect(func(): if is_instance_valid(h) and h.is_inside_tree(): _grid([ti.slice(0, 2), ti.slice(2), h.get_children()])); Tiles.warm(Prefs.phone_like())
	var w := VBoxContainer.new(); w.layout_direction = Control.LAYOUT_DIRECTION_LTR; _put(w, -64, 60, 560)
	var card := PanelContainer.new(); var cs := StyleBoxFlat.new(); cs.bg_color = Color(0.043, 0.055, 0.082, 0.74); cs.set_corner_radius_all(int(10 * _k())); cs.content_margin_left = 18 * _k(); cs.content_margin_right = 22 * _k(); cs.content_margin_top = 8 * _k(); cs.content_margin_bottom = 10 * _k()
	card.add_theme_stylebox_override("panel", cs); card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; card.mouse_filter = Control.MOUSE_FILTER_IGNORE; w.add_child(card); var who_ := VBoxContainer.new(); who_.layout_direction = Control.LAYOUT_DIRECTION_LTR; who_.mouse_filter = Control.MOUSE_FILTER_IGNORE; card.add_child(who_)   # the sign of the mall shines behind these words
	for q in [[Prefs.d.name, 32], [Garage.SPECS[Prefs.d.car].title, 25], [_n(Wallet.coins) + " كوينز", 28]]: var l := _text(who_, q[0], q[1], PALE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5)); l.add_theme_constant_override("outline_size", int(6 * _k()))
	_hints([["الأسهم", "اختار"], ["Enter", "تمام"], ["Tab", "الترتيب الجاي"], ["F11", "ملء الشاشة"]]); _news()
	var pres := _go_btn(w, "", _gift); pres.add_theme_font_size_override("font_size", int(25 * _k()))
	var here := func(): pres.visible = Account.title == "" or Account.gift_ready(); pres.text = "اعمل حساب وخد 7 هدايا ترحيب" if Account.title == "" else "هدية الترحيب: %s كوينز" % _n(Account.gift_size())
	acc.changed.connect(here); pres.tree_exiting.connect(func(): acc.changed.disconnect(here)); here.call()
	news.good(); news.ask()   # a small update is offered under the name and the coins
	var up := _go_btn(w, "", news.press); up.add_theme_font_size_override("font_size", int(25 * _k())); var show_ := func(): up.text = news.words(); up.visible = up.text != ""
	news.changed.connect(show_); up.tree_exiting.connect(func(): news.changed.disconnect(show_)); show_.call()
	board = Boards.new(); _put(board, -64, 280, 560, 600); board.setup(self, recs, w)
func _n(x: int) -> String:   # 12500 -> 12,500
	var s := str(absi(x)); var o := ""
	while s.length() > 3: o = "," + s.right(3) + o; s = s.left(-3)
	return ("-" if x < 0 else "") + s + o
var purse: Label
func _coins() -> void:
	var l := _text(page, _n(Wallet.coins) + " كوينز", 28, INK, true, true); page.remove_child(l); l.add_theme_stylebox_override("normal", _flat(YELLOW, 10)); _put(l, -260, 52, 260, 58); purse = l
var film: Intro
func _intro() -> void: _film(true)
func _film(again: bool) -> void:   # again: from the menu, with everything ready behind it
	if film or race: return
	Prefs.d.film = true; Prefs.save(); music.stream_paused = true; city.stream_paused = true; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN; get_viewport().disable_3d = true
	film = Intro.new(); film.ready_ = again; add_child(film); film.wake.connect(func(): get_viewport().disable_3d = false)
	film.over.connect(func(): film = null; get_viewport().disable_3d = still; music.stream_paused = false; city.stream_paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; eye[2] = 0.0)
	film.begin(font)
func _gift() -> void:   # from the main menu or the account page
	if Account.title == "": _account(); return
	var n := Account.take_gift(); var where := page_name
	if n > 0 and where != "account": Account.news = "أخدت %s كوينز. " % _n(n) + ("بكرة هدية %s" % _n(Account.GIFTS[Account.step() + 1]) if Account.step() < 6 else "دي آخر هدية ترحيب")
	if where == "account": _account()
	else: _menu()
func _account() -> void:   # name and secret, or what is kept in the account
	_page(0.0, "friends"); page_name = "account"; _preview(); _head("حسابي", _menu); var v := _box(64, 144, 760); v.add_theme_constant_override("separation", int(8 * _k()))
	if Account.title != "" and Account.token != "":
		_text(v, Account.title, 44, PALE, false, true); var st := _text(v, acc.say, 25, YELLOW)
		for q in [["الكوينز", _n(Wallet.coins)], ["العربيات", "%d من %d" % [Wallet.owned.size(), Garage.SPECS.size()]], ["السباقات", _n(Wallet.races)], ["المركز الأول", _n(Wallet.wins)]]: var g := HBoxContainer.new(); v.add_child(g); _text(g, q[0], 28); _text(g, q[1], 28, PALE, false, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var week := HBoxContainer.new(); week.layout_direction = Control.LAYOUT_DIRECTION_RTL; week.add_theme_constant_override("separation", int(8 * _k())); v.add_child(week); var pt := _text(v, "أسبوع الترحيب: هدية كل يوم، واللي يفوتك راحت.", 22, SOFT); var pr := _go_btn(v, "", _gift)
		var up := func() -> void:
			st.text = acc.say; pr.visible = Account.gift_ready(); week.visible = Account.welcome(); pt.visible = week.visible
			if not week.visible: return
			var t := Account.step(); pr.text = "خد هدية النهارده: %s كوينز" % _n(Account.gift_size())
			for c in week.get_children(): week.remove_child(c); c.queue_free()
			for i in 7:
				var had: bool = Account.mask >> i & 1; var now := i == t and not had; var l := _text(week, "يوم %d\n%s" % [i + 1, "خدتها" if had else "فاتت" if i < t else _n(Account.GIFTS[i])], 21, INK if now else YELLOW if had else Color(1, 1, 1, 0.35) if i < t else PALE, true, true)
				l.add_theme_stylebox_override("normal", _flat(YELLOW if now else Color(1, 1, 1, 0.10 if i >= t or had else 0.04), 8, 0, PALE, 2, 4))
		up.call()
		acc.changed.connect(up); st.tree_exiting.connect(func(): acc.changed.disconnect(up))
		_text(v, "ادخل بنفس الاسم والرقم السري، وكل ده معاك على أي جهاز.", 22, SOFT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sign(v, "تمام", _menu, true, 76); _btn(v, "اخرج من الحساب", func(): st.text = "بنخرج..."; await acc.leave(); if page_name == "account": _account())
		_hints([["↑ ↓", "اختار"], ["Enter", "تمام"], ["Esc", "رجوع"]]); return
	var again := Account.title != ""; _text(v, "احفظ الكوينز والعربيات والتعديلات، وترجعلك على أي جهاز. وليك هدية كوينز كل يوم لأول 7 أيام." if not again else "اكتب الرقم السري تاني عشان نكمل حفظ على السيرفر.", 26, PALE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var f: Array = []
	for q in [["الاسم", Account.title if again else Prefs.d.name, 16], ["الرقم السري", "", 40]]:
		var h := HBoxContainer.new(); v.add_child(h); _text(h, q[0], 28).size_flags_stretch_ratio = 0.6; var e := LineEdit.new(); e.text = q[1]; e.max_length = q[2]; e.secret = f.size() == 1; e.placeholder_text = "6 حروف أو أرقام على الأقل" if e.secret else ""; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(e); f.append(e)
	var out := _text(v, "الرقم السري للعبة بس: متستخدمش رقم إيميلك. واكتبه عندك، لأنه مبيرجعش لو اتنسى.", 23, SOFT); out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; var going := [false]
	var go := func(fresh: bool) -> void:
		if going[0]: return
		going[0] = true; out.text = "ثانية واحدة..."; out.add_theme_color_override("font_color", PALE); await get_tree().process_frame; await get_tree().process_frame; var why := await acc.enter(fresh, f[0].text, f[1].text); going[0] = false
		if page_name != "account": return
		if why == "": _account()
		else: out.text = why; out.add_theme_color_override("font_color", YELLOW)
	f[0].text_submitted.connect(func(_t): f[1].grab_focus()); f[1].text_submitted.connect(func(_t): go.call(false))
	_sign(v, "ادخل بحسابي", func(): go.call(false), true, 80)
	if again: _btn(v, "كمّل من غير الحساب", func(): await acc.leave(); if page_name == "account": _account())
	else: _sign(v, "اعمل حساب جديد", func(): go.call(true), false, 80); _text(v, "الحساب الجديد بياخد اللي كسبته لحد دلوقتي.", 23, SOFT)
	_hints([["↑ ↓", "اختار"], ["Enter", "تمام"], ["Esc", "رجوع"]])
func _friends() -> void:
	gathering = false; _page(0.0, "friends"); _preview(); _head("العب مع صحابك", _menu)
	_tile(64, 160, 423, 375, "friends", "سباق أونلاين", "كل واحد على جهازه، بكود", _choose.bind("net"), 0, 4, true); _tile(501, 160, 423, 375, "meet", "تجمّع صحابك", "لفوا وانزلوا وصوّروا، بكود", _gather, 1, 4)
	_tile(64, 549, 423, 375, "split", "شاشة مقسومة", "لاعبين على نفس الجهاز", _choose.bind("split"), 2, 4); _tile(501, 549, 423, 375, "crew", "إنتوا الاتنين في عربية", "واحد يسوق، والتاني يرمي عليهم", _choose.bind("crew"), 3, 4); var ti := _tiles(); _grid([ti.slice(0, 2), ti.slice(2)])
	_hints([["الأسهم", "اختار"], ["Enter", "تمام"], ["Esc", "رجوع"]])
func _gather() -> void: gathering = true; lobby = true; _lobby()
const WAYS := ["أركيد", "واقعية"]   # Prefs.d.handling
const GAMES := {"solo": "العب لوحدك", "split": "شاشة مقسومة", "crew": "إنتوا الاتنين في عربية", "roam": "جولة حرة", "career": "طريق البطل", "net": "أونلاين أو واي فاي"}
func _choose(mode: String) -> void:   # a game was picked: first how the car drives, then its rules or the online room
	var job := mode == "career"; who = 0; rules_for = mode; _page(0.0, "way"); Prefs.kit_trying = club.Custom.small(club.config_for(true, club.profile.id)) if job else null; _preview(club.profile.id if job else "")
	_head(GAMES[mode], _menu if mode in ["solo", "roam"] else club.career if job else _friends)
	var take := func(i: int) -> void:
		Prefs.d.handling = i; Prefs.save()
		if mode == "net": gathering = false; lobby = true; _lobby()
		elif mode in ["roam", "career"]: _ready_to(mode)
		else: _pick_kind(mode)
	_tile(64, 160, 860, 375, "arcade", WAYS[0], "سهلة: العربية بتظبط نفسها ومبتبوظش", take.bind(0), 0, 2, Prefs.d.handling == 0)
	_tile(64, 549, 860, 375, "real", WAYS[1], "وزن وانزلاق بجد، والخبط بيبوّظ العربية", take.bind(1), 1, 2, Prefs.d.handling == 1)
	var ti := _tiles(); _grid([[ti[0]], [ti[1]]]); _hints([["↑ ↓", "اختار"], ["Enter", "تمام"], ["Esc", "رجوع"]])
const KIND_PICS := ["solo", "career", "friends", "chase", "fare", "hunt"]
const KIND_SAYS := ["أول واحد يوصل يكسب", "3 سباقات بالنقط", "5 سباقات بالنقط", "اهرب من الشرطة", "وصّل الركاب في ميعادهم", "اللي يتمسك يبقى شرطة"]
func _pick_kind(mode: String) -> void:   # after how it drives: what is played
	who = 0; rules_for = mode; _page(0.0, "kind"); _preview(); _head(GAMES[mode] + "  /  " + WAYS[Prefs.d.handling], _choose.bind(mode)); var ks := _kinds(mode); var three := ks.size() > 4; var now := maxi(0, ks.find(int(Prefs.d.kind))); var line := []
	for i in ks.size():
		var k: int = ks[i]; var col := i % (3 if three else 2); var row := i / (3 if three else 2)
		line.append(_tile(64 + col * (291.5 if three else 437.0), 160 + row * 389, 277 if three else 423, 375, KIND_PICS[k], KINDS[k], KIND_SAYS[k], func(): Prefs.d.kind = k; Prefs.save(); _ready_to(mode), i, ks.size(), i == now))
	var ti := _tiles(); _grid([ti.slice(0, 3), ti.slice(3)] if three else [ti.slice(0, 2), ti.slice(2)]); _hints([["الأسهم", "اختار"], ["Enter", "تمام"], ["Esc", "رجوع"]])
func _ready_to(mode: String) -> void:   # the rules, then go
	var job := mode == "career"; var free := mode == "roam"
	who = 0; rules_for = mode; _page(0.0, "solo"); Prefs.kit_trying = club.Custom.small(club.config_for(true, club.profile.id)) if job else null; _preview(club.profile.id if job else ""); _head(GAMES[mode] + "  /  " + WAYS[Prefs.d.handling] + ("" if job or free else "  /  " + KINDS[Prefs.d.kind if int(Prefs.d.kind) in _kinds(mode) else 0]), (_choose if job or free else _pick_kind).bind(mode)); var w := _box(64, 134, 820, true); w.add_theme_constant_override("separation", int(12 * _k())); _rules(_panel(w), true, mode != "crew")
	if mode == "split":
		var two := HBoxContainer.new(); two.layout_direction = Control.LAYOUT_DIRECTION_RTL; two.add_theme_constant_override("separation", int(12 * _k())); w.add_child(two)
		for i in 2: _btn(two, "لاعب %d: %s" % [i + 1, Garage.SPECS[Prefs.d["car" if i == 0 else "car2"]].title], func(): who = i; _garage(func(): _ready_to(mode)))
	var s := _go_btn(w, "انطلق" if free else "ابدأ السباق", func(): _set_off(mode))
	if job or free: s.grab_focus.call_deferred()
	_hints([["← →", "غيّر"], ["↑ ↓", "اختار"], ["Enter", "تمام"], ["Esc", "رجوع"]])
func _set_off(mode: String) -> void:
	Prefs.save()
	if mode in ["career", "roam"]: club.launch(mode == "career")
	else: _go(mode)
func _rules(v: Node, first := false, mate := true) -> void:
	if Weather.kind != mini(Prefs.d.sky, Weather.NAMES.size() - 1): Weather.apply(world, Prefs.d.sky); _shine()
	var room := rules_for == ""; var job := rules_for == "career"; var free := rules_for == "roam"; tight = true; v.add_theme_constant_override("separation", int((2 if room else 0 if rules_for == "split" else 5) * _k())); var g := v; var top: Row   # the room shows them in two columns
	if free: top = _row(v, "تبدأ من", club.PLACES.map(func(q): return q[0]), Prefs.d.roam_at, func(i): Prefs.d.roam_at = i, first, true)
	elif job: top = _row(v, "طول السباق", ["حسب مستواك", "1 كم", "2 كم", "3.5 كم", "4.6 كم"], Prefs.d.job_far, func(i): Prefs.d.job_far = i, first, true)
	else: top = _row(v, "الطريق", world.STAGES.map(func(q): return "%s   %.1f كم" % [q.name, (q.b - q.a) / 1000.0]), clampi(Prefs.d.stage, 0, world.STAGES.size() - 1), func(i): Prefs.d.stage = i, first, true)
	top.say.custom_minimum_size.x = (260 if free or job else 430) * _k()
	if room: g = GridContainer.new(); g.columns = 2; g.layout_direction = Control.LAYOUT_DIRECTION_RTL; g.add_theme_constant_override("h_separation", int(20 * _k())); g.add_theme_constant_override("v_separation", int(2 * _k())); v.add_child(g)
	if job:
		_row(g, "المنافسين", ["حسب مستواك"] + range(1, 8), Prefs.d.job_with, func(i): Prefs.d.job_with = i, false, true); _row(g, "مستواهم", ["حسب مستواك"] + LEVELS, Prefs.d.job_level, func(i): Prefs.d.job_level = i, false, true)
	elif free:
		_row(g, "عربيات بتجري معاك", range(8), Prefs.d.roam_with, func(i): Prefs.d.roam_with = i); _row(g, "مستواهم", LEVELS, Prefs.d.level, func(i): Prefs.d.level = i)
	else:
		var ks := _kinds("net" if room else rules_for)
		if room: _row(g, "النوع", ks.map(func(i): return KINDS[i]), maxi(0, ks.find(int(Prefs.d.kind))), func(i): Prefs.d.kind = ks[i], false, room)
		_row(g, "المنافسين", range(8), Prefs.d.rivals, func(i): Prefs.d.rivals = i, false, room); _row(g, "مستواهم", LEVELS, Prefs.d.level, func(i): Prefs.d.level = i, false, room)
		if room or int(Prefs.d.kind) == 3: _row(g, "شرطة المطاردة", POLICE, Prefs.d.police, func(i): Prefs.d.police = i, false, room)
	_live_rules(g, room)
	if room: _row(g, "الصوت", Talk.RULES, Prefs.d.talk_rule, func(i): Prefs.d.talk_rule = i; net.talk.tell(), false, true)
	if mate: _yes(g, "راكب كمبيوتر بيرمي معاك", "mate", ["أيوه", "لأ"], func(): _preview(club.profile.id if job else ""))
	tight = false
func _live_rules(g: Node, room := false, now := Callable()) -> void:   # what can also be changed while driving: then `now` tells the race
	var tell := func(k: String, to: Variant) -> void: if now.is_valid(): now.call(k, to)
	_row(g, "الزحمة", CROWDS, clampi(Prefs.d.traffic, 0, 3), func(i): Prefs.d.traffic = i; tell.call("traffic", Prefs.CROWD[i]), now.is_valid(), room)
	if now.is_valid(): _row(g, "السواقة", WAYS, Prefs.d.handling, func(i): Prefs.d.handling = i; tell.call("easy", i == 0); tell.call("damage", Prefs.breaks()))
	var sky := func(i: int) -> void:
		Prefs.d.sky = i
		if now.is_valid(): now.call("sky", i)
		else: Weather.apply(world, i); _shine()
	_row(g, "الجو", SKIES, Prefs.d.sky, sky, false, room)
	if room or now.is_valid() or Prefs.d.handling == 1: _yes(g, "التكسير (واقعية بس)" if room else "تكسير العربيات" if not now.is_valid() else "تكسير العربيات (في الواقعية بس)", "damage", ["شغال", "مقفول"], func(): tell.call("damage", Prefs.breaks()))
	_yes(g, "رادارات السرعة", "radar", ["شغالة", "مقفولة"], func(): tell.call("radar", Prefs.d.radar))
	_yes(g, "رمي الحاجات", "throws", ["شغال", "مقفول"], func(): tell.call("throws", Prefs.d.throws)); _row(g, "العربية اللي تتخبط", BUMPS, Prefs.d.bump, func(i): Prefs.d.bump = i; tell.call("bump", i), false, room)
func _pause_rules() -> void:   # the same rules in the middle of the game
	_page(0.45); page_name = ""; var v := _mid(960); _text(v, "ظبّط السباق", 40, PALE, true, true); tight = true; v.add_theme_constant_override("separation", int(7 * _k())); _live_rules(v, false, func(k: String, to: Variant): race.rule(k, to)); tight = false
	_sign(v, "كمّل", func(): Prefs.save(); _resume(), false, 78); _sign(v, "غيّر الباقي وابدأ من جديد", _other_rules, false, 78)
func _other_rules() -> void:
	Prefs.save(); var to: String = "career" if race.cfg.get("career", false) else "roam" if race.cfg.get("roam", false) else race.cfg.mode
	if to in ["career", "roam"]: _end_race(); await club.home()
	else: await _quit_race()
	_ready_to(to)
const POLICE := ["حسب المستوى", "1", "2", "3", "4"]
const KINDS := ["سباق", "بطولة 3", "بطولة 5", "مطاردة", "ميكروباص", "الصيد"]
func _kinds(mode: String) -> Array: return [0, 1, 2, 3, 4, 5] if mode == "solo" else [0, 1, 2, 3, 5] if mode == "net" else [0, 1, 2, 3]   # which of them each game has
const SKIES: Array = Weather.NAMES + ["متغير"]
const BUMPS := ["واقعي", "تهدّي 5 ثواني", "ولا كأن حاجة"]   # Npc.mild
const LEVELS := ["سهل", "متوسط", "صعب"]
const CROWDS := ["خفيفة", "عادية", "ساعة ذروة", "فاضي"]
func _rules_said() -> Array:   # the host's rules in words, for the guests
	var d := Prefs.d; return [["الطريق", world.STAGES[clampi(d.stage, 0, world.STAGES.size() - 1)].name], ["النوع", KINDS[d.kind] if d.kind in _kinds("net") else KINDS[0]], ["المنافسين", str(d.rivals)], ["مستواهم", LEVELS[d.level]], ["الزحمة", CROWDS[d.traffic]], ["الجو", SKIES[clampi(d.sky, 0, SKIES.size() - 1)]], ["التكسير", "شغال" if Prefs.breaks() else "مقفول"], ["الرادارات", "شغالة" if d.radar else "مقفولة"], ["رمي الحاجات", "شغال" if d.throws else "مقفول"], ["اللي تتخبط", BUMPS[clampi(d.bump, 0, 2)]], ["الصوت", Talk.RULES[clampi(d.talk_rule, 0, 2)]]] + ([["عدد الشرطة", POLICE[clampi(d.police, 0, 4)]]] if d.kind == 3 else [])
# ---------- garage ----------
class Bar extends Control:
	var a := 0.0:
		set(value):
			a = value
			set_process(true)
	var b := 0.0:
		set(value):
			b = value
			queue_redraw()
	var shown := 0.0
	func _process(d: float) -> void:
		shown = lerpf(shown, a, 1.0 - exp(-d * 10))
		if absf(shown - a) < 0.0001:
			shown = a
			set_process(false)
		queue_redraw()
	func _draw() -> void:   # fills from the right; the difference to the car you have is green or red
		var W := size.x; var y := size.y * 0.36; var h := size.y * 0.28; draw_rect(Rect2(0, y, W, h), Color(1, 1, 1, 0.13)); var lo := minf(shown, b); var hi := maxf(shown, b); draw_rect(Rect2(W * (1 - lo), y, W * lo, h), PALE); draw_rect(Rect2(W * (1 - hi), y, W * (hi - lo), h), Color("35c46a") if shown > b else Color("d3202a"))
func _paints(v: Node, at: int, pick: Callable) -> void:   # the row of colours
	var cr := PanelContainer.new(); v.add_child(cr); cr.focus_mode = Control.FOCUS_ALL; var ch := HBoxContainer.new(); ch.add_theme_constant_override("separation", int(6 * _k())); cr.add_child(ch); var cl := _text(ch, "اللون", 27); var sw := []; var now := [at]
	var tint := func() -> void:
		cr.add_theme_stylebox_override("panel", _flat(YELLOW if cr.has_focus() else Color(1, 1, 1, 0), 8, 0, PALE, 16, 5)); cl.add_theme_color_override("font_color", INK if cr.has_focus() else PALE)
		for i in sw.size(): sw[i].add_theme_stylebox_override("normal", _flat(Garage.PAINTS[i].linear_to_srgb(), 7, 4, (INK if cr.has_focus() else YELLOW) if i == now[0] else Color(1, 1, 1, 0.22), 4, 4))
	var dye := func(i: int) -> void: now[0] = posmod(i, Garage.PAINTS.size()); _click(); pick.call(now[0]); tint.call()
	for i in Garage.PAINTS.size(): var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(34, 34) * _k(); b.pressed.connect(func(): cr.grab_focus(); dye.call(i)); ch.add_child(b); sw.append(b)
	cr.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_left", true): dye.call(now[0] + 1); cr.accept_event()
		elif e.is_action_pressed("ui_right", true): dye.call(now[0] - 1); cr.accept_event())
	cr.focus_entered.connect(tint); cr.focus_exited.connect(tint); tint.call()
func _mods(id: String, back: Callable) -> void:   # shine, rims, height, drawing, horn, own number plate: tried on for free, kept only when paid
	_page(0.0, "mods"); var home := func() -> void: Prefs.trim_trying = null; Prefs.coat_trying = -1; Prefs.save(); net.update(); _garage(back)
	_head("تعديل العربية", home); _preview(id, true); var v := _box(64, 134, 890); _text(v, Garage.SPECS[id].title, 32, PALE, false, true); var pk := "paint" if who == 0 else "paint2"; var t: Dictionary = Garage.trim(Prefs.d.trims.get(id, {})); t.plate = ""; var C: GDScript = club.Custom; var coat := [int(Prefs.d[pk])]; var sure := [false]; var pay := [null]
	var bill := func() -> Array:   # [[whose, part]...] still to pay
		var o := []; var mine := Wallet.parts(id)
		for k in ["matt", "rim", "low", "art", "horn"]: var q := "s_%s%d" % [k, t[k]]; if t[k] and not mine.has(q): o.append([id, q])
		var c := "s_paint%d" % coat[0]
		if not Wallet.parts("*").has(c): o.append(["*", c])
		return o
	var sum := func() -> int:
		var n := 0
		for q in bill.call(): n += maxi(C.cost(q[1].rstrip("0123456789"), 1, id, false), 0)
		return n
	var tell := func() -> void:
		sure[0] = false; var n: int = sum.call(); pay[0].text = "حفظ" if n == 0 else "اشتري وركّب  •  %s كوينز" % _n(n) if n <= Wallet.coins else "ناقصك %s كوينز" % _n(n - Wallet.coins); pay[0].disabled = n > Wallet.coins
	_btn(v, "ورشة أكتوبر  •  بودي كيت وأداء وصوت", func(): club.open_workshop(id, false, func(): _mods(id, back)), true)
	for q in [["اللمعة", "matt", ["لامع", "مط"]], ["الجنوط", "rim", Garage.RIM_NAMES], ["الارتفاع", "low", ["الأصلي", "واطي", "عالي"]], ["الرسمة", "art", Garage.ART_NAMES], ["الكلاكس", "horn", Garage.HORN_NAMES]]:
		_row(v, q[0], q[2], t[q[1]], func(i):
			t[q[1]] = i; t.kit.erase({"matt": "finish", "art": "wrap"}.get(q[1], q[1])); Prefs.trim_trying = t.duplicate(true); _preview(id, true); tell.call()   # the newest choice counts, here or in the workshop
			if q[1] == "horn": _once(Garage.HORNS[i]))
	_paints(v, coat[0], func(i): coat[0] = i; t.kit.erase("paint"); Prefs.trim_trying = t.duplicate(true); Prefs.coat_trying = i; _preview(id, true); tell.call())
	pay[0] = _go_btn(v, "", func():
		var list: Array = bill.call(); var n: int = sum.call()
		if n > Wallet.coins: return
		if n > 0 and not sure[0]: sure[0] = true; pay[0].text = "متأكد؟ دوس تاني  •  %s كوينز" % _n(n); return
		for who_ in [id, "*"]: var part := list.filter(func(q): return q[0] == who_).map(func(q): return q[1]); if part.size(): Wallet.buy_parts(who_, part, id)
		Prefs.d.trims[id] = t.duplicate(true); Prefs.d[pk] = coat[0]; Prefs.trim_trying = null; Prefs.coat_trying = -1; Prefs.save(); net.update(); _mods(id, back))
	_btn(v, "النمرة: " + (Prefs.d.plate if Prefs.d.plate != "" else "عادية"), func(): _plate(id, back))
	tell.call(); _coins(); _hints([["← →", "غيّر"], ["↑ ↓", "اختار"], ["Esc", "رجوع"]])
func _plate(id: String, back: Callable) -> void:   # the player's own number: up to three letters and four digits; rare ones cost more
	_page(0.0, "plate"); var home := func() -> void: Prefs.trying = ""; Prefs.save(); net.update(); _mods(id, back)
	_head("النمرة", home); _preview(id, true); var v := _box(64, 150, 760); v.add_theme_constant_override("separation", int(12 * _k())); _text(v, "اكتب لحد ٣ حروف و٤ أرقام. كل ما النمرة تقصر أو تتكرر أرقامها تغلى", 24, SOFT)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", int(16 * _k())); v.add_child(h); var ed := []
	for i in 2:
		var e := LineEdit.new(); e.placeholder_text = ["حروف", "أرقام"][i]; e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.max_length = 6; e.custom_minimum_size = Vector2(0, 96) * _k(); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_theme_font_override("font", heavy); e.add_theme_font_size_override("font_size", int(50 * _k())); e.add_theme_color_override("font_color", INK); e.add_theme_color_override("caret_color", INK); e.add_theme_color_override("font_placeholder_color", Color(0, 0, 0, 0.35)); e.add_theme_stylebox_override("normal", _flat(PALE, 8, 0, PALE, 12)); e.add_theme_stylebox_override("focus", _flat(Color(0, 0, 0, 0), 8, 5, YELLOW, 12))
		if i == 1: e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		h.add_child(e); ed.append(e)
	var say := _text(v, "", 30, YELLOW, true, true); var go := _go_btn(v, "", func(): pass); var now := [""]; var ask := [""]
	var show_ := func() -> void:
		now[0] = Garage.plate(ed[0].text + ed[1].text); Prefs.trying = now[0]; ask[0] = ""; var p := Garage.plate_price(now[0]); var mine: bool = Prefs.d.plates.has(now[0])
		if show_car: Car.tag(show_car, now[0] if now[0] != "" else Prefs.d.plate)
		say.text = "ناقص حروف أو أرقام" if now[0] == "" else "نمرتك" if mine else "نمرة %s: %s كوينز" % [Garage.plate_rank(p), _n(p)]; go.text = "ركّبها" if mine or now[0] == "" else "اشتريها"; go.disabled = now[0] == ""
	for i in 2:
		ed[i].text_changed.connect(func(x: String):
			var c: String = Garage.letters(x) if i == 0 else Garage.digits(x)
			if c != x: ed[i].text = c; ed[i].caret_column = c.length()
			show_.call())
		ed[i].text_submitted.connect(func(_t): (ed[1] if i == 0 else go).grab_focus())
	go.pressed.connect(func():
		var n: String = now[0]; var p := Garage.plate_price(n)
		if n == "": return
		if not Prefs.d.plates.has(n):
			if Wallet.coins < p: say.text = "محتاج %s كوينز كمان. اكسب سباقات وغرّز أكتر" % _n(p - Wallet.coins); return
			if ask[0] != n: ask[0] = n; go.text = "دوس تاني عشان تأكد: %s كوينز" % _n(p); return
			Prefs.d.plates.append(n); Prefs.d.plate = n; Wallet.spend("plate:" + n, p)
		Prefs.d.plate = n; Prefs.trying = ""; Prefs.save(); net.update(); _plate(id, back))
	var own := HFlowContainer.new(); own.layout_direction = Control.LAYOUT_DIRECTION_RTL; own.add_theme_constant_override("h_separation", int(10 * _k())); own.add_theme_constant_override("v_separation", int(10 * _k())); v.add_child(own)
	for n: String in [""] + Prefs.d.plates.slice(-9):
		var b := Button.new(); b.text = n if n != "" else "النمرة العادية"; b.add_theme_font_size_override("font_size", int(26 * _k())); b.focus_entered.connect(_tick); b.pressed.connect(func(): _click(); Prefs.trying = ""; Prefs.d.plate = n; Prefs.save(); net.update(); _plate(id, back)); own.add_child(b)
		if n == Prefs.d.plate: b.add_theme_stylebox_override("normal", _flat(PALE)); b.add_theme_color_override("font_color", INK)
	if Prefs.d.plate != "": ed[0].text = Garage.letters(Prefs.d.plate); ed[1].text = Garage.digits(Prefs.d.plate)
	show_.call(); _coins()
	if not Prefs.phone_like(): ed[0].grab_focus.call_deferred()
	_hints([["Tab", "الخانة اللي بعدها"], ["Enter", "تمام"], ["Esc", "رجوع"]])
func _once(n: String) -> void:
	var p := AudioStreamPlayer.new(); p.stream = Voice.sound(n); p.volume_db = -7; add_child(p); p.finished.connect(p.queue_free); p.play()
var other_model := Callable()   # the garage: the next model of the car on show
func _deal(id: String) -> String:   # what a car that is not the player's costs, and why
	var due := Wallet.due(id); var b := Wallet.best(id); var short := "" if Wallet.coins >= due else "، ناقصك %s" % _n(due - Wallet.coins)
	if b == "": return "سعرها %s كوينز%s" % [_n(due), short]
	return "عندك %s" % Wallet.kind(id)[1][b] + ("، تدفع الفرق بس: %s كوينز%s" % [_n(due), short] if due else " وهو أغلى، فمفيش فرق تدفعه")
func _garage(back: Callable) -> void:
	_page(0.0, "garage"); var kinds := Wallet.kinds(); var key := "car" if who == 0 else "car2"; var pk := "paint" if who == 0 else "paint2"; var mine: String = Prefs.d[key]; var view := [mine]; var ask := [""]
	var leave := func() -> void: _preview(); back.call()
	_head("الجراج" if who == 0 else "جراج لاعب 2", leave); _preview(); var v := _box(64, 143, 660); var title := _text(v, "", 34, PALE, false, true); var sub := _text(v, "", 22, SOFT); var fact := _text(v, "", 22, YELLOW, false, true); var bars := []; var nums := []
	for t in ["السرعة", "التسارع", "الثبات", "الفرامل"]:
		var h := HBoxContainer.new(); h.custom_minimum_size.y = 42 * _k(); v.add_child(h); _text(h, t, 24); var b := Bar.new(); b.custom_minimum_size = Vector2(290, 42) * _k(); h.add_child(b); bars.append(b); var n := _text(h, "", 24, PALE, true); n.custom_minimum_size.x = 60 * _k(); n.size_flags_horizontal = Control.SIZE_SHRINK_END; n.text_direction = Control.TEXT_DIRECTION_LTR; nums.append(n)
	var tell := func() -> void:
		var id: String = view[0]; title.text = Garage.SPECS[id].title; sub.text = "دي عربيتك" if id == Prefs.d[key] else "بتاعتك" if Wallet.has(id) else _deal(id); var a := Garage.powers(id); var b := Garage.powers(Prefs.d[key]); var s: Dictionary = Garage.SPECS[id]; var f := Bench.stock(id); fact.text = "%d حصان   •   عزم %d   •   آخرها %d   •   ٠ لـ ١٠٠ في %.1f ث" % [s.hp, s.torque, roundi(f.top), f.zero]
		for i in 4: bars[i].a = a[i]; bars[i].b = b[i]; var g := roundi((a[i] - b[i]) * 100); nums[i].text = "" if g == 0 else "%+d" % g; nums[i].add_theme_color_override("font_color", Color("5fe08c") if g > 0 else Color("ff7a7a"))
	var jobs := HBoxContainer.new(); jobs.layout_direction = Control.LAYOUT_DIRECTION_RTL; jobs.add_theme_constant_override("separation", int(10 * _k())); v.add_child(jobs); var no := "اشتريها الأول وبعدين عدّل فيها"
	_btn(jobs, "الورشة", func(): club.open_workshop(view[0], false, func(): _garage(back)) if Wallet.has(view[0]) else sub.set_text(no)); _btn(jobs, "الشكل والنمرة", func(): _mods(view[0], back) if Wallet.has(view[0]) else sub.set_text(no))
	if who == 0: _btn(jobs, "افتح الأبواب", func(): club.open_car(view[0], _garage.bind(back)) if club.opens().has(view[0]) else sub.set_text("دي أبوابها مش بتفتح. على الموبايل بتفتح في الـ Evo IX بس" if Prefs.phone_like() else "العربية دي أبوابها لسه مش بتفتح"))
	if who == 0:
		var names := {"hoodie": "أبو كنيش", "sport": "كابتن", "tee": "روك", "white": "الحاج", "hijab": "الأبلة"}; var words := Person.LOOKS.map(func(x): return names[x])
		for q in [["السواق", "look"], ["الراكب", "mate_look"]]: _row(v, q[0], words, Person.LOOKS.find(Prefs.d[q[1]]), func(i): Prefs.d[q[1]] = Person.LOOKS[i]; _preview(view[0]); net.update(), false, true)
	# the row of cars: a drag moves it, a tap shows a car, the yellow button takes it
	var sc := ScrollContainer.new(); sc.layout_direction = Control.LAYOUT_DIRECTION_RTL; sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; sc.scroll_deadzone = int(14 * _k()); _put(sc, 64, 800, _wide() - 128, 190); var row := HBoxContainer.new(); row.layout_direction = Control.LAYOUT_DIRECTION_RTL; row.mouse_filter = Control.MOUSE_FILTER_PASS; sc.add_child(row)
	# one card for each kind of car. `shown` = which of its models the card stands for: the one being driven, else the dearest of the player's, else the cheapest
	var glass := Prefs.phone_like(); var cards := {}; var parts_ := {}; var shown := {}; var get_ := Button.new(); get_.focus_mode = Control.FOCUS_NONE
	var head := func(id: String) -> String: return Wallet.models(id)[0]
	for q: Array in kinds: shown[q[0]] = mine if q.has(mine) else Wallet.best(q[0]) if Wallet.best(q[0]) != "" else q[0]
	var chips := HBoxContainer.new(); chips.layout_direction = Control.LAYOUT_DIRECTION_RTL; chips.add_theme_constant_override("separation", int(8 * _k())); _put(chips, -64, 592, 460, 84)
	var paint_card := func(h: String) -> void:
		var id: String = shown[h]; var on: bool = id == view[0]; var p: Dictionary = parts_[h]; var due := Wallet.due(id)
		cards[h].add_theme_stylebox_override("normal", _flat(YELLOW if on else Color(0.30, 0.34, 0.41, 0.94), 10, 4, INK if on else PALE if id == Prefs.d[key] else Color(1, 1, 1, 0.10), 6, 4)); p.name.add_theme_color_override("font_color", INK if on else PALE)
		p.im.texture = load("res://assets/ui/cars/%s.webp" % id); p.im.modulate = Color.WHITE if Wallet.has(id) else Color(0.62, 0.65, 0.70); p.tag.visible = not Wallet.has(id) and due > 0; p.tag.text = _n(due)
		p.tag.add_theme_stylebox_override("normal", _flat(YELLOW if Wallet.coins >= due else PALE.darkened(0.2), 6, 0, PALE, 8, 0))
	var word := func() -> void:   # what the yellow button does with the car on show
		var id: String = view[0]; var due := Wallet.due(id); var can: bool = Wallet.has(id) or Wallet.coins >= due; var pay := "ادفع الفرق %s" if Wallet.best(id) != "" else "اشتري بـ %s"
		get_.text = "سوق دي" if id == Prefs.d[key] else "خدها" if Wallet.has(id) or due == 0 else ("متأكد؟ " if ask[0] == id else "") + pay % _n(due) if can else "ناقصك %s" % _n(due - Wallet.coins); get_.modulate.a = 1.0 if can else 0.6
	var sell_ := Button.new(); sell_.focus_mode = Control.FOCUS_NONE; var sure := [""]
	var worth := func() -> void:   # the small button beside the yellow one
		var id: String = view[0]; sell_.visible = Wallet.sells(id); sell_.text = "متأكد؟\n+%s" % _n(Wallet.offer(id)) if sure[0] == id else "بيعها\n+%s" % _n(Wallet.offer(id))
	var pick := [Callable()]   # shows a car; the models' buttons, made below, use it too
	var models := func() -> void:   # the models of the kind on show, over the yellow button
		for c in chips.get_children(): chips.remove_child(c); c.queue_free()
		var all := Wallet.models(view[0]); chips.visible = all.size() > 1
		if all.size() < 2: return
		for id: String in all:
			var on: bool = id == view[0]; var due := Wallet.due(id); var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 84 * _k(); b.clip_text = true
			b.text = "%s\n%s" % [Wallet.kind(id)[1][id], "بتاعتك" if Wallet.has(id) else "من غير فرق" if due == 0 else ("\u200e+%s" if Wallet.best(id) != "" else "%s") % _n(due)]; b.set_meta("car", id); b.text_direction = Control.TEXT_DIRECTION_RTL
			b.add_theme_font_override("font", heavy); b.add_theme_font_size_override("font_size", int(23 * _k())); b.add_theme_constant_override("line_spacing", 0)
			for q in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(q, _flat(PALE if on else Color(0.063, 0.114, 0.176, 0.88 if q == "normal" else 1.0), 10, 3, INK if on else Color(1, 1, 1, 0.30) if q == "normal" else YELLOW, 6, 2))
			for q in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(q, INK if on else PALE)
			b.pressed.connect(func(): pick[0].call(id, true)); chips.add_child(b)
	var show_it := func(id: String, slide: bool) -> void:
		if not is_instance_valid(sc): return
		var old: String = view[0]; var h: String = head.call(id); view[0] = id; shown[h] = id; ask[0] = ""; sure[0] = ""; paint_card.call(head.call(old)); paint_card.call(h); tell.call(); word.call(); worth.call(); models.call()
		if old != id: _tick(); _preview(id)
		var c: Control = cards[h]; var to := clampf(c.position.x + c.size.x * 0.5 - sc.size.x * 0.5, 0.0, maxf(0.0, row.size.x - sc.size.x))   # into the middle of the row
		if slide: create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(sc, "scroll_horizontal", int(to), 0.25)
		else: sc.scroll_horizontal = int(to)
	pick[0] = show_it
	other_model = func(n: int) -> void:   # Tab, or a shoulder button
		var all := Wallet.models(view[0])
		if all.size() > 1: show_it.call(all[posmod(all.find(view[0]) + n, all.size())], true)
	var take := func() -> void:
		var id: String = view[0]; var due := Wallet.due(id); _click()
		if not Wallet.has(id):
			if Wallet.coins < due: sub.text = "محتاج %s كوينز كمان. اكسب سباقات وغرّز أكتر" % _n(due - Wallet.coins); return
			if due > 0 and ask[0] != id: ask[0] = id; sub.text = ("تدفع الفرق %s كوينز؟ دوس تاني عشان تأكد" if Wallet.best(id) != "" else "تشتريها بـ %s كوينز؟ دوس تاني عشان تأكد") % _n(due); word.call(); return
			Wallet.buy(id)
		Prefs.d[key] = id; Prefs.save(); net.update(); leave.call()
	sell_.pressed.connect(func():
		var id: String = view[0]; _click()
		if sure[0] != id: sure[0] = id; ask[0] = ""; sub.text = "تبيعها بـ %s كوينز؟ هتخسر 20%% من تمنها. دوس تاني عشان تأكد" % _n(Wallet.offer(id)); word.call(); worth.call(); return
		Wallet.sell(id); Prefs.save(); net.update(); _garage(back))
	var step := func(n: int) -> void:
		var h: String = kinds[clampi(kinds.map(func(q): return q[0]).find(head.call(view[0])) + n, 0, kinds.size() - 1)][0]
		if glass: show_it.call(shown[h], true)
		else: cards[h].grab_focus()
	for q: Array in kinds:
		var h: String = q[0]; var b := Button.new(); b.custom_minimum_size = Vector2(244, 178) * _k(); b.clip_contents = true; b.mouse_filter = Control.MOUSE_FILTER_PASS; b.focus_mode = Control.FOCUS_NONE if glass else Control.FOCUS_ALL; cards[h] = b; b.add_theme_stylebox_override("hover", _flat(Color(0.42, 0.47, 0.55, 0.95), 10, 4, PALE, 6, 4)); b.add_theme_stylebox_override("focus", _flat(YELLOW, 10, 4, INK, 6, 4)); row.add_child(b)
		var im := TextureRect.new(); im.layout_direction = Control.LAYOUT_DIRECTION_LTR; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(im); im.position = Vector2(6, 4) * _k(); im.size = Vector2(232, 130) * _k()
		var l := _text(b, (Garage.SPECS[h].title if q.size() == 1 else Wallet.kind(h)[0] as String).replace("ميتسوبيشي ", "").replace("بي إم دبليو", "بي إم"), 21, PALE, true); l.position = Vector2(4, 134) * _k(); l.size = Vector2(236, 38) * _k(); l.clip_text = true; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_entered.connect(func(): show_it.call(shown[h], true)); b.pressed.connect(func(): if glass: show_it.call(shown[h], true))   # the mouse only looks; Enter and A take
		b.gui_input.connect(func(e: InputEvent): if not glass and e.is_action_pressed("ui_accept"): b.accept_event(); take.call())   # as it goes down: a button speaks when the key comes up, and then nothing is pressed any more
		var pl := _text(b, "", 22, INK, true, true); pl.position = Vector2(8, 8) * _k(); pl.size = Vector2(96, 34) * _k(); pl.mouse_filter = Control.MOUSE_FILTER_IGNORE; pl.text_direction = Control.TEXT_DIRECTION_LTR
		if q.size() > 1: var many := _text(b, "موديلين" if q.size() == 2 else "%d موديلات" % q.size(), 19, PALE, true, true); many.add_theme_stylebox_override("normal", _flat(Color(0.063, 0.114, 0.176, 0.85), 6, 0, PALE, 8, 0)); many.position = Vector2(128, 8) * _k(); many.size = Vector2(108, 34) * _k(); many.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parts_[h] = {"im": im, "name": l, "tag": pl}; paint_card.call(h)
	# the car itself: a swipe over it goes to the next one, the arrows too
	var pad := Control.new(); _put(pad, -1, 130, _wide() - 64 - 660 - 20, 650); page.move_child(pad, 1); var from := [-1.0]
	pad.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: from[0] = e.position.x
			elif from[0] >= 0.0:
				var way: float = e.position.x - from[0]; from[0] = -1.0
				if absf(way) > 70 * _k(): step.call(1 if way > 0 else -1))   # the row runs from right to left: what comes next waits on the left
	for q in [["‹", 1, -40.0], ["›", -1, -(_wide() - 64 - 790 - 16 - 96)]]:
		var a := Button.new(); a.text = q[0]; a.focus_mode = Control.FOCUS_NONE; a.add_theme_font_override("font", heavy); a.add_theme_font_size_override("font_size", int(72 * _k())); a.add_theme_stylebox_override("normal", _flat(Color(0.063, 0.114, 0.176, 0.80), 12, 2, Color(1, 1, 1, 0.25), 8, 0)); a.pressed.connect(func(): step.call(q[1])); _put(a, q[2], 400, 96, 130)
	get_.add_theme_font_override("font", heavy); get_.add_theme_font_size_override("font_size", int(34 * _k())); for q in ["normal", "hover", "pressed"]: get_.add_theme_stylebox_override(q, _flat(YELLOW if q == "normal" else YELLOW.lightened(0.25), 10, 0, INK, 20, 6))
	for q in ["font_color", "font_hover_color", "font_pressed_color"]: get_.add_theme_color_override(q, INK)
	get_.pressed.connect(take); _put(get_, -64, 694, 460, 88)
	sell_.add_theme_font_override("font", heavy); sell_.add_theme_font_size_override("font_size", int(23 * _k())); sell_.add_theme_constant_override("line_spacing", 0); sell_.text_direction = Control.TEXT_DIRECTION_RTL
	for q in ["normal", "hover", "pressed"]: sell_.add_theme_stylebox_override(q, _flat(Color(0.063, 0.114, 0.176, 0.90 if q == "normal" else 1.0), 10, 3, Color(1, 1, 1, 0.30) if q == "normal" else YELLOW, 8, 2))
	_put(sell_, -536, 694, 150, 88)
	_coins(); tell.call(); word.call(); worth.call(); models.call(); _hints([["← →", "عربية تانية"], ["Tab", "موديل تاني"], ["Enter", "خدها"], ["↑", "التعديل واللبس"], ["Esc", "رجوع"]])
	await get_tree().process_frame; await get_tree().process_frame   # the row knows its width now
	if not is_instance_valid(sc) or not sc.is_inside_tree(): return
	show_it.call(view[0], false)
	if not glass: cards[head.call(view[0])].grab_focus()
# ---------- settings ----------
var redo := 0
func _again_set(row := "دقة", wait := 0.6) -> void:   # the picture has another size now: the page is laid out again, a moment after the last press
	redo += 1; var mine := redo; await get_tree().create_timer(wait).timeout
	if mine == redo and page and page_name == "set" and tab_now == 0:
		_settings(0); await get_tree().process_frame
		if page: for r in page.find_children("*", "PanelContainer", true, false): if r is Row and r.name_l.text.begins_with(row): r.grab_focus()
const TABS := [[3, "التحكم", "device-gamepad-2"], [1, "الصوت", "volume"], [0, "الصورة", "photo"], [2, "اللعب", "car"]]   # as they stand, from the right
func _tabs() -> Array: return TABS.filter(func(q): return not race or q[0] in [3, 1])   # in the middle of a race: what can change without building it again
func _next_tab(n: int) -> void: var t := _tabs().map(func(q): return q[0]); _settings(t[posmod(t.find(tab_now) + n, t.size())])
func _settings(tab := 3) -> void:
	_page(0.45, "set"); _leave_btn(func(): Prefs.save(); if race: _pause() else: _menu()); var ap := func() -> void: Prefs.apply(world, get_viewport())
	tab_now = tab; var many := _tabs()
	for i in many.size():
		var q: Array = many[i]; var b := Button.new(); var on: bool = q[0] == tab; b.text = q[1]; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", heavy); b.add_theme_font_size_override("font_size", int(30 * _k())); _pic(b, q[2], 46); b.pressed.connect(func(): _click(); _settings(q[0])); _put(b, 64 + i * 246, 36, 232, 100)
		b.add_theme_stylebox_override("normal", _plate_(YELLOW if on else Signs.TOP, 18, 4, INK if on else PALE, 16, 4)); b.add_theme_stylebox_override("hover", _plate_(YELLOW if on else Signs.TOP.lightened(0.14), 18, 4, INK if on else YELLOW, 16, 4)); b.add_theme_stylebox_override("pressed", _plate_(YELLOW, 18, 4, INK, 16, 4))
		if on: for z in ["font_color", "font_hover_color", "icon_normal_color", "icon_hover_color"]: b.add_theme_color_override(z, INK)
	var v := _box(64, 160, _wide() - 128); (v.get_parent() as Control).custom_minimum_size.y = 820 * _k(); v.add_theme_constant_override("separation", int(10 * _k()))
	tight = tab == 0 and Prefs.maker() != 0
	if tab == 0:
		var note := [null]; var tell := func() -> void: note[0].text = Prefs.advice(Prefs.grade())
		_row(v, "مستوى الجرافيك", Prefs.LEVELS, Prefs.grade(), func(i): Prefs.set_grade(i); ap.call(); tell.call(), true); note[0] = _text(v, "", 21, SOFT); note[0].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; note[0].custom_minimum_size.y = 62 * _k(); tell.call(); var ups := Prefs.ups()
		if ups.size() > 1:   # first whose way, then only what belongs to it
			var who := Prefs.makers(); var now := Prefs.maker()
			_row(v, "تكبير الصورة", who.map(func(x): return {0: "تلقائي", 6: "DLSS (NVIDIA)", 2: "FSR (AMD)"}[x]), who.find(now), func(i): Prefs.d.up = 7 if who[i] == 2 and ups.has(7) else who[i]; ap.call(); _again_set("تكبير", 0.15))
			if now == 6: _row(v, "موديل الـDLSS", ["4.5 أوضح", "4 أسرع"], Prefs.d.dmodel, func(i): Prefs.d.dmodel = i; ap.call())
			if now == 2 and ups.has(7): _row(v, "إصدار الـFSR", ["FSR 3", "FSR 2"], 0 if Prefs.d.up == 7 else 1, func(i): Prefs.d.up = [7, 2][i]; ap.call())
			if now: var names := Prefs.MODES.duplicate(); names[1] = "DLAA" if now == 6 else "Native"; _row(v, "وضع الـ" + ("DLSS" if now == 6 else "FSR"), names, Prefs.d.dmode, func(i): Prefs.d.dmode = i; ap.call(); _again_set("وضع"))
			if Prefs.can_make_frames(get_viewport()): _yes(v, "توليد الإطارات، من " + ("NVIDIA" if now != 2 and Prefs.nv_frames() else "AMD"), "frames", ["شغال", "مقفول"], ap)
		if ups.size() > 1: _yes(v, "إضاءة شاملة، تقيلة", "gi", ["أيوه", "لأ"], ap)
		if Prefs.phone_like(): _row(v, "دقة اللعبة", Prefs.SHARP, Prefs.d.sharp, func(i): Prefs.d.sharp = i; ap.call(); _again_set())
		if not Prefs.fixed(): _yes(v, "ثبّت على 60 إطار، يقلل الدقة وقت الزحمة", "steady")   # a mode the player fixed is left alone
		if not Prefs.phone_like(): _yes(v, "ملء الشاشة", "full", ["أيوه", "لأ"], func(): ap.call(); _again_set()); _row(v, "دقة اللعبة (Resolution)", Prefs.sizes().map(Prefs.size_name), maxi(0, Prefs.sizes().find(int(Prefs.d.res))), func(i): Prefs.d.res = Prefs.sizes()[i]; ap.call(); _again_set(), false, true); _yes(v, "تثبيت الإطارات (VSync)", "vsync", ["أيوه", "لأ"], ap)
		_yes(v, "اعرض عدد الإطارات", "fps")
		if not Prefs.phone_like() and (Light.weak_card() or Prefs.d.drawing or Light.on()): _row(v, "نظام الرسم، بيتغير لما تفتح اللعبة تاني", ["تلقائي", "خفيف", "كامل"], Prefs.d.drawing, func(i): Prefs.d.drawing = i; Prefs.save(); DirAccess.remove_absolute(Light.TRY))
	elif tab == 1:
		var ten := range(11).map(func(x): return "%d%%" % (x * 10))
		v.add_theme_constant_override("separation", int(24 * _k())); _row(v, "الصوت", ten, roundi(Prefs.d.volume * 10), func(i): Prefs.d.volume = i / 10.0; Prefs.sound(), true); _row(v, "المزيكا", ten, roundi(Prefs.d.music * 10), func(i): Prefs.d.music = i / 10.0; Prefs.sound())
		_row(v, "كلام صحابك", ten, roundi(Prefs.d.talk_vol * 10), func(i): Prefs.d.talk_vol = i / 10.0); _row(v, "بتسمع مين في السباق", Talk.HEAR, Prefs.d.talk_hear, func(i): Prefs.d.talk_hear = i; net.talk.tell())
		var ears := AudioServer.get_input_device_list()
		if not Prefs.phone_like() and ears.size() > 1: _row(v, "المايك", Array(ears).map(func(x): return "بتاع الجهاز" if x == "Default" else x.left(26)), maxi(0, ears.find(Prefs.d.mic)), func(i): net.talk.device(ears[i]), false, true)
		var tip := HBoxContainer.new(); tip.add_theme_constant_override("separation", int(16 * _k())); v.add_child(tip); tip.add_child(Signs.ic("headphones", 42 * _k(), YELLOW)); _text(tip, "الأحسن تلبس سماعة، عشان صوت اللعبة ما يدخلش في المايك", 24, SOFT)
	elif tab == 2:
		var n := HBoxContainer.new(); v.add_child(n); _text(n, "  اسمك", 27); _name_field(n)
		_row(v, "الكاميرا", Prefs.VIEWS, Prefs.d.view, func(i): Prefs.d.view = i, true); _row(v, "التعليمات وإنت سايق", ["شغالة", "مقفولة"], Prefs.d.tips - 1 if Prefs.d.tips > 0 else 0, func(i): Prefs.d.tips = i + 1; Prefs.d.learned = []); _yes(v, "اسم المكان وإنت معدّي عليه", "names"); _row(v, "ابعت تقرير لو اللعبة قفلت لوحدها", ["أيوه", "لأ"], 0 if Prefs.d.reports == 1 else 1, func(i): Prefs.d.reports = i + 1)
	else: _controls(v)
	tight = false; _hints([["Tab", "الباب اللي بعده"]] + ([["← →", "غيّر"]] if tab < 3 else []) + [["Esc", "رجوع"]])
var tab_now := 0
func _touch_rows(v: Node, first := false) -> void:   # how a phone is steered
	var about := ["حط صباعك على الشاشة وحرّكه يمين وشمال", "سهم يمين وسهم شمال", "لف الدركسيون بصباعك، وبيرجع لوحده", "ميّل الموبايل يمين وشمال كأنه دركسيون"]; var l := [null]
	_row(v, "طريقة التحكم", Touch.WAYS, Prefs.d.touch_way, func(i): Prefs.d.touch_way = i; l[0].text = about[i], first); l[0] = _text(v, about[Prefs.d.touch_way], 22, SOFT)
	_yes(v, "بنزين لوحده", "touch_gas"); _row(v, "حساسية الدركسيون", Touch.FEELS, Prefs.d.touch_feel, func(i): Prefs.d.touch_feel = i); _row(v, "حجم الزراير", Touch.SIZES, Prefs.d.touch_size, func(i): Prefs.d.touch_size = i); _yes(v, "البنزين", "touch_flip", ["شمال", "يمين"])
var device := 0   # whose buttons are on show: the first is the keyboard, or the glass of a phone
func _controls(v: VBoxContainer) -> void:   # every button drawn where it is, with a sign for what it does
	var k := _k(); var glass := Prefs.phone_like(); var kinds := ["device-mobile", "device-gamepad-2"] if glass else ["keyboard", "device-gamepad-2", "mouse"]; device = clampi(device, 0, kinds.size() - 1); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", int(34 * k)); h.custom_minimum_size.y = 740 * k; v.add_child(h)
	var side := VBoxContainer.new(); side.add_theme_constant_override("separation", int(20 * k)); h.add_child(side); var bs := []
	for i in kinds.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(124, 124) * k; var on: bool = i == device; b.focus_mode = Control.FOCUS_ALL; side.add_child(b); bs.append(b); b.tooltip_text = ["الموبايل", "الدراع"][i] if glass else ["الكيبورد", "الدراع", "الراكب"][i]
		for q in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(q, _flat(YELLOW if on else Color(1, 1, 1, 0.24 if q == "hover" else 0.14), 22, 5 if q == "focus" else 0, PALE, 0, 0))
		var p := Signs.ic(kinds[i], 72 * k, INK if on else PALE); b.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); p.offset_left = 26 * k; p.offset_right = -26 * k; p.offset_top = 26 * k; p.offset_bottom = -26 * k
		var go := func() -> void: if device != i: _click(); device = i; _settings.call_deferred(3)
		b.pressed.connect(go); b.focus_entered.connect(go)
	if glass and device == 0:
		var rows := VBoxContainer.new(); rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rows.size_flags_stretch_ratio = 1.15; rows.alignment = BoxContainer.ALIGNMENT_CENTER; rows.add_theme_constant_override("separation", int(16 * k)); h.add_child(rows); _touch_rows(rows); h.add_child(_glass(k)); bs[0].grab_focus.call_deferred(); return
	var d: Control = Signs.Gamepad.new() if device == 1 else Signs.Rider.new() if device == 2 else Signs.Keys.new(); d.font = heavy; d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if device == 0: d.does["B"] = ["microphone", "المايك", Signs.VOICE]; d.does["Y"] = ["volume", "بسمع مين", Signs.VOICE]
	h.add_child(d); bs[device].grab_focus.call_deferred()
func _glass(k: float) -> Control:   # a small phone that shows the buttons as they will stand
	var c := AspectRatioContainer.new(); c.ratio = 2.0; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var p := PanelContainer.new(); var edge := _flat(Color("10151d"), 26, 7, Color("9aa6b8"), 0, 0); p.add_theme_stylebox_override("panel", edge); c.add_child(p); var inner := Control.new(); inner.clip_contents = true; p.add_child(inner)
	var sky := TextureRect.new(); sky.texture = load("res://assets/ui/menu/real_s.webp"); var part := AtlasTexture.new(); part.atlas = sky.texture; part.region = Rect2(Vector2.ZERO, sky.texture.get_size() / 4.0); sky.texture = part; sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; sky.modulate = Color(0.62, 0.66, 0.74); inner.add_child(sky); sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); sky.offset_left = 7 * k; sky.offset_top = 7 * k; sky.offset_right = -7 * k; sky.offset_bottom = -7 * k
	var t := Touch.new(); t.show_only = true; inner.add_child(t); return c
func _keys() -> void: device = 0; _settings(3)
func _name_field(h: Node) -> void:
	var e := LineEdit.new(); e.text = Prefs.d.name; e.max_length = 16; e.custom_minimum_size.x = 320 * _k(); h.add_child(e); e.text_submitted.connect(func(_t): e.release_focus())
	var had := [Prefs.d.name]; e.text_changed.connect(func(x): if x.strip_edges() != "": Prefs.d.name = x.strip_edges())   # kept as it is written: a click on another page never gives the focus back
	var keep := func() -> void: if had[0] != Prefs.d.name: had[0] = Prefs.d.name; Prefs.save(); net.update()
	e.focus_exited.connect(keep); e.tree_exiting.connect(keep)
# ---------- room ----------
func _leave_room() -> void: net.stop(); lobby = false; _friends()
func _lobby() -> void:
	if Gather.called(self): Gather.lobby(self); return
	var had := get_viewport().gui_get_focus_owner(); var keep: String = had.get_meta("id", "") if had and page_name == "lobby" else ""; rules_for = ""; _page(0.45, "lobby"); _preview()
	if not net.on: _join_page(); return
	var left := _wide() - 128 - 600; _head("بنوصّل..." if net.people.is_empty() else "أوضة " + net.people.get(1, {"name": "..."}).name, _leave_room); var focus := {}
	var mark := func(b: Control, id: String) -> void: b.set_meta("id", id); focus[id] = b
	var mic := Button.new(); mic.focus_mode = Control.FOCUS_NONE; mic.pressed.connect(net.talk.toggle); _put(mic, -270, 44, 250, 76); mic.add_child(Mic.new(net.talk, mic, Prefs.phone_like()))
	# right: the code to send, and our own car
	var c := _box(64, 140, 560, true)
	if net.host:
		if net.code != "":
			var p := PanelContainer.new(); var pb := _flat(Color("f3f3ee"), 14, 5, INK, 6, 6); p.add_theme_stylebox_override("panel", pb); c.add_child(p); var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 0); p.add_child(pv); var top := PanelContainer.new(); top.add_theme_stylebox_override("panel", _flat(Color("2f6fc4"), 6, 0, PALE, 20, 0)); pv.add_child(top); var th := HBoxContainer.new(); top.add_child(th)
			_text(th, "مصر", 25, PALE, false, true); _text(th, "EGYPT", 25, PALE, false, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; var cd := _text(pv, " ".join(net.code.split("")), 74 if net.code.length() < 6 else 60, INK, true, true); cd.text_direction = Control.TEXT_DIRECTION_LTR
			var cp := _btn(c, "انسخ الكود", func(): pass); mark.call(cp, "copy"); cp.pressed.connect(func(): DisplayServer.clipboard_set(net.code); cp.text = "اتنسخ. ابعته لصحابك")
		var say := _panel(c); _text(say, net.code_note, 23, PALE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text(say, "على نفس الواي فاي هيلاقوا الأوضة لوحدهم. عنوانك \u2066%s\u2069" % _ip(), 22, SOFT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var g := _sign(c, "غيّر العربية", func(): _garage(_lobby), false, 76); mark.call(g, "car")
	var drives := _sign(c, "سواقتك: " + WAYS[Prefs.d.handling], func(): Prefs.d.handling = 1 - Prefs.d.handling; Prefs.save(); _lobby(), false, 76); mark.call(drives, "way")   # everybody has their own
	# left: who is here, the rules, and the button that starts
	var col := _box(-64, 140, left, true); col.add_theme_constant_override("separation", int(12 * _k())); var many: int = net.people.size(); var ok := 0; var driving := 0
	for p in net.people: ok += int(net.people[p].get("ok", false)); driving += int(net.people[p].ride == 0)
	var v := _panel(col); _text(v, "بيوصّل بالأوضة، ثانية واحدة" if many == 0 else "إنت لوحدك في الأوضة لسه" if many == 1 else "%d في الأوضة، %d جاهزين" % [many, ok], 30, PALE, false, true)
	var high := 54.0 if many < 6 else 50.0; var sc := ScrollContainer.new(); sc.layout_direction = Control.LAYOUT_DIRECTION_RTL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; sc.custom_minimum_size.y = mini(many, 4 if net.host else 5 if many < 6 else 6) * (high + 4) * _k(); v.add_child(sc)
	var rows := VBoxContainer.new(); rows.layout_direction = Control.LAYOUT_DIRECTION_RTL; rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rows.add_theme_constant_override("separation", int(4 * _k())); var edge := MarginContainer.new(); edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL; edge.add_theme_constant_override("margin_left", int((26 if many > 6 else 0) * _k())); sc.add_child(edge); edge.add_child(rows); var seats := []   # the bar of a long list stands beside the words
	for p in net.people:
		var q: Dictionary = net.people[p]; var h := HBoxContainer.new(); h.custom_minimum_size.y = high * _k(); rows.add_child(h); var cc := ColorRect.new(); cc.color = Garage.PAINTS[q.paint].linear_to_srgb(); cc.custom_minimum_size.x = 14 * _k(); h.add_child(cc)
		for z in [[q.name + (" (إنت)" if p == net.id else ""), 26 if many < 6 else 24, PALE, 1.1], [Garage.SPECS[q.car].title if q.ride == 0 else "راكب مع " + net.people.get(q.ride, {"name": "؟"}).name, 23, SOFT, 1.2]]: var l := _text(h, z[0], z[1], z[2]); l.size_flags_stretch_ratio = z[3]; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h.add_child(Speaks.new(net.talk, p, 34 * _k()))
		var seat := Control.new(); seat.custom_minimum_size.x = 190 * _k(); h.add_child(seat)   # sit beside this one, or back behind our own wheel
		if p != net.id and q.ride == 0 and (net.ride == p or not net.taken(p, net.id)):
			var b := _btn(seat, "ارجع سواق" if net.ride == p else "اركب معاه", func(): net.ride = p if net.ride != p else 0; net.update()); b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); b.add_theme_font_size_override("font_size", int(22 * _k()))
			for z in [["normal", Color(1, 1, 1, 0.12)], ["hover", Color(1, 1, 1, 0.24)], ["focus", YELLOW], ["pressed", YELLOW.darkened(0.15)]]: b.add_theme_stylebox_override(z[0], _flat(z[1], 8, 0, PALE, 10, 0))
			mark.call(b, "ride%d" % p); seats.append(b)
		var s := _text(h, "جاهز" if q.get("ok", false) else "لسه", 24, Color("5fe08c") if q.get("ok", false) else SOFT); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; s.size_flags_horizontal = Control.SIZE_SHRINK_END; s.custom_minimum_size.x = 90 * _k()
	if net.host:
		var rv := _panel(col); _rules(rv, false, false); var rr := rv.find_children("*", "PanelContainer", true, false).filter(func(x): return x is Row); var all: bool = ok >= many; net.tell_rules(_rules_said())
		var s := _go_btn(col, "ابدأ السباق" if all else "ابدأ من غير ما تستنى الباقي", func(): _go("net")); mark.call(s, "go")
		for i in rr.size():
			mark.call(rr[i], "r%d" % i); var was: Callable = rr[i].pick; rr[i].pick = func(at: int) -> void: was.call(at); net.tell_rules(_rules_said())
		_chain(seats + rr + [s])
	elif many > 0:
		var said: Variant = net.people.get(1, {}).get("rules")
		if said is Array and said.size() > 0:
			var rv := _panel(col); _text(rv, "قواعد صاحب الأوضة", 24, YELLOW, false, true); var gr := GridContainer.new(); gr.columns = 2; gr.layout_direction = Control.LAYOUT_DIRECTION_RTL; gr.add_theme_constant_override("h_separation", int(50 * _k())); gr.add_theme_constant_override("v_separation", int(2 * _k())); rv.add_child(gr)
			for q in said.slice(0, 12):
				if not q is Array or q.size() < 2: continue
				var h := HBoxContainer.new(); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gr.add_child(h); _text(h, str(q[0]).left(30), 23, SOFT); var l := _text(h, str(q[1]).left(40), 23); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.size_flags_stretch_ratio = 1.6
		var s := _go_btn(col, "أنا جاهز" if not net.ok else "استنى، لسه", func(): net.ok = not net.ok; net.update()); mark.call(s, "go"); _text(col, "صاحب الأوضة هو اللي بيبدأ السباق ويختار القواعد", 23, PALE, true); _chain(seats + [s])
	(focus.get(keep, focus.get("go", g)) as Control).grab_focus.call_deferred(); _hints(([["← →", "غيّر"]] if net.host else []) + [["Enter", "تمام"], ["Esc", "اخرج من الأوضة"]], true)   # on the right: the start button fills the left
func _talk_said(w: String) -> void:   # the microphone, or who hears whom, has changed
	if race and not page:
		for q in race.huds.values(): q.lines = q.lines.filter(func(l): return l[1] != TALKS); q.say(w, TALKS, 1.6)   # the newest word only
	elif not race and not w in ["المايك مفتوح", "المايك مقفول"]: notice.tell(w)   # the button in the room shows these by itself
const TALKS := Color(0.6, 1, 0.71)
class Mic extends Control:   # the button of our own microphone in the room
	var t: Node; var b: Button; var phone := false; var was := -1
	func _init(talk: Node, on: Button, ph: bool) -> void: t = talk; b = on; phone = ph; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
	func _process(_d: float) -> void:
		var now := int(t.open) + 2 * int(t.speaking(t.net.id))
		if now != was: was = now; b.text = ("      المايك مفتوح" if t.open else "      المايك مقفول"); var sign := Signs.Plate.new(Color("1f8f4d") if t.open else Signs.TOP, size.y * 0.24, size.y * 0.045, Color.WHITE, size.y * 0.3, size.y * 0.12, size.y * 0.085); for z in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(z, sign); queue_redraw()
	func _draw() -> void: Talk.draw_mic(self, Vector2(size.x - size.y * 0.55, size.y * 0.5), size.y * 0.30, Color(1, 0.84, 0.35) if was >= 2 else PALE, not t.open)
class Speaks extends Control:   # beside a name: is there a microphone open, and is somebody speaking into it
	var t: Node; var p := 0; var was := ""
	func _init(talk: Node, who: int, w: float) -> void: t = talk; p = who; custom_minimum_size = Vector2(w, w); size_flags_vertical = Control.SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void:
		var o: bool = t.open if p == t.net.id else t.them.get(p, {}).get("open", false); var now := "" if not o else "says" if t.speaking(p) else "open"
		if now != was: was = now; queue_redraw()
	func _draw() -> void: if was != "": Talk.draw_mic(self, size * 0.5, size.y * 0.42, Color("5fe08c") if was == "says" else Color(1, 1, 1, 0.45), false)
func _pause_talk() -> void:   # the voices in the middle of a race
	_page(0.45); page_name = ""; var v := _mid(1060); _text(v, "المايك", 40, PALE, true, true); var k: Node = net.talk; var ten := range(11).map(func(x): return "%d%%" % (x * 10))
	_row(v, "المايك بتاعك", ["مفتوح", "مقفول"], 0 if k.open else 1, func(i): if (i == 0) != k.open: k.toggle(), true)
	if net.host: _row(v, "الصوت للأوضة كلها", Talk.RULES, Prefs.d.talk_rule, func(i): Prefs.d.talk_rule = i; k.tell(); net.tell_rules(_rules_said()); Prefs.save(); _pause_talk.call_deferred())
	if k.rule == 0: _row(v, "بتسمع مين", Talk.HEAR, Prefs.d.talk_hear, func(i): Prefs.d.talk_hear = i; k.tell(); Prefs.save())
	else: _text(v, "صاحب الأوضة مثبّت الصوت: " + Talk.RULES[k.rule], 24, SOFT)
	_row(v, "كلام صحابك", ten, roundi(Prefs.d.talk_vol * 10), func(i): Prefs.d.talk_vol = i / 10.0)
	_sign(v, "كمّل", func(): Prefs.save(); _resume(), false, 78)
func _join_page() -> void:
	_head("تجمّع صحابك" if gathering else "أونلاين وواي فاي", _leave_room); var v := _box(64, 150, 760); var n := HBoxContainer.new(); v.add_child(n); _text(n, "اسمك", 28); _name_field(n); _sign(v, "افتح أوضة", func(): net.open(), true); _text(v, "معاك كود من صاحبك؟", 28, PALE, false, true); var j := HBoxContainer.new(); v.add_child(j)
	var c := LineEdit.new(); c.placeholder_text = "اكتب الكود"; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_stretch_ratio = 2.0; c.alignment = HORIZONTAL_ALIGNMENT_CENTER; j.add_child(c); c.text_submitted.connect(func(t): net.join(t)); _btn(j, "ادخل", func(): net.join(c.text))
	_btn(j, "الصق", func(): c.text = DisplayServer.clipboard_get().strip_edges().left(20)); _text(v, "أوض على نفس الواي فاي", 28, PALE, false, true); var list := VBoxContainer.new(); v.add_child(list); var was := [""]
	var fill := func() -> void:
		var now := str(net.rooms.keys())
		if now == was[0]: return
		was[0] = now
		for q in list.get_children(): q.queue_free()
		if net.rooms.is_empty(): _text(list, "لسه مفيش. هتظهر هنا لوحدها", 24, SOFT)
		for ip in net.rooms: _btn(list, ("تجمّع %s، %d صحاب" if net.rooms[ip].get("meet", false) else "أوضة %s، %d لاعب") % [net.rooms[ip].name, net.rooms[ip].n], func(): net.join(ip))
	fill.call(); var tm := Timer.new(); tm.wait_time = 0.7; tm.autostart = true; list.add_sibling(tm); tm.timeout.connect(fill); _hints([["↑ ↓", "اختار"], ["Enter", "تمام"], ["Esc", "رجوع"]])
func _ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and not a.begins_with("172.17")): return a
	return "؟"
func _news() -> void:   # what the account has to say, once
	if Account.news != "": notice.tell(Account.news); Account.news = ""
func _lost(w: String) -> void:
	if race: _end_race()
	last = {}   # a race whose road is still being built must not begin any more
	lobby = true; _lobby(); var l := _text(page, w, 32, INK, true, true); page.remove_child(l); l.add_theme_stylebox_override("normal", _flat(YELLOW)); _put(l, -260, 46, _wide() - 260 - 64 - 480, 68)
# ---------- race ----------
const Hunt := preload("res://game/hunt.gd")
func _drivers() -> int: return net.racing_.size() if net.racing_.size() else net.people.keys().filter(func(p): return net.people[p].ride == 0).size()
func _go(mode: String, auto := false) -> void:
	var da := OS.get_cmdline_user_args(); var cfg := {"mode": mode, "few": Prefs.tiny(), "seed": randi() % 100000, "traffic": Prefs.CROWD[Prefs.d.traffic], "level": Prefs.d.level, "damage": Prefs.breaks(), "radar": Prefs.d.radar, "throws": Prefs.d.throws, "bump": Prefs.d.bump, "stage": int(da[da.find("--stage") + 1]) if da.has("--stage") else Prefs.d.stage, "sky": Prefs.d.sky, "auto": auto, "from": float(da[da.find("--from") + 1]) if da.has("--from") else 135.0, "fps": Prefs.d.fps or auto}; var bots := []; var ids := Garage.SPECS.keys(); ids.shuffle(); var names := ["حودة", "كيمو", "الأسطى عبده", "بوجي", "زيزو", "شيكا", "تامر", "ميدو"]; names.shuffle(); var top: float = Wallet.lap(Prefs.d.car)
	ids.sort_custom(func(a, b): return absf(Wallet.lap(a) - top) < absf(Wallet.lap(b) - top))   # opponents as strong as the player's car
	var hunt: bool = Prefs.d.kind == 5 and mode in ["solo", "net"]; var few: int = maxi(Prefs.d.rivals, 2 if mode == "solo" else int(_drivers() < 2)) if hunt else Prefs.d.rivals   # a hunt needs somebody to hunt
	if hunt: cfg["hunt"] = true
	for i in few: bots.append({"name": names[i], "car": ids[i % 5], "paint": randi() % Garage.PAINTS.size(), "trim": {"rim": randi() % 7 if i % 2 else 0, "art": randi() % 6 if i % 3 == 0 else 0, "low": i % 2, "horn": i % 5}, "human": false, "mate": true})
	if Prefs.d.kind in [1, 2]: cfg["cup"] = {"of": [3, 5][Prefs.d.kind - 1], "at": 1, "pts": {}}
	if Prefs.d.kind == 3:
		cfg["chase"] = true
		for i in ([2, 3, 4][Prefs.d.level] if Prefs.d.police == 0 else Prefs.d.police): bots.append({"name": "شرطة %d" % (i + 1), "car": ["corolla22", "logan", "lancermid", "tucson"][i], "paint": 1, "human": false, "mate": false, "cop": true, "look": "cop"})
	if mode == "net": net.begin(cfg, bots); return
	if Prefs.d.kind == 4 and mode == "solo": cfg["fare"] = true; _launch(cfg, [{"name": Prefs.d.name, "car": "hiace", "paint": 1, "human": true, "mate": false, "look": Prefs.d.look}]); return
	var list := [{"name": Prefs.d.name, "car": Prefs.d.car, "paint": Prefs.d.paint, "trim": Prefs.trim(Prefs.d.car), "human": true, "mate": Prefs.d.mate and mode == "solo", "look": Prefs.d.look}]
	if list[0].mate or mode == "crew": list[0]["mate_look"] = Prefs.d.mate_look
	if mode == "split": list[0].name = "لاعب 1"; list[0].mate = Prefs.d.mate; list.append({"name": "لاعب 2", "car": Prefs.d.car2, "paint": Prefs.d.paint2, "trim": Prefs.trim(Prefs.d.car2), "human": true, "mate": Prefs.d.mate})
	list += bots; Net.unique(list); if hunt: Hunt.choose(list, true)
	_launch(cfg, list)
func _launch(cfg: Dictionary, list: Array) -> void:
	if list.is_empty(): _end_race(); last = {}; lobby = true; _lobby(); return
	_studio(false)
	_end_race(); last = {"cfg": cfg, "list": list}; _clear(); Tiles.release(); risen = ""
	if show_car: show_car.queue_free(); show_car = null
	var on: float = cfg.get("from", 135.0) - 135.0   # the checks may begin further along
	if not world.at_start(cfg.get("stage", 0), on): await _travel(cfg.get("stage", 0), on)
	if not is_same(last.get("cfg"), cfg): return   # something else was started or stopped meanwhile
	if cfg.mode == "solo" and not cfg.get("fare", false) and not cfg.get("chase", false):
		cfg.cinema = Prefs.d.cinema and not cfg.get("hunt", false) and Prefs.d.quality > 0 and RenderingServer.get_current_rendering_method() == "forward_plus" and not Prefs.phone_like()
		list[0].custom = club.config_for(cfg.get("career", false), list[0].car)
		if cfg.get("career", false): list[0].condition = club.profile.cars[list[0].car]; list[0].trim.kit = club.Custom.small(list[0].custom)
	Weather.apply(world, Weather.first(cfg.get("seed", 1)) if cfg.get("sky", 0) == Weather.TURNS else cfg.get("sky", 0)); race = preload("res://game/meet.gd").new() if cfg.has("meet") else Race.new(); if cfg.has("meet"): race.set("main", self)
	race.process_mode = PROCESS_MODE_PAUSABLE; add_child(race); cfg.fps = Prefs.d.fps or cfg.auto; reports.step("load %s %d %s cars %d" % [cfg.mode, int(cfg.get("stage", 0)), list[0].car, list.size()]); race.setup(world, cfg, list, net if cfg.mode == "net" else null); race.over.connect(_results); Radio.now.level(true)
	if cfg.get("roam",false):
		fuel=preload("res://visual/fuel.gd").new()
		race.add_child(fuel)
		fuel.setup(self)
	if Radio.now.at >= 0: Radio.now.play()
	if Prefs.phone_like(): pads = Touch.new(); pads.crew = cfg.mode in ["crew", "net"]; pads.talk = net.talk; pads.stop.connect(_back); ui.add_child(pads)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	for i in 6: await get_tree().process_frame
	if not race: return
	reports.step("race %s %d %s cars %d" % [cfg.mode, int(cfg.get("stage", 0)), list[0].car, list.size()])
	if cfg.mode == "net": net.loaded(race)
	else: race.start()
func _travel(n: int, on := 0.0) -> void:   # the road of another stretch has to be built first
	_loading(); var mine := page; await get_tree().process_frame; await get_tree().process_frame; await world.show_stage(n, on)
	if page == mine: _clear()
	elif show_car and page and not race: _preview("", true)   # another page came meanwhile (the room was closed): it stays, with the car where the road now is
func _end_race() -> void:
	fuel=null
	if pads: pads.queue_free(); pads = null
	get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Radio.now.level(false); Radio.now.stop(); net.race = null
	if race and race.drive: race.drive.stop()
	reports.step("race closed")
	if race: var old := race; race = null; remove_child(old); old.queue_free(); Npc.eyes.clear()   # out at once: on its way out it puts the picture settings back
func _pause() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().paused = not net.on
	if pads: pads.clear()   # a finger that is lifted now is not seen
	if race.cfg.has("meet"): Gather.pause(self); return
	_page(0.42); page_name = ""; var k := _k(); var list := [["f-player-play", "كمّل", _resume]]
	if race.cfg.get("roam", false):
		list.append(["map", "على الخريطة", club.map_page])
		if is_instance_valid(fuel): list.append(["gas-station", "البنزينة", fuel.open])
	if not net.on: list.append(["refresh", "من الأول", func(): _launch(last.cfg, last.list)]); list.append(["adjustments", "ظبّط السباق", _pause_rules])
	if race.cfg.mode == "solo": list.append(["camera", "صوّر", club.photo])
	if net.on: list.append(["microphone", "المايك", _pause_talk])
	list.append(["settings", "الإعدادات", _settings]); list.append(["f-home", "الرئيسية", _quit_race])
	var g := Signs.Gantry.new(); g.k = k; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(g); g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t := PanelContainer.new(); t.add_theme_stylebox_override("panel", _plate_(Signs.TOP, 22, 5, PALE, 44, 8)); page.add_child(t); t.anchor_left = 0.5; t.anchor_right = 0.5; t.grow_horizontal = Control.GROW_DIRECTION_BOTH; t.offset_left = 0; t.offset_right = 0; t.offset_top = 62 * k; t.offset_bottom = 214 * k; var th := HBoxContainer.new(); th.layout_direction = Control.LAYOUT_DIRECTION_RTL; th.add_theme_constant_override("separation", int(24 * k)); t.add_child(th); th.add_child(Signs.ic("parking", 86 * k)); _text(th, "على جنب", 64, PALE, true, true)
	var gap := 16.0; var w := minf(250.0, (_wide() - 340 - gap * (list.size() - 1)) / list.size()); var from := (_wide() - w * list.size() - gap * (list.size() - 1)) * 0.5; var tall := w * 1.2; var all := []
	for i in list.size():
		var q: Array = list[i]; var b := _post(from + i * (w + gap), 366, w, tall, q[0], q[1], q[2], i == 0); all.append(b); g.hung.append(b)
		b.focus_entered.connect(func(): b.offset_bottom = b.offset_top + (tall + 26) * k); b.focus_exited.connect(func(): b.offset_bottom = b.offset_top + tall * k)
		b.pivot_offset = Vector2(w * 0.5, -100) * k; b.rotation = 0.10 * (1 if i % 2 else -1); b.create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).tween_property(b, "rotation", 0.0, 0.9).set_delay(i * 0.03)   # just hung: they swing a little
	_grid([all]); g.queue_redraw()
func _pause_touch() -> void: device = 0; _settings(3)
func _resume() -> void:
	if pads: pads.clear()
	_clear(); get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
func _quit_race() -> void:
	if net.on: net.stop()
	var paid=race.cfg.get("career",false) if race else false
	_end_race()
	if not world.pieces.has(world.piece_at(world.spot())): await _travel(world.ready_for, 0.0)   # the race ended far from the place the menu shows
	_menu()
	if paid: club.career()
func _again() -> void:   # the best moments once more, then back to the results
	if pads: pads.hide()
	var had := page; had.visible = false; get_viewport().gui_release_focus(); race.film.set_process(true); race.film.at = -1; race.film.clips.clear(); Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	race.film.over.connect(func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if race: race.film.set_process(false); for r in race.racers: r.car.visible = not r.gone
		if race: race.film.layer.visible = false
		if not is_instance_valid(had) or page != had: return
		had.visible = true
		for b in had.find_children("*", "Button", true, false):
			if b.visible and b.focus_mode == Control.FOCUS_ALL: b.grab_focus(); break
		, CONNECT_ONE_SHOT)
	race.film.play(font)
func _film_btn(v: Node) -> void:
	if not race.film or not race.film.can(): return
	var b := _btn(v, "شوف أحسن اللقطات", func(): pass); b.pressed.connect(func(): b.disabled = true; b.visible = false; _again())
func _fare_results() -> void:
	var f := race.fare; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _page(0.4); var v := _mid(820); _text(v, "آخر الخط", 58, YELLOW, true, true); var g := GridContainer.new(); g.columns = 2; g.layout_direction = Control.LAYOUT_DIRECTION_RTL; g.add_theme_constant_override("h_separation", int(60 * _k())); g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(g); var t: float = race.racers[0].time
	for q in [["ركاب وصلوا", str(f.carried)], ["ركاب فاتوك", str(f.missed)], ["الأجرة", str(f.money)], ["بقشيش الغرز", str(f.tips)], ["ضاع من الخبط والتأخير", str(f.lost)], ["الوقت", "%d:%02d" % [int(t) / 60, int(t) % 60]]]: _text(g, q[0], 28, SOFT); _text(g, q[1], 28)
	if not last.cfg.get("auto", false): Wallet.gift(f.total())
	_text(v, "كسبت %s كوينز. معاك %s" % [_n(f.total()), _n(Wallet.coins)], 34, YELLOW, true, true)
	_go_btn(v, "دور تاني", func(): last.cfg.seed = randi() % 100000; _launch(last.cfg, last.list), true); _btn(v, "الرئيسية", _quit_race); print("FARE carried %d missed %d money %d tips %d lost %d" % [f.carried, f.missed, f.money, f.tips, f.lost])
func _long(inside: Control, high: float) -> ScrollContainer:   # a list longer than its place: wheel, finger, or up and down
	var sc := ScrollContainer.new(); sc.layout_direction = Control.LAYOUT_DIRECTION_RTL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.custom_minimum_size.y = high * _k(); sc.focus_mode = Control.FOCUS_ALL; sc.draw_focus_border = true; sc.add_child(inside)
	sc.gui_input.connect(func(e: InputEvent):
		var way := int(e.is_action_pressed("ui_down", true)) - int(e.is_action_pressed("ui_up", true)); var was := sc.scroll_vertical
		if way: sc.scroll_vertical += int(way * 90 * _k())
		if sc.scroll_vertical != was: sc.accept_event())
	return sc
func _hunt_results() -> void:
	_note(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _page(0.4); var v := _mid(980); var a := race.racers.duplicate(); a.sort_custom(func(x, y): return x.place < y.place); var me: Racer; var free := a.filter(func(r): return not r.cop and r.time < 9000 and not r.gone).size(); var none := free == 0
	for r: Racer in a: if r.human and r.local: me = r
	var said := "الصيد خلص"
	if me: said = ("مسكتوهم كلهم!" if none else "%s منك" % ("واحد هرب" if free == 1 else "اتنين هربوا" if free == 2 else "%d هربوا" % free)) if me.first else ("آخر واحد اتمسك!" if me.place == 1 else "اتمسكت بعد %s" % _clock(me.caught_at)) if me.cop else "هربت، وإنت الأول!" if me.place == 1 else "هربت!"
	_text(v, said, 58, YELLOW, true, true); var g := GridContainer.new(); g.columns = 5; g.layout_direction = Control.LAYOUT_DIRECTION_RTL; g.add_theme_constant_override("h_separation", int(34 * _k())); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var fs := 25 if a.size() < 7 else 22; var low := HBoxContainer.new()
	if a.size() > 8: v.add_child(_long(g, 400))
	else: v.add_child(g)
	for t in ["", "السواق", "العربية", "حصل إيه", "مسك"]: _text(g, t, 22, Color(1, 1, 1, 0.5))
	for r: Racer in a:
		var how := "خرج" if r.gone else "الصياد" if r.first else "%s  %s" % ["اتمسك من " + r.caught_by if r.caught_by != "" else "بقى الصياد", _clock(r.caught_at)] if r.cop else "هرب  %s" % _clock(r.time) if r.time < 9000 else "خرج"
		for t in ["-" if r.first or r.gone else str(r.place), r.name, Garage.spec(r.info.car).title, how, str(r.catches) if r.catches > 0 else "-"]: _text(g, t, fs, GOLD if r == me else Color.WHITE)
	if me and not last.cfg.get("auto", false):
		var pay := Wallet.hunt(me.caught_at if me.cop else me.time, not me.cop and me.time < 9000, me.place == 1 and not me.first, me.first, me.catches, none, me.score, me.fines); var sum := 0; var why := PackedStringArray()
		for q in pay: sum += q[1]; why.append("%s %+d" % [q[0], q[1]])
		_text(v, "كسبت %s كوينز. معاك %s" % [_n(sum), _n(Wallet.coins)], 34, YELLOW, true, true); _text(v, "، ".join(why), 23, SOFT, true)
	if not net.on:
		_go_btn(v, "جيم تاني", func(): last.cfg.seed = randi() % 100000; Hunt.choose(last.list, true); _launch(last.cfg, last.list), true); _btn(low, "الرئيسية", _quit_race)
	elif net.host:
		_go_btn(v, "جيم تاني بصياد جديد", func(): last.cfg.seed = randi() % 100000; net.begin(last.cfg, last.list.filter(func(q): return not q.human)), true)
		if last.cfg.get("from_meet", false): _btn(low, "رجوع للتجمّع", func(): Gather.set_out(self))
		else: _btn(low, "رجوع للأوضة", func(): net.back.rpc(); net.back())
	else: _text(v, "مستنيين صاحب الأوضة", 25, Color(1, 1, 1, 0.6), true); _btn(low, "اخرج", _quit_race)
	v.add_child(low); _film_btn(low)
	print("HUNT ", a.map(func(r): return "%d %s %s c%d" % [r.place, r.name, "first" if r.first else "caught %.1f by %s" % [r.caught_at, r.caught_by] if r.cop else "fled %.1f" % r.time, r.catches]))
func _clock(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60]
const CUP := [10, 7, 5, 3, 2, 1, 0]
func _note() -> void:   # what of this race may go on the leaderboards. Two on one screen share one account, so theirs do not count
	if not last.cfg.mode in ["solo", "net"] or last.cfg.get("auto", false) or last.cfg.get("career", false): return
	for r: Racer in race.racers:
		if not r.human or not r.local or r.gone: continue
		var id: String = r.info.car
		if r.best > 0: recs.add("combo", r.best, id)
		if race.hunt:
			if r.catches > 0: recs.add("catch", r.catches, id)
		elif r.time > 0.0 and r.time < 9000.0 and r.s >= race.FINISH and not last.cfg.get("chase", false) and last.cfg.get("from", 135.0) == 135.0: recs.add("race:%d" % int(last.cfg.get("stage", 0)), r.time, id)   # over the line, not estimated
		return
func _results() -> void:
	if race.fare: _fare_results(); return
	if race.hunt: _hunt_results(); return
	_note()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _page(0.4); var v := _mid(980); var a := race.racers.filter(func(x): return not x.cop); a.sort_custom(func(x, y): return x.place < y.place); var me: Racer
	for r: Racer in a:
		if r.human and r.local and (me == null or r.place < me.place): me = r
	_text(v, "اتمسكت!" if me and me.caught else "هربت من الشرطة!" if me and last.cfg.get("chase", false) and me.time < 9000 else "كسبت السباق!" if me and me.place == 1 else "المركز %d" % me.place if me else "السباق خلص", 58, YELLOW, true, true); var g := GridContainer.new(); var cup: Dictionary = last.cfg.get("cup", {}); g.columns = 7 if cup else 6; g.layout_direction = Control.LAYOUT_DIRECTION_RTL; g.add_theme_constant_override("h_separation", int(26 * _k())); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var fs := 25 if a.size() < 7 else 22; var low := HBoxContainer.new()
	if a.size() > 8: v.add_child(_long(g, 400))   # a full room and its rivals: the table moves
	else: v.add_child(g)
	for t in ["", "السواق", "العربية", "الوقت", "أحسن غرزة", "نقط"] + (["البطولة"] if cup else []): _text(g, t, 22, Color(1, 1, 1, 0.5))
	var tot: Dictionary = cup.get("pts", {}).duplicate()
	for r: Racer in a: tot[r.name] = int(tot.get(r.name, 0)) + (CUP[mini(r.place - 1, 6)] if r.time < 9000 else 0)
	for r: Racer in a:
		var c := GOLD if r.human and r.local else Color.WHITE
		for t in [str(r.place), r.name, Garage.spec(r.info.car).title, "%d:%05.2f" % [int(r.time) / 60, fmod(r.time, 60)] if r.time < 9000 else "اتمسك" if r.time == 9998.0 else "خرج", "×%d" % r.best if r.best > 0 else "-", str(r.score) if r.human else "-"] + ([str(tot[r.name])] if cup else []): _text(g, t, fs, c)
	if me and last.cfg.get("career",false) and me.time<9000 and not last.cfg.auto:
		if not race.has_meta("award"): race.set_meta("award",club.award(me))
		_text(v,race.get_meta("award"),30,YELLOW,true,true)
	elif me and me.time < 9000 and not last.cfg.get("auto", false):
		var pay := Wallet.pay(me.place, a.size(), last.cfg.get("level", 1), me.score, me.fines, last.cfg.get("chase", false)); var sum := 0; var why := PackedStringArray()
		for q in pay: sum += q[1]; why.append("%s %+d" % [q[0], q[1]])
		_text(v, "كسبت %s كوينز. معاك %s" % [_n(sum), _n(Wallet.coins)], 34, YELLOW, true, true); _text(v, "، ".join(why), 23, SOFT, true)
	var more: bool = cup and cup.at < cup.of
	if cup:
		var top := tot.keys(); top.sort_custom(func(x, y): return tot[x] > tot[y]); var line := "، ".join(range(mini(3, top.size())).map(func(i): return "%s (%d)" % [top[i], tot[top[i]]]))
		_text(v, "السباق %d من %d. الترتيب: %s" % [cup.at, cup.of, line] if more else "بطل البطولة: %s.   %s" % [top[0], line], 30 if more else 36, PALE if more else YELLOW, true, true)
		if not more and a.any(func(r): return r.human and r.local and r.name == top[0]) and not last.cfg.get("auto", false): Wallet.gift(300 * cup.of); _text(v, "جايزة البطولة %s كوينز" % _n(300 * cup.of), 30, YELLOW, true, true)
	var next := func() -> void:   # same people, same rivals, the points so far
		last.cfg.seed = randi() % 100000; last.cfg.cup = {"of": cup.of, "at": cup.at + 1, "pts": tot}
		if net.on: net.begin(last.cfg, last.list.filter(func(q): return not q.human))
		else: _launch(last.cfg, last.list)
	if more and (not net.on or net.host): _go_btn(v, "السباق الجاي", next, true); _btn(low, "سيب البطولة", _quit_race if not net.on else func(): net.back.rpc(); net.back())
	elif cup and not net.on: _go_btn(v, "بطولة جديدة", func(): last.cfg.seed = randi() % 100000; last.cfg.cup = {"of": cup.of, "at": 1, "pts": {}}; _launch(last.cfg, last.list), true); _btn(low, "الرئيسية", _quit_race)
	elif last.cfg.get("career",false): _go_btn(v,"كمّل طريق البطل",_quit_race,true)
	elif not net.on: _go_btn(v, "سباق تاني", func(): last.cfg.seed = randi() % 100000; _launch(last.cfg, last.list), true); _btn(low, "الرئيسية", _quit_race)
	elif net.host and last.cfg.get("from_meet", false): _go_btn(v, "رجوع للتجمّع", func(): Gather.set_out(self), true)
	elif net.host: _go_btn(v, "رجوع للأوضة", func(): net.back.rpc(); net.back(), true)
	else: _text(v, "مستنيين صاحب الأوضة", 25, Color(1, 1, 1, 0.6), true); _btn(low, "اخرج", _quit_race)
	v.add_child(low); _film_btn(low)
	print("RESULTS ", a.map(func(r): return "%s %s %d %.1fs best%d score%d crashes%d resets%d" % [r.name, r.info.car, r.place, r.time, r.best, r.score, r.crashes, r.resets]))
