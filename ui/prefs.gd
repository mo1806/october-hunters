class_name Prefs
# Saved choices and picture quality.
static var save_off := false
const FILE := "user://settings.cfg"
static var d := {"quality": 2, "name": "", "car": "evo9", "paint": 0, "car2": "e36", "paint2": 1, "rivals": 5, "traffic": 1, "level": 1, "damage": true, "names": true, "mate": true, "look": "sport", "mate_look": "hoodie", "volume": 0.8, "music": 0.5, "fps": false, "full": true, "vsync": true, "view": 0, "tips": 1, "learned": [], "up": 0, "frames": false, "gi": false, "v": 2}
const LEVELS := ["ضعيف", "متوسط", "قوي"]
const VIEWS := ["كاميرا بعيدة", "كاميرا قريبة", "الكبوت", "من جوه العربية"]
const UPS := {0: "تلقائي", 6: "DLSS", 7: "FSR 3", 2: "FSR 2"}
const CROWD := [70, 120, 170]
static func read() -> void:
	var c := ConfigFile.new()
	if OS.has_feature("mobile"): d.quality = 1; d.traffic = 0; d.rivals = 3
	if c.load(FILE) == OK:
		var old: bool = c.get_value("s", "v", 1) < 2
		for k in d: d[k] = c.get_value("s", k, d[k])
		if old: d.gi = d.quality == 3; d.v = 2
	d.quality = clampi(d.quality, 0, 2); d.view = clampi(d.view, 0, 3)
	if not Garage.SPECS.has(d.car): d.car = "evo9"
	if not Garage.SPECS.has(d.car2): d.car2 = "e36"
	if not Person.LOOKS.has(d.look): d.look = "sport"
	if not Person.LOOKS.has(d.mate_look): d.mate_look = "hoodie"
static func save() -> void:
	if save_off: return
	var c := ConfigFile.new()
	for k in d: c.set_value("s", k, d[k])
	c.save(FILE)
static func sound() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, d.volume))); var i := AudioServer.get_bus_index("Music")
	if i > 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, d.music * 0.5)))
# what this engine and card can do: our own engine build adds DLSS (6), FSR 3 (7) and made-up in-between frames
static func ups() -> Array:
	if RenderingServer.get_current_rendering_method() != "forward_plus": return [0]
	var o := [0, 2]; var has := ClassDB.class_get_enum_constants("Viewport", "Scaling3DMode")
	if has.has("SCALING_3D_MODE_FSR3"): o.append(7)
	if has.has("SCALING_3D_MODE_DLSS") and OS.has_feature("windows") and Engine.has_singleton("Streamline") and "NVIDIA" in RenderingServer.get_video_adapter_name().to_upper(): o.append(6)
	return o
static func nv_frames() -> bool: var r := RegEx.create_from_string("RTX\\s*(PRO\\s*)?[4-9]0\\d0"); return r.search(RenderingServer.get_video_adapter_name().to_upper()) != null
static func can_make_frames(vp: Viewport) -> bool: return "frame_generation" in vp and ups().size() > 2
static func halve(w: Node3D) -> void:   # two pictures at once: shorter shadows, no working mirrors
	Cabin.mirrors = false
	for n in w.get_children():
		if n is DirectionalLight3D: n.directional_shadow_mode = mini(n.directional_shadow_mode, 1) as DirectionalLight3D.ShadowMode; n.directional_shadow_max_distance *= 0.6
		if n is WorldEnvironment: n.environment.ssr_enabled = false; n.environment.sdfgi_enabled = false; n.environment.ssil_enabled = false
static func apply(w: Node3D, vp: Viewport) -> void:
	var q: int = d.quality; var phone := OS.has_feature("mobile"); var desk := RenderingServer.get_current_rendering_method() == "forward_plus"; var gen: bool = d.frames and can_make_frames(vp)
	if not phone and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if d.vsync or gen else DisplayServer.VSYNC_DISABLED); var want := DisplayServer.WINDOW_MODE_FULLSCREEN if d.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want: DisplayServer.window_set_mode(want)
	Cabin.mirrors = q > 0 and not phone
	if desk:
		var u := ups(); var up: int = d.up if u.has(d.up) and d.up else (6 if u.has(6) else 2 if q == 2 else 1)   # FSR 1 is about 3 ms cheaper than FSR 2
		if gen and not (up == 6 and nv_frames()): up = 7   # NVIDIA makes frames on RTX 40 and later only; AMD's way works on every card
		vp.use_taa = false; vp.scaling_3d_mode = up as Viewport.Scaling3DMode; vp.scaling_3d_scale = ([0.60, 0.74, 0.85] if up == 1 else [0.50, 0.59, 0.67])[q]
		vp.fsr_sharpness = 0.35; vp.screen_space_aa = (Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_SMAA) if up == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
		if "frame_generation" in vp: vp.set("frame_generation", gen)
	else: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = [0.55, 0.72, 0.90][q]; vp.use_taa = false; vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X][q]
	vp.mesh_lod_threshold = ([3.5, 2.0, 1.2] if desk else [6.0, 4.0, 2.5])[q]
	RenderingServer.directional_shadow_atlas_set_size(([2048, 4096, 4096] if desk else [1024, 2048, 2048])[q], true); RenderingServer.directional_soft_shadow_filter_set_quality(([1, 2, 3] if desk else [0, 1, 2])[q])
	RenderingServer.environment_set_ssao_quality([0, 1, 2][q], true, 0.5, 2, 50, 300)
	if phone: Engine.max_fps = [30, 45, 60][q]
	if not w: return
	for n in w.get_children():
		if n.has_meta("swap"): n.visibility_range_begin = n.get_meta("swap") * [0.45, 0.65, 1.0][q]
		# what never ends (all but the skyline, which throws no shadow) stops in the haze on the lighter levels
		if n is GeometryInstance3D and (n.has_meta("endless") or n.visibility_range_end == 0.0 and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON): n.set_meta("endless", true); n.visibility_range_end = [1400.0, 1900.0, 0.0][q]
		if n is WorldEnvironment:
			var e: Environment = n.environment; e.sdfgi_enabled = desk and q == 2 and d.gi; e.sdfgi_cascades = 4; e.ssr_enabled = desk and q == 2; e.ssr_max_steps = 40; e.ssao_enabled = desk and q == 2; e.ssil_enabled = desk and q == 2 and d.gi; e.glow_enabled = desk or q > 0
			e.ambient_light_energy = 1.0 if e.sdfgi_enabled else 0.85
		if n is DirectionalLight3D: n.directional_shadow_max_distance = ([80, 100, 180] if desk else [45, 70, 110])[q]; n.directional_shadow_mode = ([0, 0, 2] if desk else [0, 0, 1])[q]; n.shadow_enabled = desk or q > 0
