extends Node
# Turns the downloaded car files into one common form: metres, nose to -z, tyres on y 0, four separate wheels,
# one mesh per part with our own materials and automatic levels of detail. Saves assets/cars/<name>.scn
# turn: degrees; len: real length; paint: material(s) that carry the body colour; tex 2 = colour lives in the texture
const CARS := {
	"id6": {"axles": [-1.533, 0.371, 1.432, 0.371, 0.79, 0.15], "own": "^inner_", "steer": [Vector3(-0.365, 1.113, -0.538), 0.31, 0.18], "thin": 170000, "turn": 180, "len": 4.876, "paint": "^carpaint$", "mode": 1, "glass": "^glass$", "brake": "zzz"},
	"k4": {"rims": true, "erase": ["nameplate", AABB(Vector3(-0.3, 0.38, 2.0), Vector3(0.6, 0.28, 0.4))], "lim": 1024, "lim_in": 512, "own": "seat|leather|roof|spkr|dash|console|pedal|heater|driving|audio|str wheel|charge|room lamp|dr btn", "thin": 170000, "turn": -90, "len": 4.44, "paint": "^carpaint", "mode": 1, "glass": "^glass", "brake": "RL 1|clear red"},
	"octpro": {"rims": true, "own": "^inner_|^chair", "turn": 180, "len": 4.753, "paint": "^carpaint$", "mode": 1, "glass": "default.007|black_glass", "brake": "zzz"},
	"tiggo8": {"rims": true, "erase": ["texture_map", AABB(Vector3(-0.24, 0.94, 2.2), Vector3(0.48, 0.20, 0.3)), AABB(Vector3(-0.24, 0.46, -2.5), Vector3(0.48, 0.20, 0.4))], "own": "", "turn": 180, "len": 4.722, "paint": "^carpaint$", "mode": 1, "glass": "^windows$|^d_glass$", "brake": "^material$"},
	"octrs": {"axles": [-1.44, 0.33, 1.24, 0.33, 0.77, 0.15], "srgb": true, "own": "^interior$", "thin": 190000, "turn": 180, "len": 4.702, "paint": "^body$", "mode": 1, "glass": "^glass$|^d_glass$", "brake": "r_glass|^material$|r_lights"},
	"oct24": {"rims": true, "own": "^i_|stitch|leather|text_ui|texts_tex|screen|carpet", "drop": "^stitch", "thin": 170000, "thin_in": 110000, "cols_in": {"screen|ambient": [Color(0.25, 0.25, 0.25), 0.3, 0.0]}, "turn": -90, "len": 4.698, "paint": "carpaint", "mode": 1, "glass": "^e_glass.004$|e_glass_darken", "brake": "e_glass_red|e_light_rear"},
	"leon": {"rims": true, "srgb": true, "own": "", "thin": 200000, "thin_in": 110000, "turn": 180, "len": 4.398, "paint": "^body$", "mode": 1, "glass": "^glasss$|glass_black", "brake": "glassred|red_light"},
	"formentor": {"axles": [-1.339, 0.342, 1.321, 0.342, 0.779, 0.15], "weld": true, "sew": 0.9, "own": "", "thin": 200000, "thin_in": 110000, "turn": 180, "len": 4.450, "paint": "^material.010$", "mode": 1, "glass": "^material.001$|^material.028$", "brake": "^material.011$|^material.013$"},
	"lacetti": {"rims": true, "drop": "^aerials$", "own": "", "steer_r": 0.16, "steer_min": 8.5, "turn": 180, "len": 4.50, "paint": "material.006", "mode": 1, "glass": "^material14$|^material4$", "brake": "^material8$"},
	"lanosh": {"rims": true, "wind": true, "lim": 1024, "lim_in": 512, "own": "salon|interior", "thin": 180000, "turn": 180, "len": 4.237, "paint": "car_paint", "mode": 1, "glass": "transparent_glass", "brake": "lanos_stop|lanos_gaby|lanos_pov|lanos_revers", "drop": "^material_0$|^glass$"},
	"p508": {"rims": true, "weld": true, "sew": 0.88, "doubled": true, "wind": true, "drop": "calipers_|rims_[0-9]|^material$", "thin": 200000, "turn": 180, "len": 4.75, "hollow": 0.99, "paint": "carpaint", "mode": 1, "glass": "pse_windows$", "brake": "brakelightsglass|brakelightsmain"},
	"p508gt": {"rims": true, "bones": true, "crop": "^carpaint$", "steer_min": 12.0, "own": "", "thin": 200000, "thin_in": 110000, "turn": 180, "len": 4.75, "paint": "^carpaint$", "mode": 1, "glass": "^glass$", "brake": "taillight"},
	"accent": {"rims": true, "own": "", "thin": 190000, "thin_in": 110000, "turn": 0, "len": 4.37, "paint": "^body$", "mode": 1, "glass": "vehglass.00|^glass$", "brake": "^vehicle_vehglass$|lightsemissive.006"},
	"w204": {"weld": true, "axles": [-1.535, 0.32, 1.245, 0.32, 0.76, 0.15], "crop": "^.11$", "thin": 190000, "turn": 180, "len": 4.591, "hollow": 0.99, "paint": "^.11$", "mode": 1, "glass": "window glass|^.8$", "brake": "^.14$|tail lights"},
	"f30": {"rims": true, "weld": true, "drop": "^lens$", "own": "^seat$|^trim$|^mirror_in$", "thin": 230000, "thin_in": 110000, "turn": 0, "len": 4.67, "paint": "^paint", "mode": 1, "glass": "^glass$", "brake": "^redlens$"},
	"f80": {"rims": true, "weld": true, "drop": "^lens$", "own": "^seat$|^trim$|^mirror_in$", "thin": 230000, "thin_in": 110000, "turn": 0, "len": 4.67, "paint": "^paint", "mode": 1, "glass": "^glass$", "brake": "^redlens$"},
	"evo9": {"hollow": 0.99, "turn": 180, "len": 4.49, "paint": "Body_Paint", "mode": 1, "lamp": "Lights"},
	"lancermid": {"hollow": 1.11, "turn": 180, "len": 4.62, "paint": "^Material.001$", "mode": 1},
	"e36": {"hollow": 0.99, "turn": 180, "len": 4.43, "paint": "CarPaint|MainColor", "mode": 1, "drop": "Scene"},
	"logan": {"clean": [-0.06, 0.12, 0.12, 0.26, 0.30], "hollow": 1.24, "flap": true, "turn": 180, "len": 4.25, "paint": "Kuzov", "mode": 2, "gain": 1.7},
	"vaz2104": {"clean": [0.50, 0.96, 0.13, 0.045], "rims": true, "hollow": 0.99, "turn": 180, "len": 4.12, "paint": "Body", "mode": 2, "gain": 1.7},
	"lada2107b": {"trim": true, "hollow": 0.99, "turn": 180, "len": 4.15, "paint": "car_paint", "mode": 1},
	"w124": {"hollow": 0.99, "turn": 180, "len": 4.66, "paint": "CarPaint", "mode": 1},
	"corolla80": {"trim": true, "tyres": true, "hollow": 0.99, "turn": 180, "len": 4.14, "paint": "^body", "mode": 1},
	"tucson": {"trim": true, "rims": true, "hollow": 1.03, "turn": 180, "len": 4.475, "paint": "varnish", "mode": 1, "glass": "^glass$", "brake": "brakelights_red", "inner": "sits_leather|interior|^panel$"},
	"duster": {"trim": true, "hollow": 1.05, "turn": 180, "len": 4.315, "paint": "varnish", "mode": 1, "glass": "^glass$", "brake": "brakelights_red", "inner": "sits_leather|interior|^panel$"},
	"sportage": {"trim": true, "hollow": 1.13, "turn": 180, "len": 4.44, "paint": "ethihad", "mode": 1, "glass": "window_glass", "brake": "^Translucent_Glass_Gray$", "drop": "edge_color", "inner": "Interior_8"},
	"sentra": {"trim": true, "rims": true, "hollow": 0.99, "turn": -90, "len": 4.625, "paint": "008008136_3", "mode": 1, "glass": "006134006_10", "brake": "028089177_14"},
	"x5m": {"srgb": true, "flip": true, "inward": true, "hollow": 1.06, "turn": 180, "len": 4.94, "paint": "Marina_Bay", "mode": 1, "glass": "^Windows$", "brake": "Color_A07|Color_A08", "drop": "edge_color|^material$|HeadLights_Glass|^Lights$", "inner": "^Interior|jean_blue"},
	"fortuner": {"srgb": true, "flip": true, "inward": true, "hollow": 1.10, "turn": 180, "len": 4.795, "paint": "frontDoor_L_010|parts16SG", "mode": 1, "glass": "parts10SG", "brake": "polySurface3216", "drop": "edge_color|^material$"},
	"aveo": {"hollow": 0.99, "turn": 180, "len": 4.31, "paint": "^body$", "mode": 3, "glass": "galss"},
	"mazda3": {"rims": true, "copy": true, "hollow": 0.99, "turn": 180, "len": 4.58, "paint": "^material$", "mode": 1, "glass": "material_16|Material.001", "brake": "Material.019"},
	"p3008": {"rims": true, "auto": true, "turn2": 183.0, "hollow": 1.04, "turn": 180, "len": 4.447, "paint": "CarPaint", "mode": 1, "glass": "Material.007|Material.012", "brake": "Material.021|Material.lar"},
	"swift": {"trim": true, "rims": true, "by_normal": true, "hollow": 1.12, "turn": 0, "len": 3.695, "paint": "body_color", "mode": 1, "glass": "^glass", "brake": "chrome2", "drop": "HL_glass", "inner": "^interior|^a_0|speed"},
	"gclass": {"hollow": 1.05, "turn": 180, "len": 4.66, "paint": "Material.001|Material.007", "mode": 1, "glass": "Material.004|Material.005", "brake": "Material.013|Material.012"},
	"carens": {"tyres": true, "goal": 260000, "lim": 4096, "clear": "headlens|rearred", "axles": [-1.290, 0.330, 1.375, 0.330, 0.735, 0.16], "hollow": 1.07, "turn": 180, "len": 4.545, "paint": "bodypaint", "mode": 4, "gain": 3.6, "glass": "carglass", "brake": "rearred"},
	"cerato": {"tyres": true, "goal": 60000, "axles": [-1.335, 0.326, 1.284, 0.326, 0.765, 0.13], "hollow": 1.0, "turn": 180, "len": 4.53, "paint": "bodypaint", "mode": 4, "gain": 1.25, "glass": "carglass", "brake": "rearred"},
	"corolla22": {"goal": 60000, "hollow": 0.99, "turn": 180, "len": 4.63, "paint": "Paint_Color", "mode": 1, "glass": "^Index_0_2$", "brake": "zzz"},
	"elantra": {"rims": true, "backs": "ff1b1b1b|ff000000", "lining": "ff1f1f1f", "hollow": 0.99, "turn": 180, "len": 4.55, "paint": "ffaae3ff", "mode": 1, "glass": "99252525", "brake": "662d2d2d|ff950004|ffc40005|vehiclelights128", "inner": "ff171717|ff979797", "cols": {"662d2d2d": [Color(0.42, 0.012, 0.012), 0.12, 0.0], "ff1f1f1f": [Color(0.045, 0.045, 0.048), 0.5, 0.0]}},
	"xlv": {"srgb": true, "thin": 230000, "hollow": 1.12, "turn": 180, "len": 4.202, "long": [1.72, 2.02, 0.85, 1.80, 1.02, 0.238], "paint": "^tivoli23_spadie$", "mode": 1, "glass": "translucent_glass_gray", "brake": "auto_11|auto_21", "cols": {"auto_3": [Color(0.05, 0.05, 0.053), 0.62, 0.0]}},
	"elantra10": {"goal": 60000, "lim": 4096, "clear": "headlens|rearred|glossblack|badge|reflector|amber", "axles": [-1.3635, 0.322, 1.2975, 0.322, 0.738, 0.125], "turn": 0, "len": 4.505, "paint": "bodypaint", "mode": 4, "gain": 3.6, "glass": "carglass", "brake": "rearred|heart"},
	"fiesta": {"goal": 60000, "lim": 4096, "clear": "headlens|rearred|glossblack|badge|reflector|amber", "axles": [-1.1905, 0.306, 1.337, 0.306, 0.672, 0.125], "turn": 0, "len": 3.969, "paint": "bodypaint", "mode": 4, "gain": 3.6, "glass": "carglass", "brake": "rearred|heart"},
	"corolla20": {"goal": 60000, "lim": 4096, "clear": "headlens|rearred|glossblack|badge|reflector|amber", "axles": [-1.3456, 0.323, 1.325, 0.323, 0.768, 0.125], "turn": 0, "len": 4.63, "paint": "bodypaint", "mode": 4, "gain": 3.6, "glass": "carglass", "brake": "rearred|heart"},
	"jact5": {"twin": "^auto_3$", "outer": "^auto_3$", "slim": "default_001|lightcyan", "tread": "color_m09", "backs": "color_m09", "on": "color_e08", "under": 9.0, "erase2": [["color_e08|default_001", AABB(Vector3(-0.94, 0.02, 1.14), Vector3(0.36, 0.60, 0.52)), AABB(Vector3(0.58, 0.02, 1.14), Vector3(0.36, 0.60, 0.52))]], "erase": ["color_a08", AABB(Vector3(-2, -1, 0), Vector3(4, 2.0, 4)), AABB(Vector3(-0.41, -1, 0), Vector3(0.82, 4, 4))], "axles": [-1.206, 0.356, 1.401, 0.350, 0.779, 0.15], "thin": 210000, "hollow": 1.05, "turn": 0, "len": 4.325, "paint": "color_e08", "mode": 1, "glass": "^auto_3$", "brake": "color_a08|translucent_glass", "cols": {"color_a08|translucent_glass": [Color(0.42, 0.012, 0.016), 0.10, 0.0], "color_m09": [Color(0.022, 0.022, 0.024), 0.58, 0.0], "default_001": [Color(0.62, 0.63, 0.65), 0.22, 0.85], "lightcyan": [Color(0.80, 0.82, 0.84), 0.12, 0.9]}},
	"jacs3": {"tyres": true, "goal": 60000, "lim": 4096, "clear": "headlens|rearred|glossblack|badge|reflector|amber|decal", "axles": [-1.2815, 0.3155, 1.2905, 0.3155, 0.724, 0.135], "turn": 0, "len": 4.325, "paint": "bodypaint", "mode": 4, "gain": 3.6, "glass": "carglass", "brake": "rearred|heart"},
	"sunny13": {"tyres": true, "goal": 60000, "lim": 4096, "clear": "headlens|rearred|glossblack|badge|reflector|amber|decal", "axles": [-1.262, 0.2906, 1.244, 0.2906, 0.690, 0.118], "turn": 0, "len": 4.47, "paint": "bodypaint", "mode": 4, "gain": 3.6, "glass": "carglass", "brake": "rearred|heart"},
	"sunny16": {"rims": true, "thin": 190000, "hollow": 1.0, "turn": 180, "len": 4.505, "paint": "^carpaint$", "mode": 1, "glass": "windowglass|clearglass", "brake": "redglass", "inner": "^interior$", "cols": {"redglass": [Color(0.42, 0.012, 0.016), 0.10, 0.0], "^black$": [Color(0.030, 0.030, 0.032), 0.62, 0.0], "^chrome$": [Color(0.70, 0.71, 0.73), 0.14, 0.95], "^material$": [Color(0.62, 0.63, 0.65), 0.30, 0.7], "mattemetal": [Color(0.45, 0.45, 0.46), 0.45, 0.6]}},
	"sunny17": {"rims": true, "thin": 190000, "hollow": 1.13, "turn": 180, "len": 4.492, "paint": "carpaint", "mode": 1, "glass": "windowglass|clearglass", "brake": "redglass", "inner": "2015interior_|lcd0|sews", "erase": ["chrome1|2015black1", AABB(Vector3(-0.74, 0.72, 1.95), Vector3(0.40, 0.20, 0.5))], "cols": {"redglass": [Color(0.42, 0.012, 0.016), 0.10, 0.0], "chrome1": [Color(0.66, 0.67, 0.69), 0.16, 0.95], "2015black1": [Color(0.022, 0.022, 0.024), 0.58, 0.0]}},
	"punto": {"clean": [-0.06, 0.17, 0.14, 0.26, 1.0, [Rect2(0.80, 0.03, 0.19, 0.24), Rect2(0.655, 0.47, 0.255, 0.22)]], "rims": true, "hollow": 1.26, "turn": 180, "len": 3.77, "paint": "gt_body", "mode": 2, "gain": 1.7, "glass": "gt_windows", "brake": "zzz", "drop": "gt_shadow|gt_license"},
	"golf4": {"rims": true, "hollow": 0.98, "turn": 180, "len": 4.15, "paint": "^paint2$", "mode": 1, "glass": "^glass$|glasstinted|glassblack|glassheater", "brake": "taillightred|^glasstaillight$|taillightinside|redstripes", "drop": "(?i)glassheadlight|license", "inner": "^seat$"},
	"astra": {"rims": true, "hollow": 1.03, "turn": 180, "len": 4.466, "paint": "bodypaint", "mode": 1, "glass": "^glass$|windshilds", "brake": "red_glass|red_chrome", "drop": "20_-_Default22"},
	"lc200": {"trim": true, "axles": [-1.534, 0.405, 1.305, 0.405, 0.80, 0.165], "hollow": 1.1, "turn": 180, "len": 4.95, "paint": "^body$", "mode": 1, "glass": "^windows$|1572|tinted_window", "brake": "1409|1400|1410|1460|1567", "drop": "edge_color|^material_0$", "twice": "tinted_window"},
	"w212": {"hollow": 0.97, "turn": 0, "len": 4.88, "paint": "mat_body", "mode": 1, "glass": "^mat_glass$", "brake": "mat_lights_glass2", "inner": "mat_leather|mat_inside|mat_salon"},
	"trackhawk": {"hollow": 1.1, "turn": 180, "len": 4.82, "paint": "^body$", "mode": 1, "glass": "^vitre$|^vitre_ar$", "brake": "feux_rouge|feux_stop|feux_red", "inner": "interieur", "drop": "Phare_vitre|Motor"},
	"amggt": {"auto": true, "hollow": 0.95, "turn": 0, "turn2": 181.34, "steered": true, "back": 0.30, "axles": [-1.38, 0.335, 1.26, 0.335, 0.84, 0.16], "len": 4.546, "paint": "^material.001$", "mode": 1, "inner": "^material.004$", "glass": "^material$", "brake": "^material.014$|^material.034$", "drop": "^Material.035$"},
	"p930": {"hollow": 0.95, "turn": 180, "len": 4.29, "paint": "^material.001$", "mode": 1, "glass": "^material.014$", "brake": "^material.006$"},
	"w222": {"drop": "^inner$|chair|screen|light_glass", "turn": 180, "len": 5.12, "paint": "^material$", "mode": 2, "gain": 11.0, "dark": true, "tyres": true, "goal": 14000},
	"e90": {"turn": 180, "len": 4.52, "paint": "material_0", "mode": 1, "dark": true},
	"kamaz": {"glass": "^.011$", "brake": "zzz", "axles": [-2.65, 0.52, 2.25, 0.0, 0.98, 0.20], "turn": 180, "len": 7.6, "paint": "^material$", "mode": 1, "dark": true},
	"dump": {"axles": [-2.6, 0.52, 2.5, 0.0, 0.96, 0.30], "turn": 180, "len": 8.0, "paint": "", "mode": 0, "dark": true},
	"tanker": {"turn": 180, "goal": 26000, "axles": [-2.35, 0.40, 2.3, 0.0, 0.89, 0.18], "len": 7.4, "paint": "", "mode": 0, "dark": true},
	"sprinter2": {"turn": 180, "len": 5.9, "paint": "zz", "mode": 1, "dark": true},
	"amarok": {"drop": "Seats|Interior|Shades|Cutter", "turn": 180, "len": 5.25, "paint": "Silver_paint", "mode": 1, "dark": true, "glass": "Windshield|^Glass$", "brake": "Tail_lights"},
	"p504": {"drop": "DrivWheel|^bord$", "turn": 90, "len": 4.8, "paint": "^metal$", "mode": 1, "dark": true, "glass": "^glass$", "brake": "backRedLight"},
	"etalon": {"turn": 0, "goal": 24000, "len": 6.2, "paint": "yellow", "mode": 1, "dark": true, "drop": "Extinguisher|ruchki", "brake": "red_lamp", "cols": {"^metal": [Color(0.10, 0.10, 0.11), 0.6, 0.4], "rubber": [Color(0.03, 0.03, 0.03), 0.9, 0.0], "white": [Color(0.8, 0.8, 0.8), 0.4, 0.0], "material|box": [Color(0.16, 0.16, 0.17), 0.7, 0.0]}},
	"passatb3": {"turn": 180, "len": 4.57, "paint": "", "mode": 1},
	"hiace": {"turn": 180, "len": 4.43, "paint": "mat", "mode": 1, "van": true},
	"hilux": {"turn": 0, "len": 5.26, "paint": "01_-_Default", "mode": 1},
	"bus": {"turn": 90, "len": 11.0, "paint": "", "mode": 0},
	"garbage": {"file": "civil", "turn": 0, "auto": true, "len": 8.2, "only": "garbagetruck|optics_tex_1$", "paint": "", "mode": 0},
	"ambulance": {"file": "civil", "turn": 0, "auto": true, "len": 6.4, "only": "ambulance|decals_tex$|glass_tex$|optics_tex$", "paint": "", "mode": 0},
}
const OWN := preload("res://tools/own_inside.gd")
const SOLID := preload("res://shaders/car.gdshader")
const WHEEL := preload("res://shaders/car_wheel.gdshader")
const GLASS := preload("res://shaders/car_glass.gdshader")
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var names := a if a.size() else PackedStringArray(CARS.keys())
	for n in names: if CARS.has(n): build(n, CARS[n])
	get_tree().quit()
