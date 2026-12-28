extends Node3D
# 300 m look stretch at Galleria 40, Sheikh Zayed, heading east.
# Lane count and offsets of carriageways, service roads and monorail come from OpenStreetMap.
# x = right, -z = driving direction, x 0 = centre of our carriageway.

const Z0 := 420.0
const Z1 := -1500.0
const WEST_X := -28.0      # other carriageway
const MONO_X := -14.0      # middle of the two monorail beams
const MONO_Y := 9.2        # top of the pier head
const SUN_FROM_LEFT := 128.0  # late summer afternoon sun: behind us, from the left

var noise := Build.noise()
var rng := RandomNumberGenerator.new()
var concrete := Build.pbr("concrete_wall_008", 3.2, Color(0.84, 0.88, 0.95))
var concrete2 := Build.pbr("concrete_wall_009", 2.4, Color(0.80, 0.80, 0.80))
var steel := Build.flat(Color(0.50, 0.52, 0.53), 0.42, 0.85)
var font: FontVariation
# Streamed road pieces never use the standalone review camera.
var cam: Camera3D:
	get:
		if not is_instance_valid(cam): cam = Camera3D.new()
		return cam
var shots := {
	"chase": [Vector3(2.0, 1.75, 7.4), Vector3(0.6, 1.25, -12), 58.0],
	"hero": [Vector3(-3.0, 0.85, -5.4), Vector3(1.5, 0.62, -0.2), 42.0],
	"wide": [Vector3(6.6, 3.4, 24.0), Vector3(-7.0, 4.4, -50), 52.0],
	"driver": [Vector3(-1.8, 1.25, -30.0), Vector3(-2.4, 1.6, -90), 66.0],
}

func _ready() -> void:
	rng.seed = 26
	font = FontVariation.new()
	font.base_font = load("res://assets/fonts/Cairo.ttf")
	font.variation_opentype = {"wght": 700}
	_sky()
	_roads()
	_monorail()
	_roadside()
	_plants()
	_buildings()
	_villas()
	_signs()
	_car("res://assets/cars/CarConcept.glb", Vector3(1.8, 0, 0))
	add_child(cam)
	cam.far = 4000
	cam.near = 0.08
	cam.make_current()
	_view("chase")

func _view(n: String) -> void:
	cam.position = shots[n][0]
	cam.look_at(shots[n][1])
	cam.fov = shots[n][2]

func _sky() -> void:
	var tex: Texture2D = load("res://assets/sky/qwantani_late_afternoon_puresky.hdr")
	var img := tex.get_image()
	if img.is_compressed(): img.decompress()
	img.resize(512, 256, Image.INTERPOLATE_BILINEAR)
	var best := -1.0
	var at := Vector2.ZERO
	for y in 128:
		for x in 512:
			var l := img.get_pixel(x, y).get_luminance()
			if l > best: best = l; at = Vector2(x, y)
	var elev := PI * (0.5 - (at.y + 0.5) / 256.0)
	var az := (at.x + 0.5) / 512.0 * TAU   # panorama angle, 0 at -z, as in PanoramaSkyMaterial
	var d0 := Vector3(sin(az), 0, -cos(az)) # direction towards the sun before rotation
	var want := Vector3(-sin(deg_to_rad(SUN_FROM_LEFT)), 0, -cos(deg_to_rad(SUN_FROM_LEFT)))
	var turn := d0.signed_angle_to(want, Vector3.UP)
	var dir := want * cos(elev) + Vector3.UP * sin(elev)
	print("sun elevation ", rad_to_deg(elev), " peak ", best)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sky.gdshader"); m.set_shader_parameter("panorama", tex)
	var e := Environment.new()
	e.sky = Sky.new()
	e.sky.sky_material = m
	e.sky.radiance_size = Sky.RADIANCE_SIZE_512
	e.sky_rotation = Vector3(0, turn, 0)
	e.background_mode = Environment.BG_SKY
	e.background_energy_multiplier = 1.0
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.10
	e.adjustment_saturation = 1.10
	e.sdfgi_enabled = true
	e.sdfgi_use_occlusion = true
	e.sdfgi_cascades = 5
	e.sdfgi_min_cell_size = 0.3
	e.ssr_enabled = true
	e.ssr_max_steps = 96
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.2
	e.ssil_enabled = true
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.4
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_density = 0.00075
	e.fog_light_color = Color(0.80, 0.76, 0.70)
	e.fog_sun_scatter = 0.25
	e.fog_aerial_perspective = 0.55
	e.fog_sky_affect = 0.12
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.91, 0.79)
	sun.light_energy = 5.2
	sun.light_angular_distance = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 260
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.shadow_blur = 1.0
	add_child(sun)
	sun.look_at_from_position(dir, Vector3.ZERO)

