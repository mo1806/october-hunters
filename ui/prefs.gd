class_name Prefs
# Saved choices and picture quality.
static var save_off := false
const FILE := "user://settings3.cfg"   # apart from 0.2, which would drop what it does not know
const OLD := "user://settings.cfg"
static var d := {"talk_vol": 0.8, "talk_hear": 0, "talk_rule": 0, "mic": "", "meet_at": 0, "meet_sky": 1, "reports": 0, "told_v": "", "quality": 2, "edge": 0, "drawing": 0, "name": "", "car": "evo9", "paint": 0, "car2": "e36", "paint2": 1, "rivals": 5, "stage": 0, "cinema": true, "kind": 0, "sky": 5, "trims": {}, "parts": {}, "plate": "", "plates": [], "touch_way": 2, "touch_gas": false, "touch_size": 1, "touch_feel": 1, "touch_flip": false, "radio": "", "traffic": 1, "level": 1, "police": 0, "roam_at": 4, "roam_with": 0, "job_far": 0, "job_with": 0, "job_level": 0, "damage": true, "names": true, "radar": true, "throws": true, "bump": 0, "steady": false, "mirror": true,  "handling": 0, "picked": false, "mate": true, "look": "sport", "mate_look": "hoodie", "volume": 0.8, "music": 0.5, "fps": false, "full": true, "vsync": true, "view": 0, "tips": 1, "learned": [], "up": 0, "dmode": 0, "dmodel": 0, "sharp": 0, "res": 0, "frames": false, "gi": false, "intro": false, "film": false, "told": 0, "v": 2}
const LEVELS := ["ضعيف جدًا", "ضعيف", "متوسط", "قوي", "قوي جدًا"]
# Five levels for the player, kept as the three old ones (quality) and a step past either end (edge -1 under weak, 1 over strong): saves and all the tables of three stay as they are
static func grade() -> int: return int(d.quality) + 1 + int(d.edge)
static func set_grade(g: int) -> void: d.quality = clampi(g - 1, 0, 2); d.edge = -1 if g <= 0 else 1 if g >= 4 else 0
static func least() -> bool: return d.quality == 0 and d.edge < 0
static func most() -> bool: return d.quality == 2 and d.edge > 0
static func ram() -> float: return float(OS.get_memory_info().get("physical", -1)) / 1e9   # GB; under 0: not known
static func tiny() -> bool: return least() and (ram() > 0.0 and ram() < 3.3 or OS.is_debug_build() and OS.get_cmdline_user_args().has("--tiny"))   # phones of 3 GB: a shorter piece of road, fewer kinds of cars, smaller pictures
static func tex_dir() -> String:   # which size of the ground and wall pictures. A phone's own are already at 1024, and those in s at 512
	if OS.has_feature("mobile"): return "s/" if tiny() else ""
	return "s/" if d.quality == 0 or phone_like() else "m/" if d.quality == 1 else ""