func area(v: PackedVector3Array, q: PackedInt32Array) -> float:
	var t := 0.0
	for k in range(0, q.size() - 2, 3): t += (v[q[k + 1]] - v[q[k]]).cross(v[q[k + 2]] - v[q[k]]).length() * 0.5
	return t
func rx(s: String) -> RegEx:
	var r := RegEx.new(); r.compile("(?i)" + s); return r
func build(name_: String, o: Dictionary) -> void:
	var t0 := Time.get_ticks_msec(); var d := GLTFDocument.new(); var st := GLTFState.new()
	d.append_from_file("res://assets/cars/src/%s.glb" % o.get("file", name_), st); var root: Node3D = d.generate_scene(st); add_child(root)
	var only := rx(o.get("only", ".*")); var drop := rx(o.get("drop", "^$zz")); var turn := Basis(Vector3.UP, deg_to_rad(o.turn))
	var parts := []; var box := AABB(); var first := true
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(s); var mn := mt.resource_name if mt else ""
			if not only.search(mn) or (o.has("drop") and drop.search(mn)): continue
			if m.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: continue
			var ar := m.mesh.surface_get_arrays(s); var x := Transform3D(turn, Vector3.ZERO) * m.global_transform; var v: PackedVector3Array = x * (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			if o.has("bones") and m.skin and ar[Mesh.ARRAY_BONES]:   # a file whose parts hang on bones: every corner goes where its heaviest bone holds it
				var sk: Skeleton3D = m.get_node(m.skeleton); var hold := []; var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var per: int = bo.size() / v.size(); var sn: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]; var sv: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				for b_ in m.skin.get_bind_count():
					var bn: int = m.skin.get_bind_bone(b_); bn = sk.find_bone(m.skin.get_bind_name(b_)) if bn < 0 else bn; hold.append(sk.global_transform * sk.get_bone_global_pose(bn) * m.skin.get_bind_pose(b_))
				for i in v.size():
					var hb := 0
					for q in per: if we[i * per + q] > we[i * per + hb]: hb = q
					var hx_: Transform3D = hold[bo[i * per + hb]]; v[i] = turn * (hx_ * sv[i]); sn[i] = (hx_.basis * sn[i]).normalized()
				ar[Mesh.ARRAY_NORMAL] = sn; x = Transform3D(turn, Vector3.ZERO)
			var nb := x.basis.inverse().transposed(); var nn := PackedVector3Array(); nn.resize(v.size()); var src: PackedVector3Array = ar[Mesh.ARRAY_NORMAL] if ar[Mesh.ARRAY_NORMAL] else PackedVector3Array()
			for i in v.size(): nn[i] = (nb * src[i]).normalized() * (-1.0 if o.has("inward") else 1.0) if src.size() else Vector3.UP
			var idx: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			var bad := 0
			for i in nn.size(): bad += int(not (nn[i].length() > 0.5))
			if bad > 0:   # a file without usable normals: make round ones from the triangles
				var sums := {}; var fl_: float = -1.0 if (x.basis.determinant() < 0) != o.get("flip", false) else 1.0
				for i in range(0, idx.size() - 2, 3):
					var fn := (v[idx[i + 2]] - v[idx[i]]).cross(v[idx[i + 1]] - v[idx[i]]) * fl_
					for q in 3: var key_ := Vector3i(v[idx[i + q]] * 2000.0); sums[key_] = sums.get(key_, Vector3.ZERO) + fn
				for i in v.size():
					if not (nn[i].length() > 0.5): nn[i] = (sums.get(Vector3i(v[i] * 2000.0), Vector3.UP) as Vector3).normalized()
				print("normals made for ", mn, " ", bad, " of ", nn.size())
			parts.append({"v": v, "n": nn, "u": ar[Mesh.ARRAY_TEX_UV], "i": idx, "m": mt, "flip": (x.basis.determinant() < 0) != o.get("flip", false)})
			for q in v: box = AABB(q, Vector3.ZERO) if first else box.expand(q); first = false
	if o.has("crop"):   # loose wheels beside the car, stray specks far away: only what lies round this material stays
		var cb := AABB(); var f1 := true
		for p in parts:
			if rx(o.crop).search(p.m.resource_name): for j: int in p.i: cb = AABB(p.v[j], Vector3.ZERO) if f1 else cb.expand(p.v[j]); f1 = false
		cb = AABB(cb.position - cb.size * Vector3(0.14, 0.35, 0.03), cb.size * Vector3(1.28, 1.5, 1.06)); first = true; var gone := 0
		for p in parts:
			var keep := PackedInt32Array()
			for i in range(0, p.i.size() - 2, 3):
				if cb.has_point(p.v[p.i[i]]) and cb.has_point(p.v[p.i[i + 1]]) and cb.has_point(p.v[p.i[i + 2]]): keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]])
				else: gone += 1
			p.i = keep
			for j in keep: box = AABB(p.v[j], Vector3.ZERO) if first else box.expand(p.v[j]); first = false
		print("  cropped ", gone, " box ", box)
	if o.has("doubled"):   # every sheet is in the file twice, back to back: the first one stays
		var twins := 0
		for p in parts:
			var seen := {}; var keep := PackedInt32Array()
			for i in range(0, p.i.size() - 2, 3):
				var k3 := [Vector3i((p.v[p.i[i]] / box.size.z * 50000.0).round()), Vector3i((p.v[p.i[i + 1]] / box.size.z * 50000.0).round()), Vector3i((p.v[p.i[i + 2]] / box.size.z * 50000.0).round())]; k3.sort()
				if seen.has(k3): twins += 1
				else: seen[k3] = true; keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]])
			p.i = keep
		print("  twins ", twins)
	if o.has("outward"):   # whole panels the file has inside out
		for p in parts:
			if not rx(o.outward).search(p.m.resource_name): continue
			var sum := 0.0; var mid := box.get_center()
			for i in range(0, p.i.size() - 2, 3):
				var m_: Vector3 = (p.v[p.i[i]] + p.v[p.i[i + 1]] + p.v[p.i[i + 2]]) / 3.0; sum += (p.v[p.i[i + 1]] - p.v[p.i[i]]).cross(p.v[p.i[i + 2]] - p.v[p.i[i]]).length() * (p.n[p.i[i]] + p.n[p.i[i + 1]] + p.n[p.i[i + 2]]).normalized().dot(((m_ - mid) / box.size).normalized())
			print("  panel ", p.i.size() / 3, " looks out ", snappedf(sum, 0.01))
			if sum < 0.0: for i in p.n.size(): p.n[i] = -p.n[i]
	if o.has("wind"):   # panels whose triangles run the wrong way round for their own normals show their dark back: turned
		var turned_ := 0
		for p in parts:
			for i in range(0, p.i.size() - 2, 3):
				var a_: int = p.i[i]; var b_: int = p.i[i + 1]; var c_: int = p.i[i + 2]; var up_: float = (p.v[c_] - p.v[a_]).cross(p.v[b_] - p.v[a_]).dot(p.n[a_] + p.n[b_] + p.n[c_])
				if up_ != 0.0 and (up_ > 0.0) == p.flip: p.i[i + 1] = c_; p.i[i + 2] = b_; turned_ += 1
		print("  turned round ", turned_)
	for er: Array in ([o.erase] if o.has("erase") else []) + o.get("erase2", []):   # lettering that is not on the Egyptian car, second sheets under the paint: [material, boxes in metres of the finished car...]
		var f_: float = o.len / box.size.z; var from := Vector3(box.get_center().x, box.position.y, box.get_center().z); var gone := 0
		for p in parts:
			if not rx(er[0]).search(p.m.resource_name): continue
			var keep := PackedInt32Array()
			for i in range(0, p.i.size() - 2, 3):
				if er.slice(1).any(func(bx: AABB) -> bool: return range(3).all(func(q: int) -> bool: return bx.has_point((p.v[p.i[i + q]] - from) * f_))): gone += 1
				else: keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]])
			p.i = keep
		print("  erased ", gone)
	if o.has("outer"):   # window glass drawn as two sheets back to back: only the one that looks out stays
		for p in parts:
			if not rx(o.outer).search(p.m.resource_name): continue
			var keep := PackedInt32Array(); var mid := box.get_center()
			for i in range(0, p.i.size() - 2, 3):
				if (p.n[p.i[i]] + p.n[p.i[i + 1]] + p.n[p.i[i + 2]]).dot((p.v[p.i[i]] + p.v[p.i[i + 1]] + p.v[p.i[i + 2]]) / 3.0 - mid) > 0.0:
					var right_: bool = ((p.v[p.i[i + 2]] - p.v[p.i[i]]).cross(p.v[p.i[i + 1]] - p.v[p.i[i]]).dot(p.n[p.i[i]]) > 0.0) != p.flip   # some panes have half their triangles turned over
					keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]] if right_ else [p.i[i], p.i[i + 2], p.i[i + 1]])
			print("  outer sheet ", p.i.size() / 3, " -> ", keep.size() / 3); p.i = keep
	if o.has("twin"):   # broken side windows on the right: the left ones, mirrored, instead
		var mid_x := box.get_center().x; var add := []
		for p in parts:
			if not rx(o.twin).search(p.m.resource_name): continue
			var keep := PackedInt32Array(); var t_ := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "i": PackedInt32Array(), "m": p.m, "flip": p.flip}
			for i in range(0, p.i.size() - 2, 3):
				var x_: float = (p.v[p.i[i]].x + p.v[p.i[i + 1]].x + p.v[p.i[i + 2]].x) / 3.0 - mid_x
				if x_ > box.size.x * 0.24: continue
				keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]])
				if x_ < -box.size.x * 0.24:
					for c_ in [0, 2, 1]: var j_: int = p.i[i + c_]; t_.i.append(t_.v.size()); t_.v.append(Vector3(2.0 * mid_x - p.v[j_].x, p.v[j_].y, p.v[j_].z)); t_.n.append(p.n[j_] * Vector3(-1, 1, 1)); t_.u.append(p.u[j_] if p.u else Vector2.ZERO)
			p.i = keep
			if t_.i.size(): add.append(t_)
		parts.append_array(add); print("  mirrored panes ", add.size())
	for bk: Array in ([[o.backs, o.get("on", ".*")]] if o.has("backs") else []) + o.get("backs2", []):   # a file that has the back of every sheet as a second one in a dark colour: a dark triangle goes when all its corners lie on corners of a coloured sheet
		var there := {}; var cut := 0; var f_ := 2500.0 / box.size.z
		for p in parts:
			if not rx(bk[0]).search(p.m.resource_name) and rx(bk[1]).search(p.m.resource_name): for q: int in p.i: there[Vector3i((p.v[q] * f_).round())] = true
		var on := func(q: Vector3) -> bool:
			var lo := Vector3i((q * f_ - Vector3.ONE * 0.5).round())
			for s in 8: if there.has(lo + Vector3i(s & 1, (s >> 1) & 1, s >> 2)): return true
			return false
		for p in parts:
			if not rx(bk[0]).search(p.m.resource_name): continue
			var keep := PackedInt32Array(); var seen := {}
			for i in range(0, p.i.size() - 2, 3):
				var all_ := true
				if minf(p.v[p.i[i]].y, minf(p.v[p.i[i + 1]].y, p.v[p.i[i + 2]].y)) > box.position.y + box.size.y * o.get("under", 0.82): cut += 1; continue   # the lining just under the roof
				for c_ in 3:
					var j: int = p.i[i + c_]
					if not seen.has(j): seen[j] = on.call(p.v[j])
					all_ = all_ and seen[j]
				if all_: cut += 1
				else: keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]])
			p.i = keep
		for p in parts:   # the same lining in the colour of the trims: only the middle of the roof, the window frames stay
			if not rx(o.get("lining", "^$zz")).search(p.m.resource_name): continue
			var keep := PackedInt32Array(); var c_ := box.get_center().x
			for i in range(0, p.i.size() - 2, 3):
				var m: Vector3 = (p.v[p.i[i]] + p.v[p.i[i + 1]] + p.v[p.i[i + 2]]) / 3.0
				if m.y > box.position.y + box.size.y * 0.86 and absf(m.x - c_) < box.size.x * (0.31 if absf((p.v[p.i[i + 1]] - p.v[p.i[i]]).cross(p.v[p.i[i + 2]] - p.v[p.i[i]]).normalized().y) > 0.8 else 0.235): cut += 1
				else: keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]])
			p.i = keep
		print("  backs taken out ", cut)
	if o.has("twice"):   # a material that repeats the whole car: only what nothing else covers stays, here the glass
		var there := {}; var mid := func(p: Dictionary, i: int) -> Vector3i: return Vector3i((((p.v[p.i[i]] as Vector3) + p.v[p.i[i + 1]] + p.v[p.i[i + 2]]) / 3.0 / box.size.z * 6000.0).round())
		for p in parts: if not rx(o.twice).search(p.m.resource_name): for i in range(0, p.i.size() - 2, 3): there[mid.call(p, i)] = true
		for p in parts:
			if not rx(o.twice).search(p.m.resource_name): continue
			var keep := PackedInt32Array()
			for i in range(0, p.i.size() - 2, 3): if not there.has(mid.call(p, i)) and (p.v[p.i[i]].y + p.v[p.i[i + 1]].y) * 0.5 > box.position.y + box.size.y * 0.57: keep.append_array([p.i[i], p.i[i + 1], p.i[i + 2]])
			var home := {}; var key := func(j: int) -> Vector3i: return Vector3i((p.v[j] / box.size.z * 8000.0).round())   # whole panes only, no splinters
			for j in keep: if not home.has(key.call(j)): home[key.call(j)] = key.call(j)
			var top_of := func(k: Vector3i) -> Vector3i:
				while home[k] != k: home[k] = home[home[k]]; k = home[k]
				return k
			for i in range(0, keep.size(), 3): home[top_of.call(key.call(keep[i + 1]))] = top_of.call(key.call(keep[i])); home[top_of.call(key.call(keep[i + 2]))] = top_of.call(key.call(keep[i]))
			var area := {}
			for i in range(0, keep.size(), 3): var h: Vector3i = top_of.call(key.call(keep[i])); area[h] = area.get(h, 0.0) + (p.v[keep[i + 1]] - p.v[keep[i]]).cross(p.v[keep[i + 2]] - p.v[keep[i]]).length() * 0.5 / box.size.z / box.size.z
			p.i = PackedInt32Array()
			for i in range(0, keep.size(), 3): if area[top_of.call(key.call(keep[i]))] > 0.0024: p.i.append_array([keep[i], keep[i + 1], keep[i + 2]])
	if o.has("auto"):   # parked at an angle in the file: turn it to the narrowest outline
		var bw := 1e9; var ba := 0.0
		for a in 180:
			var e := Vector2(1, 0).rotated(deg_to_rad(a)); var lo := 1e9; var hi := -1e9
			for p in parts:
				var v: PackedVector3Array = p.v
				for i in range(0, v.size(), 5):
					var q := v[i].x * e.x + v[i].z * e.y
					lo = minf(lo, q); hi = maxf(hi, q)
			if hi - lo < bw: bw = hi - lo; ba = deg_to_rad(a)
		var R := Basis(Vector3.UP, ba + deg_to_rad(o.get("turn2", o.turn))); first = true
		for p in parts:
			p.v = Transform3D(R, Vector3.ZERO) * (p.v as PackedVector3Array); p.n = Transform3D(R, Vector3.ZERO) * (p.n as PackedVector3Array)
			for q in p.v: box = AABB(q, Vector3.ZERO) if first else box.expand(q); first = false
	var k: float = o.len / box.size.z; var c := box.get_center(); var y0 := box.position.y
	for p in parts:
		var v: PackedVector3Array = p.v
		for i in v.size(): v[i] = (v[i] - Vector3(c.x, y0, c.z)) * k
		p.v = v
	if o.has("long"):   # [z from, z to below the belt, z from, z to above it, belt height, metres]: the long body of the same car, everything behind the back wheels moves back
		var lg: Array = o.long
		for p in parts:
			var v: PackedVector3Array = p.v
			for i in v.size():
				var up := smoothstep(lg[4] - 0.10, lg[4] + 0.10, v[i].y); v[i].z += lg[5] * (clampf(inverse_lerp(lerpf(lg[0], lg[2], up), lerpf(lg[1], lg[3], up), v[i].z), 0.0, 1.0) - 0.5)
			p.v = v
		box.size.z += lg[5] / k
	var W := wheels(parts, o.len + (o.long[5] if o.has("long") else 0.0))
	if o.has("axles"):   # [z front, radius, z rear, radius, |x|, half width]: read off the file by hand; radius 0 = stays part of the body
		for q in 4: var ax: Array = o.axles; var r: float = ax[1] if q < 2 else ax[3]; W[q] = [Vector3((-1.0 if q % 2 == 0 else 1.0) * ax[4], r, ax[0] if q < 2 else ax[2]), r, ax[5]]
	if OS.get_cmdline_user_args().has("--feet"):   # where the tyres really stand
		for y in [0.03, 0.10, 0.2, 0.33]:
			for f in [-1.0, 1.0]:
				for sd in [-1.0, 1.0]:
					var a := Vector2(9, -9); var bx := Vector2(9, -9)
					for p in parts:
						for q: Vector3 in p.v:
							if absf(q.y - y) < 0.02 and q.x * sd > 0.60 and absf(q.z - f * 1.4) < 0.56: a = Vector2(minf(a.x, q.z), maxf(a.y, q.z)); bx = Vector2(minf(bx.x, q.x * sd), maxf(bx.y, q.x * sd))
					print("  feet y %.2f side %d: z %.3f..%.3f mid %.3f  x %.3f..%.3f" % [y, sd, a.x, a.y, (a.x + a.y) * 0.5, bx.x, bx.y])
	if o.has("wheel"):
		var hx: float = minf(absf(W[0][0].x), absf(W[1][0].x))
		for q in W: q[1] = o.wheel; q[0].y = o.wheel; q[0].x = signf(q[0].x) * maxf(hx, 0.76)
	if o.has("steered"):   # the file has its front wheels turned: they go, straight copies of the back ones come
		var add := []
		for p in parts:
			var v: PackedVector3Array = p.v; var idx: PackedInt32Array = p.i; var keep := PackedInt32Array(); var paint_: bool = rx(o.paint).search(p.m.resource_name) != null
			for i in range(0, idx.size() - 2, 3):
				var gone := not paint_
				for w in 2:
					gone = not paint_
					for c_ in 3:
						var q := v[idx[i + c_]] - (W[w][0] as Vector3); gone = gone and absf(q.x) < W[w][2] + 0.12 and Vector2(q.y, q.z).length() < W[w][1] * 1.04
					if gone: break
				if not gone: keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
				var back := not paint_
				if back and v[idx[i]].z > 0: for w in [2, 3]:
					back = true
					for c_ in 3: var q := v[idx[i + c_]] - (W[w][0] as Vector3); back = back and absf(q.x) < W[w][2] and Vector2(q.y, q.z).length() < W[w][1] * 1.025
					if back: add.append([p, i, W[w - 2][0] - W[w][0]]); break
			p.keep = keep
		var made := {}
		for a_ in add:
			var p: Dictionary = a_[0]; var k_ := [p.m, a_[2]]
			if not made.has(k_): made[k_] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "i": PackedInt32Array(), "m": p.m, "flip": p.flip}
			var t_: Dictionary = made[k_]
			for c_ in 3: var j: int = p.i[a_[1] + c_]; t_.i.append(t_.v.size()); t_.v.append(p.v[j] + a_[2]); t_.n.append(p.n[j]); t_.u.append(p.u[j] if p.u else Vector2.ZERO)
		for p in parts: p.i = p.keep
		parts.append_array(made.values()); print("  new front wheels ", add.size())
	if o.has("rims"): rims(parts, W, o)
	if o.has("hollow"): hollow(parts, W, box.size.y * k, o.hollow, o)
	var mine_ := {}
	if o.has("own"): mine_ = OWN.split(parts, W, box.size.y * k, o)
	# sort every triangle into the body or one of the wheels
	var out := {}
	for p in parts:
		var v: PackedVector3Array = p.v; var idx: PackedInt32Array = p.i; var hit := PackedByteArray(); hit.resize(v.size())
		var mine: PackedByteArray = p.get("rim", PackedByteArray())
		for i in v.size():
			hit[i] = 0
			for w in 4:
				var h: Array = W[w]; var q := v[i] - (h[0] as Vector3)
				if absf(q.x) < h[2] and q.y * q.y + q.z * q.z < pow(h[1] * 1.025, 2): hit[i] = w + 1; break
		var g := []; for w in 7: g.append(PackedInt32Array())
		for i in range(0, idx.size() - 2, 3):
			var w := hit[idx[i]]
			if w != hit[idx[i + 1]] or w != hit[idx[i + 2]]: w = 0
			if mine.size(): w = maxi(w, mine[idx[i]])
			if p.has("part"): w = p.part
			var fl: bool = p.flip
			if o.has("by_normal"): var a := v[idx[i]]; fl = (v[idx[i + 2]] - a).cross(v[idx[i + 1]] - a).dot(p.n[idx[i]]) < 0
			if fl: g[w].append_array([idx[i], idx[i + 2], idx[i + 1]])
			else: g[w].append_array([idx[i], idx[i + 1], idx[i + 2]])
		for w in 7:
			if g[w].is_empty(): continue
			var key := [w, p.m]
			if not out.has(key): out[key] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
			var e: Array = out[key]; var map := PackedInt32Array(); map.resize(v.size()); map.fill(-1); var off: Vector3 = W[w - 1][0] if w in [1, 2, 3, 4] else Vector3.ZERO; var uv: Variant = p.u; var tw: Transform3D = mine_.steer.affine_inverse() if w == 6 else Transform3D()
			var V: PackedVector3Array = e[0]; var N: PackedVector3Array = e[1]; var U: PackedVector2Array = e[2]; var I: PackedInt32Array = e[3]
			for j in g[w]:
				if map[j] < 0: map[j] = V.size(); V.append(tw * (v[j] - off)); N.append(tw.basis * p.n[j]); U.append(uv[j] if uv else Vector2.ZERO)
				I.append(map[j])
			out[key] = [V, N, U, I]
	if o.has("copy"):   # front wheels the file has turned and twisted: straight copies of the back ones instead
		for key in out.keys(): if key[0] in [1, 2]: out.erase(key)
		for key in out.keys(): if key[0] in [3, 4]: out[[key[0] - 2, key[1]]] = out[key].duplicate(true)
		for w in 2: W[w][1] = W[w + 2][1]; W[w][2] = W[w + 2][2]; W[w][0] = Vector3(W[w + 2][0].x, W[w + 2][0].y, (W[0][0].z + W[1][0].z) * 0.5 if w == 0 else W[0][0].z)
	if o.has("thin"):   # files made for pictures, not games: about this many triangles stay
		var all := 0; var now := 0
		var ins := 0
		for key in out: if key[0] < 5: all += out[key][3].size() / 3
		for key in out: if key[0] >= 5: ins += out[key][3].size() / 3
		for key in out:
			var e: Array = out[key]; var n0: int = e[3].size() / 3
			if n0 > 1200:
				if OS.get_cmdline_user_args().has("--areas"): print("  area ", key[0], " ", key[1].resource_name, " ", n0, " ", area(e[0], e[3]))
				if o.has("weld"):   # every triangle has corners of its own: simplifying would tear them apart, so equal corners become one
					var nk := 0.0 if o.has("sew") else 12.0; var same := {}; var to := PackedInt32Array(); to.resize(e[0].size())   # sew: corners at one place become one whatever their normals (the normals come back below)
					for j in to.size(): var k_ := [Vector3i((e[0][j] * 5000.0).round()), Vector3i((e[1][j] * nk).round())]; to[j] = same.get_or_add(k_, j)
					var i3 := PackedInt32Array()
					for t in range(0, e[3].size() - 2, 3):
						var a_ := to[e[3][t]]; var b_ := to[e[3][t + 1]]; var c_ := to[e[3][t + 2]]
						if a_ != b_ and b_ != c_ and a_ != c_: i3.append_array([a_, b_, c_])
					e[3] = i3
				var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = e[0]; ar[Mesh.ARRAY_NORMAL] = e[1]; ar[Mesh.ARRAY_INDEX] = e[3]; var g := ImporterMesh.new(); g.add_surface(Mesh.PRIMITIVE_TRIANGLES, ar); g.generate_lods(60, 25, []); var want: float = n0 * minf(1.0, float(o.get("thin_in", 90000)) / maxi(1, ins)) if key[0] >= 5 else n0 * minf(1.0, float(o.thin) / all * (2.0 if key[0] else 1.0)) if not rx(o.get("tread" if key[0] else "outer", "^$zz")).search(key[1].resource_name) else float(n0); var pick: PackedInt32Array = e[3]
				for l in g.get_surface_lod_count(0):
					var q := g.get_surface_lod_indices(0, l)
					if o.has("own") or o.has("weld"):   # never so simple that whole panels fall away
						if OS.get_cmdline_user_args().has("--areas"): print("     step ", q.size() / 3, " ", area(e[0], q))
						if q.size() / 3.0 < want * 0.6 or area(e[0], q) < area(e[0], e[3]) * float(o.get("sew", 0.93)): continue
					if absf(log(q.size() / 3.0 / want)) < absf(log(pick.size() / 3.0 / want)): pick = q
				var map := {}; var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
				if rx(o.get("slim", "^$zz")).search(key[1].resource_name):   # thin chrome made simple sometimes stretches a sheet across a window: such wide pieces go
					var good := PackedInt32Array()
					for t in range(0, pick.size() - 2, 3):
						var ta: Vector3 = e[0][pick[t]]; var tb: Vector3 = e[0][pick[t + 1]]; var tc: Vector3 = e[0][pick[t + 2]]; var far_ := maxf(ta.distance_to(tb), maxf(tb.distance_to(tc), tc.distance_to(ta)))
						if far_ < 0.15 or (tb - ta).cross(tc - ta).length() / far_ < 0.05: good.append_array([pick[t], pick[t + 1], pick[t + 2]])
					print("  wide pieces of ", key[1].resource_name, " taken out ", (pick.size() - good.size()) / 3); pick = good
				if o.has("sew"):   # each corner takes the normal, of those the file had at that place, that suits its triangle best
					var here := {}
					for j in e[0].size(): here.get_or_add(Vector3i((e[0][j] * 5000.0).round()), []).append(j)
					for t in range(0, pick.size() - 2, 3):
						var fn: Vector3 = (e[0][pick[t + 2]] - e[0][pick[t]]).cross(e[0][pick[t + 1]] - e[0][pick[t]]).normalized()
						for q in 3:
							var top := -2.0; var w_ := pick[t + q]
							for j in here[Vector3i((e[0][w_] * 5000.0).round())]:
								var d_: float = e[1][j].dot(fn)
								if d_ > top + 0.02: top = d_; pick[t + q] = j
				for j in pick:
					if not map.has(j): map[j] = V.size(); V.append(e[0][j]); N.append(e[1][j]); U.append(e[2][j])
					I.append(map[j])
				out[key] = [V, N, U, I]
				if OS.get_cmdline_user_args().has("--areas"): print("     left ", I.size() / 3, " ", area(V, I), " want ", want)
			now += out[key][3].size() / 3
		print("  thinned ", all, " -> ", now)
	var car := Node3D.new(); car.name = name_; var tris := 0; var mats := {}
	for w in 7:
		var im := ImporterMesh.new(); var any := false; var one := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
		for key in out:
			if key[0] != w: continue
			var e: Array = out[key]; var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = e[0]; ar[Mesh.ARRAY_NORMAL] = e[1]; ar[Mesh.ARRAY_TEX_UV] = e[2]; ar[Mesh.ARRAY_INDEX] = e[3]; tris += e[3].size() / 3
			var mk := [key[1], w > 0]
			if w >= 5:
				mk = [key[1], "in"]
				if not mats.has(mk): mats[mk] = OWN.stuff(key[1], o, tex)
			elif o.has("dark") and merge(one, key[1], e, o, W[w - 1][1] if w else 0.0): any = true; continue
			if not mats.has(mk): mats[mk] = material(key[1], o, w > 0)
			if (key[1] is BaseMaterial3D) and key[1].normal_texture:
				var tl := SurfaceTool.new(); tl.create_from_arrays(ar); tl.generate_tangents(); ar = tl.commit_to_arrays()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, mats[mk], key[1].resource_name if key[1] else ""); any = true
		if one[4].size():
			var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = one[0]; ar[Mesh.ARRAY_NORMAL] = one[1]; ar[Mesh.ARRAY_COLOR] = one[2]; ar[Mesh.ARRAY_TEX_UV] = one[3]; ar[Mesh.ARRAY_INDEX] = one[4]; var s1 := ShaderMaterial.new(); s1.shader = preload("res://shaders/car_one.gdshader"); s1.set_meta("kind", "paint"); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, s1, "one")
		if not any:
			if w < 5: print("  EMPTY part ", w)
			continue
		im.generate_lods(60, 25, [])
		var mi := MeshInstance3D.new(); mi.mesh = im.get_mesh(); mi.name = ["Body", "FL", "FR", "RL", "RR", "Inside", "Steer"][w]
		if w == 6: mi.transform = mine_.steer
		elif w in [1, 2, 3, 4]:
			mi.position = W[w - 1][0]; for i in mi.mesh.get_surface_count(): mi.mesh.surface_get_material(i).set_shader_parameter("radius", W[w - 1][1])
		car.add_child(mi); mi.owner = car
	for kind in ["Far", "Shade"]:
		var fm := far(out, W, o, kind == "Shade")
		var fi := MeshInstance3D.new(); fi.mesh = fm; fi.name = kind; car.add_child(fi); fi.owner = car
	# widest points along the car make the crash shape
	var hull := PackedVector3Array(); var bins := {}
	for key in out:
		if key[0] != 0: continue
		for q: Vector3 in out[key][0]:
			var b := Vector2i(roundi(q.z / 0.35), roundi(q.y / 0.25))
			if not bins.has(b) or bins[b] < absf(q.x): bins[b] = absf(q.x)
	for b: Vector2i in bins:
		for s in [-1.0, 1.0]:
			if b.y * 0.25 > 0.2 and bins[b] > 0.3: hull.append(Vector3(s * bins[b] * 0.97, b.y * 0.25, b.x * 0.35))
	car.set_meta("wheels", W); car.set_meta("size", box.size * k); car.set_meta("hull", hull)
	for q in ["hip", "glass_at"]: if mine_.has(q): car.set_meta(q, mine_[q])
	var ps := PackedScene.new(); ps.pack(car); var err := ResourceSaver.save(ps, "res://assets/cars/%s.scn" % name_, ResourceSaver.FLAG_COMPRESS)
	print("%s size %.2v tris %d mats %d wheels %s save %d  %d ms" % [name_, box.size * k, tris, mats.size(), W.map(func(q): return "%.2v r%.2f w%.2f" % q), err, Time.get_ticks_msec() - t0]); root.queue_free()