func _road(x: float, half: float, lanes: int, shoulder: float) -> void:
	var w := half + shoulder
	var mat := Build.shader("res://shaders/road.gdshader", {"alb": Build.tex("asphalt_pit_lane_diff"), "nor": Build.tex("asphalt_pit_lane_nor"),
		"arm": Build.tex("asphalt_pit_lane_arm"), "macro": Build.tex("aerial_asphalt_01_diff"), "noise": noise, "half_width": half, "lanes": lanes})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := Z0
	while z > Z1:
		var e := z - 30.0
		for s in [-1.0, 1.0]:
			# gentle crown so water and light run off to the sides
			var a := Vector3(minf(0, s * w), 0, z); var b := Vector3(maxf(0, s * w), 0, z)
			a.y = -absf(a.x) * 0.012; b.y = -absf(b.x) * 0.012
			var c := Vector3(b.x, b.y, e); var d := Vector3(a.x, a.y, e)
			Build.quad(st, a, d, c, b, Vector2(a.x, -z), Vector2(a.x, -e), Vector2(b.x, -e), Vector2(b.x, -z))
		z = e
	st.generate_tangents()
	Build.add(self, st.commit(), mat, Vector3(x, 0.10, 0))

func _kerb(x: float, w := 0.32) -> void:
	# painted black and white every metre, as on Egyptian roads
	var h := w * 0.5
	var mesh := Build.extrude(PackedVector2Array([Vector2(-h, -0.1), Vector2(-h, 0.13), Vector2(-h + 0.03, 0.16), Vector2(h - 0.03, 0.16), Vector2(h, 0.13), Vector2(h, -0.1)]), 0.5, -0.49)
	for k in 2:
		var xf: Array[Transform3D] = []
		var z := 60.0 - k
		while z > -420:
			xf.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(-0.008, 0.008), rng.randf_range(-0.012, 0.012))), Vector3(x + rng.randf_range(-0.008, 0.008), 0.03 + rng.randf_range(-0.008, 0.008), z)))
			z -= 2.0
		Build.many(self, mesh, Build.pbr("concrete_wall_009", 0.9, Color(0.98, 1.0, 1.0) if k else Color(0.10, 0.10, 0.10)), xf)
	Build.add(self, Build.extrude(PackedVector2Array([Vector2(-h, -0.1), Vector2(-h, 0.16), Vector2(h, 0.16), Vector2(h, -0.1)]), -420, Z1), concrete2, Vector3(x, 0.03, 0))

func _roads() -> void:
	_road(0, 7.2, 4, 0.7)
	_road(WEST_X, 7.2, 4, 0.7)
	_road(14.4, 5.1, 3, 0.4)
	_road(WEST_X - 18.0, 4.2, 2, 0.4)
	for x in [-8.05, 8.05, 8.75, WEST_X + 8.05, WEST_X - 8.05, 20.05]: _kerb(x)
	var soil := Build.shader("res://shaders/ground.gdshader", {"alb": Build.tex("dense_sand_diff"), "nor": Build.tex("dense_sand_nor"), "arm": Build.tex("dense_sand_arm"), "noise": noise, "tint": Color(1.05, 0.98, 0.90)})
	var p := PlaneMesh.new()
	p.size = Vector2(3000, 3400)
	Build.add(self, p, soil, Vector3(0, -0.02, -600))
	# raised median
	Build.add(self, Build.extrude(PackedVector2Array([Vector2(-19.8, 0.10), Vector2(-17, 0.22), Vector2(-14, 0.27), Vector2(-11, 0.22), Vector2(-8.2, 0.10)]), Z0, Z1), soil)
	var walk := Build.pbr("concrete_pavement", 1.6, Color(0.95, 0.88, 0.78))
	Build.add(self, Build.extrude(PackedVector2Array([Vector2(20.2, 0.17), Vector2(23.4, 0.17), Vector2(23.4, -0.1)]), Z0, Z1), walk)