static func reach() -> float: return 0.75 if least() else 1.5 if most() else 1.0   # how far things keep their full shape
# what each level needs. Measured here on an RTX 3050 at 1080p; the other cards are placed by their known strength next to it
const NEEDS := ["لاب قديم أو كارت داخلي ضعيف (Intel HD)، ورامات 8 جيجا. أسرع مستوى: الصورة أنعم شوية، والحاجات البعيدة أبسط.", "لاب من غير كارت شاشة (Intel UHD أو Radeon Vega)، أو كارت GTX 1050 أو RX 560، ورامات 8 جيجا. أخف صورة، والشجر والعربيات البعيدة أبسط.", "كارت GTX 1660 أو RTX 3050 أو RX 5600، ورامات 16 جيجا. الصورة كاملة من غير الانعكاسات التقيلة.", "كارت RTX 3060 Ti أو RTX 4060 أو RX 6700 وأعلى، ورامات 16 جيجا. كل حاجة شغالة: انعكاسات وضل بعيد وتفاصيل أكتر.", "كارت RTX 4070 Ti أو RTX 5070 أو RX 7900 وأعلى، ورامات 16 جيجا. الصورة بدقة الشاشة كاملة، وأنعم ضل، والتفاصيل لأبعد مسافة. تقيل."]
const NEEDS_PHONE := ["موبايل قديم أو ضعيف، ورامات 4 جيجا. أسرع مستوى: الصورة أنعم شوية، والحاجات البعيدة أبسط.", "موبايل اقتصادي، ورامات 4 جيجا. أخف صورة، حوافها ناعمة، ومن غير ضل الشمس.", "موبايل متوسط (Snapdragon 700 أو Dimensity 7000)، ورامات 6 جيجا. فيه ضل ولمعة.", "موبايل قوي (Snapdragon 8 أو Dimensity 8000 وأعلى)، ورامات 8 جيجا. أوضح صورة، وبتسخّن أكتر.", "أقوى موبايلات (Snapdragon 8 Gen 3 أو Dimensity 9300 وأعلى)، ورامات 12 جيجا. حواف أنعم وضل وتفاصيل لأبعد، وبيسخّن ويصرف بطارية أكتر."]
static func breaks() -> bool: return d.handling == 1 and d.damage   # arcade cars never break
static func phone_guess(n: String) -> int:   # from the name of the picture chip
	n = n.to_lower(); var m := RegEx.create_from_string("(adreno|mali-g|immortalis-g|xclipse|powervr).*?(\\d+)").search(n)
	if not m: return 1
	var v := int(m.get_string(2))
	match m.get_string(1):
		"adreno": return 2 if v >= 730 else 1 if v >= 642 else 0
		"mali-g": return 2 if v in [78, 710, 715, 720, 725] else 1 if v in [68, 76, 77, 610, 615, 620] else 0
		"immortalis-g", "xclipse": return 2
	return 0
static func guess_grade() -> int:   # the same with the lowest level for the slowest chips. The highest is never chosen by itself
	if ram() > 0.0 and ram() < 5.0: return 0   # 4 GB and less
	var g := guess(); var n := RenderingServer.get_video_adapter_name().to_lower()
	if g > 0: return g + 1
	if phone_like(): var m := RegEx.create_from_string("(adreno|mali-g|powervr).*?(\\d+)").search(n); return 1 if m and (m.get_string(1) == "adreno" and int(m.get_string(2)) >= 616 or m.get_string(1) == "mali-g" and int(m.get_string(2)) in [57, 72]) else 0
	return 0 if RegEx.create_from_string("intel.* hd graphics|\\bgt\\s?\\d|mx\\s?1\\d\\d|radeon.* r[2-7] ").search(n) else 1
static func advice(q: int) -> String:
	if phone_like(): return NEEDS_PHONE[q] + "\nموبايلك: " + RenderingServer.get_video_adapter_name() + ". المرجّح ليه: " + LEVELS[guess_grade()] + "."
	return NEEDS[q] + "\nكارتك: " + RenderingServer.get_video_adapter_name() + ". المرجّح ليه: " + LEVELS[guess_grade()] + "."
static func guess() -> int:   # the level that suits this card
	if phone_like(): return phone_guess(RenderingServer.get_video_adapter_name())
	var n := RenderingServer.get_video_adapter_name().to_upper(); var t := RenderingServer.get_video_adapter_type(); var has := func(p: String) -> bool: return RegEx.create_from_string(p).search(n) != null
	if has.call("RTX\\s*(20[78]0|30[6789]0|40[5-9]0|50[5-9]0)|RX\\s*(6[789]\\d0|7[6-9]00|90[67]0)|ARC.*B[57]"): return 2 if not has.call("LAPTOP|MOBILE|MAX-Q") or has.call("(3080|4070|4080|4090|50[789]0)") else 1
	if has.call("RTX|GTX\\s*(16[56]0|10[678]0|980)|RX\\s*(5[678]0|5[567]00|6[456]\\d0)|VEGA (56|64)|ARC.*A[57]"): return 1
	return 0 if t != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU or has.call("GTX|MX\\d|RX|GT ") else 1