# all plain colours of a traffic car go into one surface: one draw instead of up to forty. False = has a picture, keeps its own
func merge(one: Array, m: Material, e: Array, o: Dictionary, radius: float) -> bool:
	var s := material(m, o, radius > 0.0); var b := m as BaseMaterial3D
	if s.get_shader_parameter("alb") != null: return false
	var kind: String = s.get_meta("kind"); var c: Color = s.get_shader_parameter("col") if s.get_shader_parameter("col") else Color(0.5, 0.5, 0.5); var rough: float = s.get_shader_parameter("rough") if s.get_shader_parameter("rough") != null else 0.6; var metal: float = s.get_shader_parameter("metal") if s.get_shader_parameter("metal") != null else 0.0
	c = c.srgb_to_linear(); c.a = 1.0 if kind == "paint" else 0.0; var V: PackedVector3Array = one[0]; var N: PackedVector3Array = one[1]; var C: PackedColorArray = one[2]; var U: PackedVector2Array = one[3]; var I: PackedInt32Array = one[4]; var at := V.size()
	for i in e[0].size():
		var q: Vector3 = e[0][i]; var tyre := radius > 0.0 and Vector2(q.y, q.z).length() > radius * 0.70; V.append(q); N.append(e[1][i]); C.append(Color(0.022, 0.022, 0.024, 0) if tyre else c); U.append(Vector2(0.88, 0.0) if tyre else Vector2(clampf(rough, 0.05, 1.0), metal))
	for j in e[3]: I.append(j + at)
	one[0] = V; one[1] = N; one[2] = C; one[3] = U; one[4] = I; return true