func _monorail() -> void:
	# two guideway beams on single piers with a flared head
	var beam := PackedVector2Array([Vector2(-0.40, 0), Vector2(-0.40, 0.45), Vector2(-0.27, 0.62), Vector2(-0.27, 1.25), Vector2(-0.36, 1.42), Vector2(-0.36, 2.0), Vector2(0.36, 2.0), Vector2(0.36, 1.42), Vector2(0.27, 1.25), Vector2(0.27, 0.62), Vector2(0.40, 0.45), Vector2(0.40, 0), Vector2(-0.40, 0)])
	var span := 28.0
	var bm := Build.extrude(beam, 0.0, -span + 0.03)
	var xf: Array[Transform3D] = []
	var piers: Array[Transform3D] = []
	var z := 392.0
	while z > Z1:
		piers.append(Transform3D(Basis.IDENTITY, Vector3(MONO_X, 0, z)))
		for s in [-3.0, 3.0]: xf.append(Transform3D(Basis.IDENTITY, Vector3(MONO_X + s, MONO_Y + 0.25, z)))
		z -= span
	Build.many(self, bm, concrete, xf)
	# pier: rounded column that opens into the head
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var levels := [[-0.5, 0.95, 0.85], [5.2, 0.95, 0.85], [6.4, 1.15, 0.88], [7.4, 1.9, 0.92], [8.2, 3.2, 0.95], [8.6, 3.85, 0.95], [MONO_Y, 3.85, 0.95]]
	var ring := func(l: Array) -> Array:
		var o := []
		for i in 32:
			var a := TAU * i / 32.0; var c := cos(a); var s := sin(a)
			o.append(Vector3(l[1] * signf(c) * pow(absf(c), 0.38), l[0], l[2] * signf(s) * pow(absf(s), 0.38)))
		return o
	for i in levels.size() - 1:
		var a: Array = ring.call(levels[i]); var b: Array = ring.call(levels[i + 1])
		for k in 32:
			var q := (k + 1) % 32
			Build.quad(st, a[k], b[k], b[q], a[q], Vector2(k, levels[i][0]), Vector2(k, levels[i + 1][0]), Vector2(k + 1, levels[i + 1][0]), Vector2(k + 1, levels[i][0]))
	var cap: Array = ring.call(levels[-1])
	for k in range(1, 31):
		for v in [cap[0], cap[k], cap[k + 1]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(v.x, v.z)); st.add_vertex(v)
	Build.many(self, st.commit(), concrete, piers)
	# bearings between head and beams
	var bb := BoxMesh.new(); bb.size = Vector3(0.7, 0.26, 0.6)
	var bx: Array[Transform3D] = []
	for p in piers:
		for s in [-3.0, 3.0]: bx.append(p.translated(Vector3(s, MONO_Y + 0.12, 0)))
	Build.many(self, bb, Build.flat(Color(0.16, 0.16, 0.17), 0.7), bx)