const VIEWS := ["كاميرا بعيدة", "كاميرا قريبة", "الكبوت", "من جوه العربية"]
const CROWD := [70, 120, 170, 0]     # the last one: an empty road
static func read() -> void:
	var c := ConfigFile.new()
	if phone_like(): set_grade(guess_grade()); d.traffic = 0; d.rivals = 3
	d.steady = phone_like()   # phones start with it on, computers with it off; a saved choice below wins
	Wallet.read()
	if Wallet.fetch(c, FILE) == OK or c.load(OLD) == OK:
		var old: bool = c.get_value("s", "v", 1) < 2
		for k in d: d[k] = c.get_value("s", k, d[k])
		d.picked = true   # chosen before: keep it
		if old: d.gi = d.quality == 3; d.v = 2
	moved()
	if d.parts.is_empty(): Wallet.adopt()
	if Account.title != "" and not Wallet.look.is_empty(): Account.wear(Wallet.look)   # cars and plates of an account are kept with its coins, in one place
	if not d.picked and not phone_like():   # first start of this version: choose for the card
		set_grade(guess_grade()); d.picked = true
		if d.quality == 0: d.traffic = 0; d.rivals = 3   # a slow card comes with a slow processor
	d.quality = clampi(d.quality, 0, 2); d.edge = -1 if least() else 1 if most() else 0; d.view = clampi(d.view, 0, 3); sane()
static func moved() -> void:   # a car that left the game: its look, its parts and the choice go to the one that took its place
	for k: String in Garage.GONE:
		var to: String = Garage.GONE[k]
		for t in [d.trims, d.parts]:
			if t.has(k) and not t.has(to): t[to] = t[k]
			t.erase(k)
		for q in ["car", "car2"]: if d[q] == k: d[q] = to
static func sane() -> void:
	if not Wallet.has(d.car): d.car = Wallet.FIRST[0]
	if not Wallet.has(d.car2): d.car2 = Wallet.FIRST[1]
	var own := []   # number plates: only real ones, only bought ones
	for x in d.plates: if x is String and Garage.plate(x) != "" and not own.has(Garage.plate(x)): own.append(Garage.plate(x))
	d.plates = own; d.plate = Garage.plate(str(d.plate))
	if not own.has(d.plate): d.plate = ""
	for k in {"touch_way": 3, "touch_size": 2, "touch_feel": 2}: d[k] = clampi(int(d[k]), 0, {"touch_way": 3, "touch_size": 2, "touch_feel": 2}[k])
	d.talk_hear = clampi(int(d.talk_hear), 0, 1); d.talk_rule = clampi(int(d.talk_rule), 0, 2); d.talk_vol = clampf(float(d.talk_vol), 0.0, 1.0); d.mic = str(d.mic)
	if not Person.LOOKS.has(d.look): d.look = "sport"
	if not Person.LOOKS.has(d.mate_look): d.mate_look = "hoodie"
static var trying := ""           # a number plate on show that is not bought yet
static var coat_trying := -1       # a colour and simple changes on show that are not paid yet
static var trim_trying: Variant = null
static func coat(who: int) -> int: return coat_trying if coat_trying >= 0 else d["paint" if who == 0 else "paint2"]
static var kit_trying: Variant = null   # workshop parts on show: not kept yet, or those of the career
static func trim(id: String) -> Dictionary: var t := Garage.trim(d.trims.get(id, {}) if trim_trying == null else trim_trying); t.kit = t.kit if kit_trying == null else kit_trying; t.plate = trying if trying != "" else d.plate; return Garage.trim(t)
static func save() -> void:
	if save_off: return
	var c := ConfigFile.new()
	for k in d: c.set_value("s", k, d[k])
	Wallet.keep(c, FILE)
	if Wallet.loaded: Wallet.save()
	else: Account.touch()
static func sound() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, d.volume))); var i := AudioServer.get_bus_index("Music")
	if i > 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, d.music * 0.5)))