const S6 := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(0.5, 0.5, 0), Vector3(0, 0.5, 0.5), Vector3(0.5, 0, 0.5), Vector3(0.34, 0.33, 0.33), Vector3(0.6, 0.2, 0.2), Vector3(0.2, 0.6, 0.2), Vector3(0.2, 0.2, 0.6), Vector3(0.75, 0.25, 0), Vector3(0.25, 0.75, 0), Vector3(0, 0.75, 0.25), Vector3(0, 0.25, 0.75), Vector3(0.75, 0, 0.25), Vector3(0.25, 0, 0.75)]
# the whole car as one light mesh with its colours in the vertices. shade: without the glass, only to throw a shadow
func far(out: Dictionary, W: Array, o: Dictionary, shade: bool) -> ArrayMesh:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array()
	for key in out:
		if key[0] >= 5: continue
		var m: Material = key[1]; var b := m as BaseMaterial3D; var s := material(m, o, key[0] > 0); var kind: String = s.get_meta("kind"); var e: Array = out[key]; var off: Vector3 = W[key[0] - 1][0] if key[0] else Vector3.ZERO; var at := V.size(); var im: Image
		if kind == "glass" and shade: continue
		if b and b.albedo_texture: im = b.albedo_texture.get_image().duplicate(); if im and im.is_compressed(): im.decompress()
		if im: im.resize(256, 256)
		var base := Color(b.albedo_color, 1) if b else Color(0.5, 0.5, 0.5); var tyre: float = W[key[0] - 1][1] * 0.72 if key[0] and not (b and b.albedo_texture) else 9.0
		for i in e[0].size():
			var c: Color = Color(0.045, 0.055, 0.06) if o.has("dark") and s.get_shader_parameter("coat") == 1.0 and kind == "solid" else s.get_shader_parameter("col") if not im and kind == "solid" and s.get_shader_parameter("col") else base; var uv: Vector2 = e[2][i]
			if im: c *= im.get_pixel(posmod(int(uv.x * 256), 256), posmod(int(uv.y * 256), 256))
			c.a = 0.0
			if kind == "paint":
				if o.mode == 4: c.a = smoothstep(0.22, 0.45, c.get_luminance()) * (im.get_pixel(posmod(int(uv.x * 256), 256), posmod(int(uv.y * 256), 256)).a if im else 1.0)
				elif o.mode != 2: c.a = 1.0
				else: var mx := maxf(c.r, maxf(c.g, c.b)); c.a = smoothstep(0.12, 0.38, (mx - minf(c.r, minf(c.g, c.b))) / maxf(mx, 0.001))
			if kind == "glass": c = Color(0.02, 0.024, 0.028, 0)
			var q: Vector3 = e[0][i]
			if Vector2(q.y, q.z).length() > tyre: c = Color(0.022, 0.022, 0.024, 0)
			C.append(c.srgb_to_linear() if kind != "glass" else c); V.append(q + off); N.append(e[1][i]); U.append(Vector2(0.3 if kind == "paint" else 0.1 if kind == "glass" else clampf(b.roughness if b else 0.6, 0.25, 1.0), minf(b.metallic, 0.6) if b and kind != "paint" else 0.2 if kind == "paint" else 0.0))
		for j in e[3]: I.append(j + at)
	if o.has("weld"):
		var same := {}; var to := PackedInt32Array(); to.resize(V.size()); var i3 := PackedInt32Array()
		for j in V.size(): to[j] = same.get_or_add([Vector3i((V[j] * 1500.0).round()), C[j].to_rgba32()], j)
		for t in range(0, I.size() - 2, 3):
			if to[I[t]] != to[I[t + 1]] and to[I[t + 1]] != to[I[t + 2]] and to[I[t]] != to[I[t + 2]]: i3.append_array([to[I[t]], to[I[t + 1]], to[I[t + 2]]])
		I = i3
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_NORMAL] = N; ar[Mesh.ARRAY_COLOR] = C; ar[Mesh.ARRAY_TEX_UV] = U; ar[Mesh.ARRAY_INDEX] = I; var g := ImporterMesh.new(); g.add_surface(Mesh.PRIMITIVE_TRIANGLES, ar); g.generate_lods(60, 25, []); var goal: int = 4500 if shade else o.get("goal", 9000); var pick := I
	for l in g.get_surface_lod_count(0):
		pick = g.get_surface_lod_indices(0, l)
		if pick.size() / 3 < goal: break
	var map := {}; var n2 := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]; var i2 := PackedInt32Array()   # only the points still in use
	for j in pick:
		if not map.has(j): map[j] = map.size(); n2[0].append(V[j]); n2[1].append(N[j]); n2[2].append(C[j]); n2[3].append(U[j])
		i2.append(map[j])
	ar[Mesh.ARRAY_VERTEX] = n2[0]; ar[Mesh.ARRAY_NORMAL] = n2[1]; ar[Mesh.ARRAY_COLOR] = n2[2]; ar[Mesh.ARRAY_TEX_UV] = n2[3]; ar[Mesh.ARRAY_INDEX] = i2
	var s2 := ShaderMaterial.new(); s2.shader = preload("res://shaders/car_far.gdshader"); s2.set_meta("kind", "far"); s2.set_shader_parameter("van", 1.0 if o.has("van") else 0.0); var h := ImporterMesh.new(); h.add_surface(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, s2); h.generate_lods(60, 25, []); print("  ", "shade " if shade else "far ", i2.size() / 3, " of ", I.size() / 3); return h.get_mesh()