func _roadside() -> void:
	# barrier blocks along the monorail side of our carriageway
	var xf: Array[Transform3D] = []
	var z := 40.0
	while z > -330:
		xf.append(Transform3D(Basis(Vector3.UP, PI / 2 + rng.randf_range(-0.05, 0.05)), Vector3(-8.75 + rng.randf_range(-0.06, 0.06), 0.10, z)))
		z -= 2.15 + rng.randf_range(0, 0.12)
	Build.scatter(self, "res://assets/models/concrete_road_barrier/concrete_road_barrier.gltf", -1, xf)
	# lamp columns with two arms
	var pole := CylinderMesh.new(); pole.top_radius = 0.055; pole.bottom_radius = 0.125; pole.height = 11.5; pole.radial_segments = 16
	var arm := CylinderMesh.new(); arm.top_radius = 0.035; arm.bottom_radius = 0.05; arm.height = 2.3; arm.radial_segments = 12
	var head := BoxMesh.new(); head.size = Vector3(0.78, 0.09, 0.30)
	var foot := BoxMesh.new(); foot.size = Vector3(0.5, 0.35, 0.5)
	var a: Array[Transform3D] = []; var b: Array[Transform3D] = []; var c: Array[Transform3D] = []; var d: Array[Transform3D] = []
	z = 48.0
	while z > -900:
		for x in [8.4, WEST_X - 8.7]:
			a.append(Transform3D(Basis.IDENTITY, Vector3(x, 5.8, z)))
			d.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.2, z)))
			for s in [-1.0, 1.0]:
				b.append(Transform3D(Basis(Vector3.FORWARD, s * deg_to_rad(80)), Vector3(x + s * 1.1, 11.65, z)))
				c.append(Transform3D(Basis(Vector3.FORWARD, -s * deg_to_rad(8)), Vector3(x + s * 2.5, 11.9, z)))
		z -= 34.0
	Build.many(self, pole, steel, a); Build.many(self, arm, steel, b); Build.many(self, head, Build.flat(Color(0.33, 0.34, 0.35), 0.5, 0.4), c); Build.many(self, foot, concrete2, d)

func _plants() -> void:
	var green := Build.shader("res://shaders/leaf.gdshader", {})
	var bark := Build.shader("res://shaders/bark.gdshader", {"noise": noise})
	for v in 4:
		var parts := Build.palm(v + 3, 5.2 + v * 0.9)
		var xf: Array[Transform3D] = []
		for i in range(v, 60, 4):
			var z := 46.0 - i * 11.0 + rng.randf_range(-1, 1)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.1)), Vector3(24.8 + rng.randf_range(-0.3, 0.3), -0.05, z)))
			if i % 2 == 0: xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.0)), Vector3(WEST_X - 11.2, -0.05, z - 5)))
		Build.many(self, parts[0], bark, xf)
		Build.many(self, parts[1], green, xf)
	var leaf := Build.shader("res://shaders/leaf.gdshader", {"young": Color(0.060, 0.095, 0.026), "tip": Color(0.105, 0.150, 0.045)})
	var dry := Build.shader("res://shaders/leaf.gdshader", {"young": Color(0.115, 0.120, 0.060), "tip": Color(0.225, 0.215, 0.120)})
	for v in 3:
		var parts := Build.tree(40 + v, 2.1 + v * 0.3, Vector3(1.9, 1.5, 1.9), 13, 5200, 0.16)
		var xf: Array[Transform3D] = []
		for i in range(v, 45, 3): xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.4)), Vector3(31 + rng.randf_range(-1.5, 5), -0.05, 40 - i * 8.0 + rng.randf_range(-3, 3))))
		for i in range(v, 60, 3): xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.7)), Vector3(WEST_X - 28 + rng.randf_range(-9, 3), -0.05, 30 - i * 7.0 + rng.randf_range(-3, 3))))
		Build.many(self, parts[0], bark, xf); Build.many(self, parts[1], leaf, xf)
	for v in 5:
		var parts := Build.tree(70 + v, 0.05, Vector3(0.55, 0.36, 0.55), 7, 900, 0.085)
		var xf: Array[Transform3D] = []
		for i in 70:
			var med := rng.randf() < 0.6
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.5)), Vector3(rng.randf_range(-19, -9.8) if med else rng.randf_range(24, 52), 0.16 if med else -0.03, rng.randf_range(-300, 44))))
		Build.many(self, parts[0], bark, xf); Build.many(self, parts[1], dry if v % 2 else leaf, xf)