# what this engine and card can do: our own engine build adds DLSS (6), FSR 3 (7) and made-up in-between frames
static var seem := []            # dev only: the settings page as another card would show it
static func ups() -> Array:
	if seem: return seem
	if RenderingServer.get_current_rendering_method() != "forward_plus": return [0]
	var o := [0, 2]; var has := ClassDB.class_get_enum_constants("Viewport", "Scaling3DMode")
	if has.has("SCALING_3D_MODE_FSR3"): o.append(7)
	if has.has("SCALING_3D_MODE_DLSS") and OS.has_feature("windows") and Engine.has_singleton("Streamline") and "NVIDIA" in RenderingServer.get_video_adapter_name().to_upper(): o.append(6)
	return o
static func nv_frames() -> bool:   # NVIDIA's own answer for this card and driver, not a guess from its name
	if not ups().has(6) or not Engine.has_singleton("Streamline"): return seem.has(-6)
	var n := Engine.get_singleton("Streamline"); return n.get_capability(ClassDB.class_get_integer_constant("Streamline", "STREAMLINE_CAPABILITY_DLSS_G")) if n.has_method("get_capability") else false
static func can_make_frames(vp: Viewport) -> bool: return ("frame_generation" in vp or not seem.is_empty()) and ups().size() > 1   # any card: NVIDIA's own frames where the card has them, AMD's behind DLSS, FSR 3 and FSR 2 everywhere else
static func makers() -> Array: return [0] + ([6] if ups().has(6) else []) + ([2] if ups().has(2) else [])   # automatic, NVIDIA, AMD
static func maker() -> int: return 0 if not ups().has(int(d.up)) else 2 if d.up == 7 else int(d.up)
const SHARP := ["تلقائي", "100%", "85%", "70%", "55%", "40%"]   # phones: how much of the screen's own points are drawn
const SHARPS := [0.0, 1.0, 0.85, 0.7, 0.55, 0.4]
static func fixed() -> bool: return mode() > 0 or (phone_like() and d.sharp > 0)   # the player chose the size: nothing changes it by itself
static func mode() -> int: return clampi(int(d.dmode), 0, 5) if maker() else 0   # automatic has no mode of its own
static func model(scaled: int) -> void:   # which of NVIDIA's networks draws: 4.5 is M (L for Ultra, as NVIDIA advises), 4 is K
	if not Engine.has_singleton("Streamline"): return
	var n := Engine.get_singleton("Streamline")
	if n.has_method("set_parameter"): n.call("set_parameter", ClassDB.class_get_integer_constant("Streamline", "STREAMLINE_PARAM_DLSS_PRESET"), "K" if d.dmodel == 1 else "L" if scaled == 5 else "M")
static func halve(w: Node3D) -> void:   # two pictures at once: shorter shadows, no working mirrors
	Cabin.mirrors = false
	for n in w.get_children():
		if n is DirectionalLight3D and Weather.is_sun(n): n.directional_shadow_mode = mini(n.directional_shadow_mode, 1) as DirectionalLight3D.ShadowMode; n.directional_shadow_max_distance *= 0.6
		if n is WorldEnvironment: n.environment.ssr_enabled = false; n.environment.sdfgi_enabled = false; n.environment.ssil_enabled = false
static func phone_like() -> bool: return OS.has_feature("mobile") or (OS.is_debug_build() and OS.get_cmdline_user_args().has("--phone"))   # --phone: how it looks on a phone, tried on the computer
const MODES := ["تلقائي", "DLAA", "Quality", "Balanced", "Performance", "Ultra"]   # how far DLSS and FSR enlarge; the first follows the graphics level
const SHARE := [0.0, 1.0, 0.667, 0.58, 0.5, 0.334]
static func sizes() -> Array:   # heights smaller than this screen's own; 0 = the screen's own
	var h := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()).y; return [0] + [2160, 1440, 1080, 900, 768, 720].filter(func(x): return x < h)
static func size_name(h: int) -> String:
	if h == 0: var z := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()); return "الشاشة \u2066%d×%d\u2069" % [z.x, z.y]
	return "\u2066%d×%d\u2069" % [{768: 1366}.get(h, h * 16 / 9), h]
