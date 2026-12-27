class_name Prefs
# Saved choices and picture quality.
static var save_off := false
const FILE := "user://settings.cfg"
static var d := {"quality": 2, "name": "", "car": "evo9", "paint": 0, "car2": "e36", "paint2": 1, "rivals": 5, "traffic": 1, "level": 1, "mate": true, "volume": 0.8, "music": 0.5, "fps": false, "full": true, "vsync": true}
const LEVELS := ["خفيف", "متوسط", "عالي", "أقصى حاجة"]
const CROWD := [35, 60, 85]
static func read() -> void:
	var c := ConfigFile.new()
	if OS.has_feature("mobile"): d.quality = 0; d.traffic = 0; d.rivals = 3
	if c.load(FILE) == OK:
		for k in d: d[k] = c.get_value("s", k, d[k])
	if not Garage.SPECS.has(d.car): d.car = "evo9"
	if not Garage.SPECS.has(d.car2): d.car2 = "e36"
static func save() -> void:
	if save_off: return
	var c := ConfigFile.new()
	for k in d: c.set_value("s", k, d[k])
	c.save(FILE)
static func sound() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, d.volume))); var i := AudioServer.get_bus_index("Music")
	if i > 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, d.music * 0.5)))
static func apply(w: Node3D, vp: Viewport) -> void:
	var q: int = d.quality; var phone := OS.has_feature("mobile"); var desk := RenderingServer.get_current_rendering_method() == "forward_plus"
	if not phone and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if d.vsync else DisplayServer.VSYNC_DISABLED); var want := DisplayServer.WINDOW_MODE_FULLSCREEN if d.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want: DisplayServer.window_set_mode(want)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if desk and q > 0 else Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = [0.60, 0.59, 0.67, 1.0][q] if desk else [0.62, 0.75, 0.9, 1.0][q]; vp.use_taa = desk and q == 0; vp.mesh_lod_threshold = [4.0, 2.5, 1.5, 1.0][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true); RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 3, 4][q])
	if not w: return
	for n in w.get_children():
		if n is WorldEnvironment:
			var e: Environment = n.environment; e.sdfgi_enabled = desk and q >= 2; e.sdfgi_cascades = 4 if q < 3 else 5; e.ssr_enabled = desk and q >= 2; e.ssr_max_steps = 40 if q < 3 else 96; e.ssao_enabled = desk and q >= 1; e.ssil_enabled = desk and q >= 3; e.glow_enabled = desk or q > 0
			e.ambient_light_energy = 1.0 if e.sdfgi_enabled else 0.75
		if n is DirectionalLight3D: n.directional_shadow_max_distance = [90, 150, 200, 260][q]; n.directional_shadow_mode = [1, 2, 2, 2][q]