func _buildings() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stretch.json"))
	var tints := [Color(0.90, 0.80, 0.64), Color(0.86, 0.82, 0.76), Color(0.80, 0.68, 0.52), Color(0.92, 0.88, 0.80)]
	for b: Dictionary in data.buildings:
		var pts := PackedVector2Array()
		for p: Array in b.pts: pts.append(Vector2(p[0], p[1]))
		# OSM has no heights here, so these are guesses until we have photos
		var lv: float = b.levels if b.levels > 0 else (9.0 if "Hotel" in b.name else (5.0 if b.name != "" else 2.0))
		_block(pts, lv * 3.6, tints[rng.randi() % 4], 1.0 if b.name in ["جالريا 40", "أركان بلازا مول"] else 0.0)
	# the map misses the housing behind the front row: simple blocks far back
	for i in 90:
		var left := i % 2 == 0
		var w := rng.randf_range(14, 24); var d := rng.randf_range(12, 18)
		var o := Vector2(rng.randf_range(-430, -270) if left else rng.randf_range(90, 330), 120 - i * 14.0 + rng.randf_range(-6, 6))
		if left and o.y > -520 and o.x < -200 and o.y < 60: o.x -= 180
		_block(PackedVector2Array([o, o + Vector2(w, 0), o + Vector2(w, d), o + Vector2(0, d)]), rng.randi_range(4, 6) * 3.2, tints[rng.randi() % 4], 0.0)

func _villas() -> void:
	# low walled compounds between the road and the blocks, both sides (not on the map, stand-ins)
	var wall := Build.pbr("concrete_wall_009", 3.0, Color(1.0, 0.93, 0.80))
	Build.box(self, Vector3(0.3, 2.6, 620), Vector3(WEST_X - 42, 1.25, -330), wall)
	Build.box(self, Vector3(0.3, 2.4, 760), Vector3(62, 1.15, -560), wall)
	for i in 34:
		var left := i % 2 == 0
		var z := -40.0 - i * 17.0
		var x := rng.randf_range(-98, -84) if left else rng.randf_range(70, 80)
		if not left and z > -190: continue
		var w := rng.randf_range(11, 15); var d := rng.randf_range(12, 16)
		_block(PackedVector2Array([Vector2(x, z), Vector2(x + w, z), Vector2(x + w, z + d), Vector2(x, z + d)]), rng.randi_range(2, 4) * 3.2, [Color(0.93, 0.86, 0.72), Color(0.86, 0.75, 0.60), Color(0.92, 0.90, 0.85)][rng.randi() % 3], 0.0)

func _block(pts: PackedVector2Array, h: float, tint: Color, glass: float) -> void:
	if Geometry2D.is_polygon_clockwise(pts): pts.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	for i in pts.size():
		var a := pts[i]; var b := pts[(i + 1) % pts.size()]; var l := a.distance_to(b)
		var n := maxf(1.0, roundf(l / 3.4)) * 3.4
		Build.quad(st, Vector3(b.x, -0.5, b.y), Vector3(b.x, h, b.y), Vector3(a.x, h, a.y), Vector3(a.x, -0.5, a.y), Vector2(u, 0), Vector2(u, h), Vector2(u + n, h), Vector2(u + n, 0))
		u += n
	st.generate_tangents()
	var m := Build.shader("res://shaders/facade.gdshader", {"wall": Build.tex("concrete_wall_009_diff"), "wall_n": Build.tex("concrete_wall_009_nor"), "noise": noise, "tint": tint, "glass": glass, "floor_h": 3.6 if glass > 0 else 3.2})
	var body := Build.add(self, st.commit(), m)
	body.material_override.set_shader_parameter("win", Vector2(rng.randf_range(0.36, 0.6), rng.randf_range(0.42, 0.56)))
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tri.size(), 3):
		var t := [pts[tri[k]], pts[tri[k + 1]], pts[tri[k + 2]]]
		if (t[1] - t[0]).cross(t[2] - t[0]) < 0: t.reverse()
		for v: Vector2 in t: roof.set_normal(Vector3.UP); roof.set_uv(v); roof.add_vertex(Vector3(v.x, h - 0.05, v.y))
	Build.add(self, roof.commit(), concrete2)

func _text(s: String, size: float, pos: Vector3, col: Color) -> void:
	var l := Label3D.new()
	l.text = s; l.font = font; l.font_size = 160; l.pixel_size = size / 160.0
	l.modulate = col; l.outline_size = 0; l.position = pos; l.shaded = false; l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(l)