static func fit(gen: bool) -> void:   # the size of the whole picture: drawn smaller and stretched on a full screen, or a window of that size
	var win: Window = (Engine.get_main_loop() as SceneTree).root; var h: int = d.res if sizes().has(int(d.res)) else 0; var small: bool = d.full and h > 0 and not gen   # made-up frames need the screen's own size
	var want := Vector2i({768: 1366}.get(h, h * 16 / 9), h) if h else Vector2i.ZERO
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND; win.content_scale_size = want if small else Vector2i.ZERO; win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if small else Window.CONTENT_SCALE_MODE_DISABLED
	if not d.full and h > 0 and fitted != h: DisplayServer.window_set_size(want); var sc := DisplayServer.window_get_current_screen(); DisplayServer.window_set_position(DisplayServer.screen_get_position(sc) + (DisplayServer.screen_get_size(sc) - want) / 2)
	fitted = h if not d.full else -1   # a window the player pulled to another size is left alone
static var fitted := -1
static var stage_scale := 1.0     # the same for the menu, found by trying
static var scale := 1.0          # share of the screen the 3D picture is drawn at
const LEAN := ["road", "ground", "car", "car_in", "car_one", "sky"]
static var leaned := false
static func lean(on: bool) -> void:   # the lightest level draws road, soil and cars with shorter programs: the same files with LEAN set
	if on == leaned: return
	leaned = on
	for n: String in LEAN:
		if n.begins_with("car") and RenderingServer.get_current_rendering_method() == "mobile": continue   # see PLAIN in shaders/car_common.gdshaderinc
		var s: Shader = load("res://shaders/%s.gdshader" % n); if not kept.has(n): kept[n] = s
		var c := s.code.replace("\n#define LEAN\n", "\n")
		if on: var i := c.find("\n", c.find("shader_type")); c = c.insert(i, "\n#define LEAN")
		s.code = c