# takes out whatever the file has between the doors: our own cabin goes there. roof = distance from the top of the box to the hip
func hollow(parts: Array, W: Array, high: float, roof: float, o: Dictionary) -> void:
	var y := high - roof; var z: float = (W[0][0].z + W[2][0].z) * 0.5 + 0.12 + o.get("back", 0.0); var out_ := 0
	for p in parts:
		var mn: String = p.m.resource_name if p.m else ""; var all := rx(o.get("inner", "interior|dashboard|seats|steering|gearbox")).search(mn) != null; var glass := rx(o.get("glass", "glass|window|windshield|tinted")).search(mn) != null or (o.has("brake") and rx(o.brake).search(mn) != null)
		if glass and not all:
			if o.has("flap"):   # the glass of the old inside mirror: small pieces well behind the windscreen
				var gv: PackedVector3Array = p.v; var gi: PackedInt32Array = p.i; var left := PackedInt32Array(); var cut := []
				for i in range(0, gi.size() - 2, 3):
					var q := [gv[gi[i]], gv[gi[i + 1]], gv[gi[i + 2]]]; var small := true
					for u: Vector3 in q: small = small and absf(u.x) < 0.22 and u.y > y + 0.40 and u.z > z - 1.0 and u.z < z + 0.3
					if small: cut.append(q)
					else: left.append_array([gi[i], gi[i + 1], gi[i + 2]])
				p.i = left; print("  old mirror glass ", cut.size(), " ", mn, " ", cut.slice(0, 3))
			continue
		var painted: bool = o.paint != "" and rx(o.paint).search(mn) != null
		var v: PackedVector3Array = p.v; var keep := PackedInt32Array(); var idx: PackedInt32Array = p.i
		for i in range(0, idx.size() - 2, 3):
			var a := v[idx[i]]; var b := v[idx[i + 1]]; var c := v[idx[i + 2]]; var m := (a + b + c) / 3.0; var lo := minf(a.y, minf(b.y, c.y)); var hi := maxf(a.y, maxf(b.y, c.y))
			var inside: bool = all or (absf(m.x) < 0.655 and m.y > 0.24 and m.y < y + 0.44 and m.z > z - 0.80 and m.z < z + 1.18 and hi < y + 0.60) or (absf(m.x) < 0.50 and m.y > y + 0.40 and hi < y + 0.80 and m.z > z - 0.60 and m.z < z + 0.60)
			if not inside and not painted:
				for g in S6:
					var q: Vector3 = a * g.x + b * g.y + c * g.z
					if absf(q.x) < 0.66 and q.y > y - 0.42 and q.y < y + (0.50 if o.has("steered") else 0.72) and q.z > z - 1.02 + maxf(0.0, q.y - y - 0.42) * 1.9 and q.z < z + 1.15 - maxf(0.0, q.y - y - 0.42) * 0.6: inside = true; break
				if not o.has("steered") and absf(m.x) < 0.64 and lo > y + 0.56 and hi < y + 0.92 and m.z > z - 0.85 and m.z < z - 0.22: inside = true   # old mirror and sun visors
			if inside: out_ += 1
			else: keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		p.i = keep
	print("  hollowed ", out_)