func _signs() -> void:
	# overhead direction sign
	var z := -92.0
	var post := CylinderMesh.new(); post.top_radius = 0.17; post.bottom_radius = 0.2; post.height = 7.6
	for x in [-8.4, 8.4]: Build.add(self, post, steel, Vector3(x, 3.8, z))
	for y in [6.2, 7.4]: Build.box(self, Vector3(17.0, 0.16, 0.16), Vector3(0, y, z), steel)
	for i in 16: Build.box(self, Vector3(0.07, 1.2, 0.07), Vector3(-7.9 + i * 1.05, 6.8, z), steel)
	var blue := Build.flat(Color(0.012, 0.09, 0.30), 0.38)
	for s in [[-3.7, "ميدان لبنان", "Lebanon Sq."], [3.7, "الشيخ زايد", "Sheikh Zayed"]]:
		Build.box(self, Vector3(6.4, 2.7, 0.07), Vector3(s[0], 6.9, z + 0.16), Build.flat(Color(0.85, 0.86, 0.86), 0.4))
		Build.box(self, Vector3(6.22, 2.52, 0.07), Vector3(s[0], 6.9, z + 0.175), blue)
		_text(s[1], 0.95, Vector3(s[0], 7.32, z + 0.23), Color(0.92, 0.93, 0.93))
		_text(s[2], 0.62, Vector3(s[0], 6.22, z + 0.23), Color(0.92, 0.93, 0.93))
	# roadside billboard with our own ad
	var bx := 29.0; var bz := -58.0
	var leg := CylinderMesh.new(); leg.top_radius = 0.5; leg.bottom_radius = 0.6; leg.height = 11
	Build.add(self, leg, steel, Vector3(bx, 5.5, bz))
	Build.box(self, Vector3(15, 6.2, 0.7), Vector3(bx, 13.6, bz), Build.flat(Color(0.22, 0.22, 0.23), 0.6, 0.5))
	Build.box(self, Vector3(14.6, 5.8, 0.05), Vector3(bx, 13.6, bz + 0.37), Build.flat(Color(0.58, 0.10, 0.008), 0.5))
	_text("OCTOBER HUNTERS", 1.45, Vector3(bx, 14.7, bz + 0.42), Color(1, 1, 1))
	_text("المحور مش للكل", 1.6, Vector3(bx, 12.3, bz + 0.42), Color(0.05, 0.05, 0.05))

func _car(path: String, pos: Vector3) -> void:
	var car: Node3D = (load(path) as PackedScene).instantiate()
	add_child(car)
	car.rotate_y(PI)
	# the file uses glTF transmission, which the engine ignores: give it real tinted glass
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.012, 0.016, 0.018, 0.62); glass.roughness = 0.03; glass.metallic_specular = 0.75
	for m: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		for i in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(i)
			if mt and mt.resource_name == "Glass": m.set_surface_override_material(i, glass)
			elif mt and mt.resource_name.begins_with("Paint 1"):
				var pm: StandardMaterial3D = mt.duplicate()
				pm.albedo_color = Color(pm.albedo_color.r * 0.52, pm.albedo_color.g * 0.40, pm.albedo_color.b * 0.40); pm.metallic = 0.55; pm.roughness = 0.30; pm.clearcoat_enabled = true; pm.clearcoat = 1.0; pm.clearcoat_roughness = 0.03
				m.set_surface_override_material(i, pm)
	# tyres touch y 0 in the file; the bounding box is no use because the wheels are stored rotated
	car.position = pos + Vector3(0, 0.10 - absf(pos.x) * 0.012, 0)
	for n in ["WheelFrontL", "WheelFrontR"]:
		var wheel: Node3D = car.find_child(n, true, false)
		var rear: Node3D = car.find_child(n.replace("Front", "Rear"), true, false)
		if wheel and rear: wheel.basis = rear.basis
	# a probe gives the paint a clean reflection instead of the coarse global one
	var probe := ReflectionProbe.new()
	probe.size = Vector3(60, 24, 60); probe.position = car.position + Vector3(0, 1.6, 0); probe.max_distance = 400
	probe.update_mode = ReflectionProbe.UPDATE_ONCE; probe.enable_shadows = true; probe.cull_mask = 1
	for m: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false): m.layers = 2
	add_child(probe)
	car.name = "Car"