static var kept := {}            # so that the changed programs are not read again from the disk
static func apply(w: Node3D, vp: Viewport, stage := false) -> void:   # stage: the menu, where one car stands still, gets the best this machine has
	var phone := phone_like(); var q: int = d.quality if not stage else (d.quality if phone else 2); var desk := RenderingServer.get_current_rendering_method() == "forward_plus"; var gen: bool = d.frames and can_make_frames(vp); var lo := least() and not stage; var hi := most()
	if not phone and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if d.vsync or gen else DisplayServer.VSYNC_DISABLED); var want := DisplayServer.WINDOW_MODE_FULLSCREEN if d.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want: DisplayServer.window_set_mode(want)
		if vp is Window: fit(gen)
	Cabin.mirrors = q > 0 and not phone
	if desk:
		var u := ups(); var up: int = d.up if u.has(d.up) and d.up else (6 if u.has(6) else 2 if q == 2 else 1)   # FSR 1 is about 3 ms cheaper than FSR 2
		if gen and maker() == 0 and up != 6: up = 7 if u.has(7) else 2   # FSR 1 has no movement to make frames from
		var way := mode()
		if way and up == 1: up = 2
		if up == 6: model(way)
		vp.use_taa = false; vp.scaling_3d_mode = up as Viewport.Scaling3DMode; vp.scaling_3d_scale = ([0.60, 0.74, 0.85] if up == 1 else [0.50, 0.59, 0.67])[q] if way == 0 and not hi else 1.0 if way == 0 else SHARE[way]
		if lo and up == 1: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 0.57   # FSR 1 alone is a quarter of the card time here: more points and a plain stretch are cheaper and calmer
		vp.fsr_sharpness = 0.35; vp.screen_space_aa = (Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_SMAA) if up == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
		if stage: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; vp.scaling_3d_scale = stage_scale; vp.fsr_sharpness = 0.2; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED   # whatever the race uses: DLSS and FSR 3 refuse some sizes, and with the soft background that showed a second small picture
		if "frame_generation" in vp: vp.set("frame_generation", gen and not stage)
	else: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = SHARPS[clampi(d.sharp, 0, 5)] if phone and d.sharp > 0 and not stage else [0.78, 0.84, 1.0][q] * (0.87 if lo else 1.0); vp.use_taa = false; vp.msaa_3d = Viewport.MSAA_4X if hi else Viewport.MSAA_2X   # soft edges cost these chips little; without them everything looks made of blocks
	scale = vp.scaling_3d_scale; lean(d.quality == 0); vp.anisotropic_filtering_level = Viewport.ANISOTROPY_2X if q == 0 else Viewport.ANISOTROPY_16X if hi else Viewport.ANISOTROPY_4X
	vp.mesh_lod_threshold = ([3.5, 2.0, 1.2] if desk else [4.0, 3.0, 2.0])[q] * (0.6 if hi else 1.0)
	RenderingServer.directional_shadow_atlas_set_size(([2048, 4096, 4096] if desk else [1024, 2048, 2048])[q] * (2 if hi else 1), true); RenderingServer.directional_soft_shadow_filter_set_quality(([1, 2, 3] if desk else [0, 1, 2])[q] + (1 if hi else 0))
	RenderingServer.environment_set_ssao_quality([0, 1, 2][q] + (1 if hi else 0), true, 0.5, 2, 50, 300)
	if phone: Engine.max_fps = 60
	if not w: return
	dress(w.parts() if w.has_method("parts") else w.get_children())
	for n in w.get_children():
		if n is WorldEnvironment:
			var e: Environment = n.environment; e.sky.radiance_size = Sky.RADIANCE_SIZE_512 if q == 2 else Sky.RADIANCE_SIZE_256; e.sdfgi_enabled = desk and q == 2 and d.gi; e.sdfgi_cascades = 4; e.ssr_enabled = desk and q == 2; e.ssr_max_steps = 72 if hi else 40; e.ssao_enabled = desk and q == 2; e.ssil_enabled = desk and q == 2 and (d.gi or stage or hi); e.glow_enabled = desk or q > 0
			e.ambient_light_energy = 1.0 if e.sdfgi_enabled else 0.85
		if n is DirectionalLight3D and Weather.is_sun(n): n.directional_shadow_max_distance = ([55, 80, 180] if desk else [45, 70, 110])[q] * (0.7 if lo else 1.5 if hi else 1.0); n.directional_shadow_mode = ([0, 0, 2] if desk else [0, 0, 1])[q]; n.shadow_enabled = desk or q > 0
	Weather.apply(w, Weather.kind)
static func dress(nodes: Array, _of: Node3D = null) -> void:   # what the graphics level says about the things of the world, also for a piece that has just been built
	var q: int = d.quality
	for n in nodes:
		if n.has_meta("swap"): n.visibility_range_begin = minf(n.get_meta("swap") * [0.13, 0.50, 1.0][q] * reach(), n.get_meta("swap") + 130.0)
		if n.has_meta("big"): n.visibility_range_begin = n.get_meta("big") * [0.5, 0.8, 1.0][q] * reach()   # nine cells in one, sooner
		if n.has_meta("folk"): n.visibility_range_end = [150.0, 226.0, 226.0][q] * minf(reach(), 1.0)
		# balconies, roof edges, shop fronts: they came out of nothing 280 m ahead. Further off on the stronger levels, where they are only a few dots high (dev/pops.gd)
		if n is GeometryInstance3D and not n.has_meta("near") and not n.has_meta("shade") and not n.has_meta("folk") and not n.has_meta("endless") and n.visibility_parent == NodePath() and not n.has_meta("by"):
			var e0: float = n.get_meta("end0", n.visibility_range_end)
			if e0 >= 400.0 and e0 <= 900.0: n.set_meta("end0", e0); n.visibility_range_end = e0 * ([1.0, 1.3, 1.8][q] if not phone_like() else 1.0)
		# what never ends (all but the skyline, which throws no shadow) stops in the haze on the lighter levels
		if n is GeometryInstance3D and (n.has_meta("endless") or n.visibility_range_end == 0.0 and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON): n.set_meta("endless", true); n.visibility_range_end = [1000.0, 1900.0, 0.0][q]