# tyres and rims whose size was read wrong: every loose piece of the file that lies round a wheel's axle belongs to that wheel,
# and the biggest of them says where the axle is and how big the tyre. Marks its points in p.rim (1..4), corrects W
func rims(parts: Array, W: Array, o: Dictionary) -> void:
	var got := [[], [], [], []]; var paint := rx(o.paint)
	for p in parts:
		var v: PackedVector3Array = p.v; var idx: PackedInt32Array = p.i; p.rim = PackedByteArray(); (p.rim as PackedByteArray).resize(v.size()); var rim := PackedByteArray(); rim.resize(v.size()); p.rim = rim
		if paint.search(p.m.resource_name.to_lower() if p.m else "") and o.paint != "": continue
		var near := PackedByteArray(); near.resize(v.size())
		for i in v.size():
			for w in 4:
				var q: Vector3 = v[i] - (W[w][0] as Vector3)
				if absf(q.x) < W[w][2] + 0.14 and q.y * q.y + q.z * q.z < pow(maxf(W[w][1], 0.33) * 1.32, 2): near[i] = w + 1; break
		var up := PackedInt32Array(); up.resize(v.size()); var weld := {}
		for i in v.size():
			up[i] = i
			if near[i]: var c := Vector3i((v[i] * 2000.0).round()); up[i] = weld.get_or_add(c, i)
		var bad := {}
		var top := func(a: int) -> int:
			while up[a] != a: up[a] = up[up[a]]; a = up[a]
			return a
		for i in range(0, idx.size() - 2, 3):
			var a: int = idx[i]; var b: int = idx[i + 1]; var c: int = idx[i + 2]
			if not (near[a] or near[b] or near[c]): continue
			var ta: int = top.call(a); var tb: int = top.call(b); var tc: int = top.call(c); up[tb] = ta; up[top.call(tc)] = ta
			if not (near[a] and near[a] == near[b] and near[a] == near[c]): bad[ta] = true
		var worse := {}; for k in bad: worse[top.call(k)] = true
		var box := {}
		for i in v.size():
			if not near[i]: continue
			var t: int = top.call(i)
			if worse.has(t): continue
			if box.has(t): box[t][0] = (box[t][0] as AABB).expand(v[i]); box[t][2].append(i)
			else: box[t] = [AABB(v[i], Vector3.ZERO), near[i] - 1, PackedInt32Array([i])]
		for t in box: got[box[t][1]].append([box[t][0], p, box[t][2]])
	for w in 4:
		var big: Array = []   # the tyre: the widest round thing
		for g in got[w]:
			var s: Vector3 = g[0].size
			if absf(s.y - s.z) < 0.05 * s.y and s.y > 0.46 and s.y < 0.95 and (big.is_empty() or s.y > (big[0] as AABB).size.y): big = g
		if big.is_empty(): print("  no loose tyre ", w); continue
		var b: AABB = big[0]; var m := b.get_center(); var rad := b.size.y * 0.5; var was: Array = W[w].duplicate(); var n := 0
		for g in got[w]:
			var c: AABB = g[0]; var cc := c.get_center(); var far := maxf(maxf(c.end.y - m.y, m.y - c.position.y), maxf(c.end.z - m.z, m.z - c.position.z))
			# round the axle, or a small piece (nut, badge, valve) inside the rim; nothing that hangs behind the wheel
			if far < b.size.y * 0.515 and c.end.x < b.end.x + 0.05 and c.position.x > b.position.x - 0.05 and (Vector2(cc.y - m.y, cc.z - m.z).length() < 0.075 or c.size.y < 0.30):
				var r: PackedByteArray = g[1].rim; for i in g[2]: r[i] = w + 1
				g[1].rim = r; n += 1
		# a wheel the file left turned is set straight: turned until its tyre is thinnest
		var thin := 9.0; var turn := 0.0
		for d in range(-70, 71):
			var t := deg_to_rad(d * 0.5); var lo := 9.0; var hi := -9.0; var co := cos(t); var si := sin(t); var pv: PackedVector3Array = big[1].v
			for i in big[2]:
				var x_: float = (pv[i].x - m.x) * co + (pv[i].z - m.z) * si; lo = minf(lo, x_); hi = maxf(hi, x_)
			if hi - lo < thin - 0.0005 or (hi - lo < thin + 0.0005 and absf(t) < absf(turn)): thin = hi - lo; turn = t
		var R := Basis(Vector3.UP, turn if absf(turn) > 0.035 else 0.0); var to := Vector3(m.x, rad, m.z)
		if absf(turn) > 0.035 or absf(m.y - rad) > 0.012:
			for p in parts:
				var r: PackedByteArray = p.rim; var v: PackedVector3Array = p.v; var nn: PackedVector3Array = p.n
				for i in v.size(): if r[i] == w + 1: v[i] = R * (v[i] - m) + to; nn[i] = R * nn[i]
				p.v = v; p.n = nn
			b = AABB(big[1].v[big[2][0]], Vector3.ZERO); for i in big[2]: b = b.expand(big[1].v[i])
			print("  straightened ", w, " by ", snappedf(rad_to_deg(turn), 0.1), " degrees, down ", snappedf(m.y - rad, 0.001))
		m = to; W[w] = [m, rad, maxf(b.size.x * 0.5 + 0.01, minf(was[2], 0.17))]; print("  wheel %d %.3v r%.3f w%.3f -> %.3v r%.3f w%.3f, %d pieces" % [w, was[0], was[1], was[2], m, b.size.y * 0.5, b.size.x * 0.5, n])
# finds the four tyres: they are what touches the ground, and their outline is a circle resting on it
func wheels(parts: Array, L: float) -> Array:
	var out := []; var pts := PackedVector3Array()
	for p in parts:
		for v: Vector3 in p.v:
			if v.y < 1.1: pts.append(v)
	if pts.size() > 40000:
		var few := PackedVector3Array(); var step := pts.size() / 40000.0; var at := 0.0
		while at < pts.size(): few.append(pts[int(at)]); at += step
		pts = few
	for f in [-1.0, 1.0]:
		var lo := []
		for v in pts:
			if v.y < 0.035 and v.z * f > L * 0.1: lo.append(v.z)
		lo.sort(); var z0: float = (lo[lo.size() / 50] + lo[lo.size() - 1 - lo.size() / 50]) * 0.5 if lo.size() else f * L * 0.3
		var best := -1.0; var bz := z0; var br := 0.31
		for zi in range(-8, 9):
			var z := z0 + zi * 0.012
			for ri in range(24, 56):
				var r := ri * 0.01; var ang := {}
				for v in pts:
					if absf(v.z - z) > r + 0.01 or absf(v.x) < 0.4: continue
					var e := sqrt(pow(v.z - z, 2) + pow(v.y - r, 2))
					if absf(e - r) < 0.006: ang[int((atan2(v.y - r, v.z - z) + PI) * 16 / TAU)] = 1 + ang.get(int((atan2(v.y - r, v.z - z) + PI) * 16 / TAU), 0)
				var sc := float(ang.size()) + minf(r, 0.5) * 2.0
				if sc > best: best = sc; bz = z; br = r
		for s in [-1.0, 1.0]:
			var x0 := 9.0; var x1 := 0.0
			for v in pts:
				if v.y < br * 0.25 and absf(v.z - bz) < br * 0.6 and v.x * s > 0.3: x0 = minf(x0, v.x * s); x1 = maxf(x1, v.x * s)
			if x1 == 0.0: x0 = 0.6; x1 = 0.8
			x0 = maxf(x0, x1 - 0.42); out.append([Vector3(s * (x0 + x1) * 0.5, br, bz), br, (x1 - x0) * 0.5 + 0.03])
	if absf(out[0][1] - out[2][1]) > 0.035 and L < 6.0:   # one axle was read too big: both use the smaller tyre
		var r := minf(out[0][1], out[2][1])
		for q in out: q[1] = r; q[0].y = r
	return out
func material(m: Material, o: Dictionary, wheel := false) -> ShaderMaterial:
	var b := m as BaseMaterial3D; var n := (m.resource_name if m else "").to_lower(); var s := ShaderMaterial.new()
	var lim: int = 1024 if o.has("dark") else o.get("lim", 2048)
	var see := b and b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and b.albedo_color.a < 0.95
	if o.has("glass"):
		if not wheel and rx(o.glass).search(n): return pane(o)
	elif not wheel and (rx("glass|window|windshield|sklo|tinted").search(n) and not rx("headl|front_light|lens").search(n) or (see and not rx("light|lens|lamp").search(n))):
		return pane(o)
	s.shader = WHEEL if wheel else SOLID; s.set_meta("kind", "solid")
	for q in o.get("cols", {}):   # files that come without colours
		if b and rx(q).search(n): b = StandardMaterial3D.new(); b.albedo_color = o.cols[q][0]; b.roughness = o.cols[q][1]; b.metallic = o.cols[q][2]; break
	if b and o.has("srgb"): b = b.duplicate(); b.albedo_color = b.albedo_color.srgb_to_linear()   # files that wrote screen colours where light belongs: everything dark came out grey
	if b:
		s.set_shader_parameter("col", Color(b.albedo_color, 1)); s.set_shader_parameter("rough", clampf(b.roughness, 0.08, 1.0)); s.set_shader_parameter("metal", b.metallic)
		if b.albedo_texture: s.set_shader_parameter("alb", tex(b.albedo_texture, false, lim))
		if b.normal_texture: s.set_shader_parameter("nor", tex(b.normal_texture, true, lim)); s.set_shader_parameter("nor_on", 1.0)
		if b.roughness_texture: s.set_shader_parameter("orm", tex(b.roughness_texture, false, lim))
	if o.has("trim") and b and not wheel and not b.albedo_texture and b.albedo_color.s < 0.14 and b.metallic < 0.3:   # files whose bright trim, plastics and lamps are all flat white or grey
		var v := b.albedo_color.v
		if v > 0.70 and b.roughness < 0.25: s.set_shader_parameter("col", Color(0.80, 0.82, 0.84)); s.set_shader_parameter("metal", 0.9); s.set_shader_parameter("rough", 0.12); s.set_shader_parameter("ribs", 1.0); s.set_shader_parameter("coat", 1.0)
		elif v > 0.70: s.set_shader_parameter("col", Color(0.66, 0.67, 0.69)); s.set_shader_parameter("metal", 0.95); s.set_shader_parameter("rough", 0.17)
		elif v > 0.12: s.set_shader_parameter("col", Color(v, v, v * 1.02) * 0.34); s.set_shader_parameter("rough", 0.62)
	if wheel and (o.has("tyres") or not (b and b.albedo_texture)): s.set_shader_parameter("tyre", 1.0)
	if not wheel and o.paint != "" and rx(o.paint).search(n):
		s.set_meta("kind", "paint"); s.set_shader_parameter("paint_on", float(o.mode)); s.set_shader_parameter("coat", 1.0); s.set_shader_parameter("gain", o.get("gain", 1.6))
		if o.has("clean") and b and b.albedo_texture: s.set_shader_parameter("alb", clean(b.albedo_texture, o.clean)); s.set_shader_parameter("paint_on", 5.0)
		if o.mode == 1: s.set_shader_parameter("rough", 0.32); s.set_shader_parameter("metal", 0.25)
	if rx("mirror_(left|right)|zrcat").search(n): s.set_shader_parameter("col", Color(0.62, 0.64, 0.66)); s.set_shader_parameter("metal", 1.0); s.set_shader_parameter("rough", 0.04)
	if o.has("van"): s.set_shader_parameter("van", 1.0)
	if o.has("clear") and rx(o.clear).search(n): s.set_shader_parameter("coat", 1.0)   # lamps behind clear plastic
	if rx(o.get("brake", "brake_light|stoplamp|rearlight|red_brake|headlights_red|backlight")).search(n): s.set_meta("kind", "brake"); s.set_shader_parameter("light_col", Color(1, 0.03, 0.02)); s.set_shader_parameter("lamp_tex", float(o.mode == 4))
	return s
# an old car's picture without its rust, mud and blotches: alpha = where the paint is, grey = light and dark of it.
# hue: [from, to, least brightness] of what counts as paint; dirt of any other warm colour turns into dark underbody
func clean(t: Texture2D, hue: Array) -> Texture2D:
	var i := t.get_image()
	if i.is_compressed(): i.decompress()
	i.convert(Image.FORMAT_RGBA8); var w := i.get_width(); var h := i.get_height(); var vs := []; var on := PackedByteArray(); on.resize(w * h)
	for y in h:
		for x in w:
			var c := i.get_pixel(x, y)
			if c.s > (hue[3] if hue.size() > 3 else 0.26) and c.v > hue[2] and wrapf(c.h - hue[0], 0.0, 1.0) < hue[1] - hue[0]:
				on[y * w + x] = 1
				if (x + y) % 7 == 0: vs.append(c.v)
	if hue.size() > 5:   # bare or rusty panels the file never painted: painted like the rest, only their dark slots stay
		for r: Rect2 in hue[5]:
			for y in range(int(r.position.y * h), int(r.end.y * h)):
				for x in range(int(r.position.x * w), int(r.end.x * w)): on[y * w + x] = int(i.get_pixel(x, y).v > 0.20)
	var soft := on.duplicate(); var sum := PackedInt32Array(); sum.resize((w + 1) * (h + 1))   # single squares that fell on the wrong side go with the many around them
	for y in h:
		var row := 0
		for x in w: row += on[y * w + x]; sum[(y + 1) * (w + 1) + x + 1] = sum[y * (w + 1) + x + 1] + row
	for y in h:
		for x in w:
			var x0 := maxi(0, x - 5); var y0 := maxi(0, y - 5); var x1 := mini(w, x + 6); var y1 := mini(h, y + 6); var part := float(sum[y1 * (w + 1) + x1] - sum[y0 * (w + 1) + x1] - sum[y1 * (w + 1) + x0] + sum[y0 * (w + 1) + x0]) / ((x1 - x0) * (y1 - y0)); var c := i.get_pixel(x, y)
			if part > 0.5 and c.v > 0.3 and c.s < 0.3: soft[y * w + x] = 1
			elif part < 0.25: soft[y * w + x] = 0
	on = soft; vs.sort(); var mid: float = vs[vs.size() * 6 / 10]; print("  paint ", vs.size() * 700 / (w * h), "% middle ", mid)
	for y in h:
		for x in w:
			var c := i.get_pixel(x, y)
			if on[y * w + x]: var l := 0.80 * clampf(0.82 + 0.18 * c.v / mid, 0.86, 1.03); i.set_pixel(x, y, Color(l, l, l, 1))
			elif c.s > 0.22 and c.h < 0.14 and c.v < 0.5: i.set_pixel(x, y, Color(c.v * 0.42, c.v * 0.42, c.v * 0.42, 0))
			else: var k: float = hue[4] if hue.size() > 4 and c.v < 0.62 else 1.0; i.set_pixel(x, y, Color(c.r * k, c.g * k, c.b * k, 0))   # grey bumpers: dark plastic
	i.generate_mipmaps(); i.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC); return ImageTexture.create_from_image(i)
func pane(o: Dictionary) -> ShaderMaterial:   # traffic without a cabin gets dark windows nobody can look through
	var s := ShaderMaterial.new(); s.shader = SOLID if o.has("dark") else GLASS; s.set_meta("kind", "solid" if o.has("dark") else "glass")
	if o.has("dark"): s.set_shader_parameter("col", Color(0.045, 0.055, 0.06)); s.set_shader_parameter("rough", 0.05); s.set_shader_parameter("metal", 0.35); s.set_shader_parameter("coat", 1.0)
	return s
func tex(t: Texture2D, normal: bool, lim := 2048) -> Texture2D:
	var i := t.get_image()
	if i.is_compressed(): i.decompress()
	if maxi(i.get_width(), i.get_height()) > lim: i.resize(mini(lim, i.get_width()), mini(lim, i.get_height()))
	i.generate_mipmaps(normal); i.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if normal else Image.COMPRESS_SOURCE_GENERIC)
	return ImageTexture.create_from_image(i)
