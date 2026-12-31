class_name Car extends RigidBody3D
# Simulated car: four sprung wheels, slip based tyres with a friction circle, engine + gearbox + differentials,
# anti-roll bars, aerodynamics, and damage that bends the body and hurts the handling.
# Input: throttle, brake, steer (-1 left .. 1 right), handbrake, nitro. Nose is -z.

class Wheel extends RefCounted:
	var jolt := 0.0             # a pothole or a bump under it now, metres (game/rough.gd)
	var at: Vector3
	var r := 0.31
	var front := false
	var k := 0.0
	var c := 0.0
	var rest := 0.0
	var node: Node3D
	var rotor: MeshInstance3D
	var carrier: Node3D
	var last_heat := -1.0
	var spin := 0.0
	var turn := 0.0
	var press := 0.0
	var load := 0.0
	var ground := false
	var slip := 0.0
	var pos := Vector3.ZERO
	var nrm := Vector3.UP
	var surf := 1.0
	var ratio := 0.0
	var side := 0.0
	var torque := 0.0
	var braking := 0.0
	var bent := 0.0           # leans after a deep blow beside it
	var loud := 0.0
signal crashed(strength: float, at: Vector3, other: Node, dv: Vector3)
signal shifted
signal popped                    # backfire

var spec: Dictionary
var id := ""
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var handbrake := false
var nitro_on := false
var nitro := 0.35            # 0..1
var engine_on := true
var remote := false          # driven by another computer: only follows received states
var assist := 1.0            # 1 = helps a keyboard player keep the car straight
var pro := false             # a computer driver: knows the car, so it floats less and does not lose it
var calm := 1.0              # how planted this car is at speed, 0 floats .. 1 on rails (Garage, changed by the workshop)
var gust := 0.0              # its own clock for the wind and the road that push it about
var swim := 0.0              # turning rate the body has really taken up, and how fast that changes: a loose car comes late and swings past
var swim_v := 0.0

var gear := 1                # -1 reverse, 0 neutral
var rpm := 900.0
var shift_wait := 0.0
var speed := 0.0             # m/s forwards
var steer_now := 0.0
var wheels: Array[Wheel] = []
var ray := PhysicsRayQueryParameters3D.new()
var blink := 0               # indicators: 0 off, 1 left, 2 right, 3 flipping from side to side
var blink_t := 0.0           # since they were switched; lit at once on the press
var sides: Array[MeshInstance3D] = []   # their lamps: [right, left]
var skid := 0.0              # loudest tyre slip, for sound and smoke
var health := 1.0
var easy := false              # arcade handling: goes where it is pointed, catches itself, drifts on the handbrake
var road_yaw := NAN            # where the road goes, to line up with it while the wheel is let go
var drift := 0.0              # seconds of the present handbrake slide
var tough := false              # no dents and no loss of power, only the push
var pull := 0.0              # bent steering
var grip := 1.0              # changed by oil, water, nails
var drag_extra := 0.0
var power_cut := 1.0
const Loss := preload("res://vehicles/loss.gd")
var lost := Vector4.ZERO       # bumpers and mirrors, see loss.gd
var dents: Array = []        # [place, radius, push, scrape]
var mats: Array[ShaderMaterial] = []
var body: Node3D
var lamps: Array[ShaderMaterial] = []
var size := Vector3(1.8, 1.4, 4.4)
var hit_wait := 0.0
var last_v := Vector3.ZERO
var touching := 0
var net_pos: Transform3D
var net_v := Vector3.ZERO
var net_age := 0.0            # seconds since the last news
var braking := false
var air := 0.0                # air suspension: metres it can lie down, 0 = not fitted
var air_set := 0.0            # where the driver wants it: metres down, below 0 lifted
const AIR_UP := 0.09
var air_y := 0.0              # how far down it stands now
var low_y := 0.0              # and while driving
var trip: Trip                # hit by oil, nails, water or smoke
var flat := -1                # the wheel without air

static func make(id_: String, colour: Color, dirt := 0.2) -> Car:
	var c := Car.new(); c.id = id_; c.spec = Garage.spec(id_); c.name = id_
	c._build(colour, dirt); return c

# the owner's changes on the picture part of a car: works on the one in the menu too
static func fit(n: Node3D, ms: Array, t: Dictionary) -> void:
	for a: ShaderMaterial in ms:
		var k: String = a.get_meta("kind", "")
		if k == "paint": a.set_shader_parameter("art", float(t.art)); a.set_shader_parameter("matt", float(t.matt))
		elif is_rim(a): var c: Color = Garage.RIMS[t.rim]; a.set_shader_parameter("rim", Vector4(c.r, c.g, c.b, c.a))
	tag(n, t.plate)
	var way_: Array = preload("res://visual/custom.gd").stance(t.get("kit", {}))
	if way_.any(func(x): return x != null): n.set_meta("stance", way_)
	elif n.has_meta("stance"): n.remove_meta("stance")
	if n.scene_file_path.ends_with("/f80.scn"): preload("res://visual/bmw_kit.gd").roof(n, ms, t.get("kit", {}))
	if not t.get("kit", {}).is_empty(): preload("res://visual/custom.gd").dress(n, ms, n.scene_file_path.get_file().get_basename(), preload("res://visual/custom.gd").normalize(t.kit))
static func is_rim(a: ShaderMaterial) -> bool: return a.shader.resource_path.get_file() in ["car_wheel.gdshader", "car_rim.gdshader"]
static func tag(n: Node3D, text: String) -> void:   # the owner's number, or the one the car came with
	for e in 2:
		var p := n.get_node_or_null("Plate%d" % e) as MeshInstance3D
		if not p: continue
		for c in p.get_children(): p.remove_child(c); c.queue_free()
		if not p.has_meta("no"): p.set_meta("no", p.get_instance_shader_parameter("no"))
		p.set_instance_shader_parameter("no", 15.0 if text != "" else p.get_meta("no"))
		if text == "": continue
		var bar := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.0025, 0.098); bar.mesh = q; bar.material_override = Build.flat(Color(0.02, 0.021, 0.024), 0.8); bar.position = Vector3(0.004, -0.030, 0.002); bar.visibility_range_end = 32.0; bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(bar)
		for h in 2:   # digits on the left, letters on the right, each letter by itself
			var l := Label3D.new(); l.text = Garage.digits(text) if h == 0 else " ".join(Garage.letters(text).split("")); l.font = plate_font(); l.font_size = 128; l.outline_size = 0; l.modulate = Color(0.012, 0.013, 0.016); l.shaded = true; l.double_sided = false; l.render_priority = 1; l.visibility_range_end = 32.0; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var w := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x; l.pixel_size = minf(0.158 / maxf(w, 1.0), 0.00092 if h == 0 else 0.00074); l.position = Vector3(-0.090 if h == 0 else 0.094, -0.030 if h == 0 else -0.024, 0.004); p.add_child(l)
static var pf: FontVariation
static func plate_font() -> Font:
	if not pf: pf = FontVariation.new(); pf.base_font = load("res://assets/fonts/Cairo.ttf"); pf.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	return pf
func suit(t: Dictionary) -> void:
	fit(body, mats, t); var d: float = Garage.LOWS[t.low]
	if not t.get("kit", {}).is_empty(): set_meta("custom", preload("res://visual/custom.gd").normalize(t.kit))   # its sound, see Voice
	low_y = d; air_y = d; air_set = d; air = preload("res://visual/custom.gd").air_drop(id) if t.get("kit", {}).get("air", 0) else 0.0; _stand()
	for w in wheels:   # the workshop may have put other brakes in
		if w.node: w.rotor=w.node.get_node_or_null("Rotor"); w.carrier=w.node.get_node_or_null("Carrier"); w.last_heat=-1.
func _stand() -> void:   # the body over its wheels
	var points: Array = body.get_meta("wheels")
	for i in wheels.size(): wheels[i].at.y = points[i][0].y + air_y
	body.get_node("Under").position.y = 0.028 + air_y
# A body that comes down passes over its tyres only when they stand inside the wings: the lower, the further in they go and the more they lean, as on real cars with air.
static var tucks := {}
static func tuck(n: Node3D, i: int) -> float:   # how far in this wheel must go to be covered
	var id_ := n.scene_file_path.get_file().get_basename(); var key := "%s%d%d" % [id_, i, int(n.get_node(NodePath(["FL", "FR", "RL", "RR"][i])).has_node("WheelTyre"))]
	if tucks.has(key): return tucks[key]
	var c: float = absf(n.get_meta("wheels")[i][0].x); var w: Node3D = n.get_node(NodePath(["FL", "FR", "RL", "RR"][i])); var q: Vector4 = w.get_meta("rim", Vector4(0.72, 0.1, -0.1, 0.1)); var edge := 9.0; var skin: Array = skins.get(id_, [])
	for ring in (2 if skin.size() else 0):
		var l: Array = skin[(0 if i < 2 else 2) + ring]
		for k in range(5, 18): if l[k] > c + 0.02: edge = minf(edge, l[k])
	var o := clampf(c + q.w + 0.012 - edge, 0.0, 0.11) if edge < 9.0 else 0.04; tucks[key] = o; return o
static func settle(n: Node3D, i: int, down: float) -> Transform3D:   # [lean and place] of a wheel under a body that stands so much lower
	var k := smoothstep(0.02, 0.075, down); var s := signf(n.get_meta("wheels")[i][0].x); var out := -tuck(n, i) * k; var lean := 0.085 * k
	if n.has_meta("stance"):   # the owner says where they stand (the workshop)
		var q: Array = n.get_meta("stance"); var a := 0 if i < 2 else 1
		if q[a] != null: out = q[a]
		if q[2 + a] != null: lean = q[2 + a]
	return Transform3D(Basis(Vector3.BACK, lean * s), Vector3(s * out, sin(lean) * 0.055, 0))   # on its edge a tyre stands a little higher
func lift(way: float, d: float) -> bool:   # the driver holds the key: up (1) or down (-1), as far as he likes. False at the end of the way
	var to := clampf(air_set - way * d * 0.065, -AIR_UP, maxf(air, low_y)); var more := absf(to - air_set) > 0.00001; air_set = to; return more
func _lift(d: float) -> void:   # the bags fill and empty slowly
	if air_y != air_set: sleeping = false; air_y = move_toward(air_y, air_set, d * 0.10); _stand()
const NEAR := 46.0              # beyond this a car is one light piece
static var light := {}           # car -> its lighter pieces for the distance (tools/far_fix.gd), for the models whose own were as heavy as the car
static func lighten(n: Node3D, near: float = [30.0, 38.0, NEAR][Prefs.d.quality] * Prefs.reach(), done := false) -> void:   # done: it has its light pieces already
	if not n.has_node("Far"): return
	var id_ := n.scene_file_path.get_file().get_basename(); var low: bool = Prefs.d.quality == 0; var lk := id_ + str(low)
	if not done and not light.has(lk):
		light[lk] = {}
		for k in ["Far", "Shade"] + (["Body", "FL", "FR", "RL", "RR"] if low else []):   # on the lightest level also the car itself (tools/body_fix.gd)
			var p := "res://assets/light/%s_%s.res" % [id_, k.to_lower()]
			if not ResourceLoader.exists(p) or not n.has_node(k): continue
			var o: ArrayMesh = load(p); var own: Mesh = n.get_node(k).mesh; light[lk][k] = o
			for i in o.get_surface_count(): if not o.surface_get_material(i): o.surface_set_material(i, own.surface_get_material(i))
	if not done: for k in light[lk]: if n.has_node(k): (n.get_node(k) as MeshInstance3D).mesh = light[lk][k]
	for m: MeshInstance3D in n.get_children():
		if m.name == "Far": m.visibility_range_begin = near; m.visibility_range_begin_margin = 2.0
		elif m.name == "Shade": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; m.visibility_range_end = near; m.visibility_range_end_margin = 2.0
		else: m.visibility_range_end = near; m.visibility_range_end_margin = 2.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.lod_bias = ([0.35, 0.4, 0.7] if m.name == "Far" else [0.35, 0.8, 1.0])[Prefs.d.quality] * (1.5 if Prefs.most() else 1.0)   # Far has simple steps made for it (tools/far_fix.gd --steps)
static func model(id_: String, colour: Color, dirt := 0.2, own := true) -> Dictionary:
	# the picture part only, also used by traffic and the menu
	var n: Node3D = (load("res://assets/cars/%s.scn" % id_) as PackedScene).instantiate(); var ms: Array[ShaderMaterial] = []; var br: Array[ShaderMaterial] = []; var seen := {}
	if own and id_ in ["cerato", "carens"]: preload("res://visual/kia.gd").body(n, id_)
	lighten(n)
	for w in ["FL", "FR", "RL", "RR"]:   # the paint of the rims stops before the drum behind them
		var q := n.get_node_or_null(w) as MeshInstance3D
		if q and q.has_meta("rim"): q.set_instance_shader_parameter("hub", Vector2(signf(q.position.x), (q.get_meta("rim") as Vector4).y))
	for m: MeshInstance3D in n.get_children():
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_material(i) as ShaderMaterial
			if not a: continue
			if own:
				if not seen.has(a): seen[a] = a.duplicate(); ms.append(seen[a])
				a = seen[a]; m.set_surface_override_material(i, a)
			if own and id_ in ["cerato", "carens"]: preload("res://visual/kia.gd").finish(id_, m.name, i, a)
			var k: String = a.get_meta("kind", ""); if k == "paint" or k == "glass": a.set_shader_parameter("half_car", Vector2(n.get_meta("size").x, n.get_meta("size").z) * 0.5)
			if id_ == "e36" and m.name == "Body":
				if i==2: a.set_shader_parameter("old_sticker",true)
				if i==0: a.set_shader_parameter("double_lens",true)
			if id_ == "evo9" and m.name == "Body" and i == 1:
				a.set_shader_parameter("evo_optics", true)
				if not br.has(a): br.append(a)
			a.set_shader_parameter("dirt", dirt)
			if k == "paint" or k == "far": a.set_shader_parameter("paint", colour)
			if k == "brake" and not br.has(a):
				br.append(a); a.set_shader_parameter("coat", 1.0)
				if own and a.get_shader_parameter("alb"): a.set_shader_parameter("col", Color(0.5, 0.42, 0.42))   # a deep lens, not pink plastic
	for part: Array in [["Roof", "roof", ["cerato", "sportage"]], ["Arches", "arch", ["cerato", "lancermid"]]]:   # holes in the roofs of these two models (dev/roof_patch.gd) and torn wheel arches (tools/arch_lip.gd)
		if not id_ in part[2] or not ResourceLoader.exists("res://assets/cabin/%s_%s.res" % [id_, part[1]]): continue
		var pm := MeshInstance3D.new(); pm.mesh = load("res://assets/cabin/%s_%s.res" % [id_, part[1]]); pm.name = part[0]; var of: Array = pm.mesh.get_meta("of"); pm.material_override = (n.get_node(NodePath(of[0])) as MeshInstance3D).get_active_material(of[1]); pm.visibility_range_end = 60.0; pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(pm)
	if own: preload("res://visual/brakes.gd").fit(n, id_); preload("res://visual/exhaust.gd").stock(n, id_)
	if own and id_ in ["f30", "f80"]: preload("res://visual/bmw_lamps.gd").fit(n, ms, br)
	if own: _house(n)
	elif id_ in ["corolla80", "lada2107b", "vaz2104", "swift", "duster", "punto", "mazda3", "logan"]: _wells(n)
	if id_ == "x5m": preload("res://visual/logo.gd").pane(n, id_)
	_plates(n, id_,own); return {"node": n, "mats": ms, "brake": br}
# a whole black inner wing over all four wheels: the models have torn ones or none, and one looked past the wheel into the car
static var sills: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/fit.json"))
static var skins: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wells.json"))   # how far out the body stands round every wheel (tools/wells_fit.gd): the wing stays under it
static func _house(n: Node3D) -> void:
	var W: Array = n.get_meta("wheels"); var b = preload("res://visual/rims.gd").new(); var N := 22 if Prefs.d.quality > 0 else 10
	for w in 4:
		var c: Vector3 = W[w][0]; var s := signf(c.x); var q: Vector4 = n.get_node(["FL", "FR", "RL", "RR"][w]).get_meta("rim", Vector4(0.72, 0.1, -0.1, 0.1)) if n.has_node(["FL", "FR", "RL", "RR"][w]) else Vector4(0.72, 0.1, -0.1, 0.1)
		var r: float = W[w][1] * 1.14; var wide: float = W[w][1] * 1.42; var x0 := q.z - 0.055; var x1 := q.w - 0.075; var low := maxf(c.y - W[w][1] * 0.42, 0.17)
		if sills.has(n.scene_file_path.get_file().get_basename()): low = maxf(low, float(sills[n.scene_file_path.get_file().get_basename()].sill[0 if w < 2 else 10][1]) - 0.045)   # not lower than the body beside it
		var at := func(a: float, x: float, k: float) -> Vector3: return Vector3(c.x + s * x, maxf(c.y + sin(a) * k, low), c.z + cos(a) * k)
		var skin: Array = skins.get(n.scene_file_path.get_file().get_basename(), [])
		var edge := func(j: int, ring: int) -> float:   # how far out the wing may stand at this angle
			if skin.is_empty(): return x1
			var t := float(j) / N * 22.0; var l: Array = skin[(0 if w < 2 else 2) + ring]; var v := 9.0; var here := false
			for k in range(maxi(floori(t) - 1, 0), mini(ceili(t) + 1, 22) + 1):
				if l[k] > (absf(c.x) - 0.02 if ring == 1 else 0.0): v = minf(v, l[k]); here = here or absf(k - t) < 1.0
			if not here: return x1 if ring == 1 and sin(lerpf(-0.42, PI + 0.42, float(j) / N)) > 0.25 else x0
			return clampf(v - absf(c.x) - (0.014 if ring == 1 else 0.035), x0, x1)
		for i in N:
			var e0: float = edge.call(i, 1); var e1: float = edge.call(i + 1, 1); var f0 := minf(e0, edge.call(i, 0)); var f1 := minf(e1, edge.call(i + 1, 0))
			var a := lerpf(-0.42, PI + 0.42, float(i) / N); var d := lerpf(-0.42, PI + 0.42, float(i + 1) / N); var na := Vector3(0, -sin(a), -cos(a)); var nd := Vector3(0, -sin(d), -cos(d)); var o := Vector3(s, 0, 0)
			b._quad("dark", at.call(a, x0, r), at.call(d, x0, r), at.call(d, e1, r), at.call(a, e0, r), na, nd, nd, na)
			b._quad("dark", at.call(a, e0, r), at.call(d, e1, r), at.call(d, f1, wide), at.call(a, f0, wide), o, o, o, o)
			b._tri("dark", Vector3(c.x + s * x0, low, c.z), at.call(a, x0, r), at.call(d, x0, r), o, o, o)
	var m := MeshInstance3D.new(); m.mesh = b._mesh(); m.name = "Wells"; var k := Build.flat(Color(0.012, 0.012, 0.013), 0.95); k.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 30.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.add_child(m)
# the files without an inner wing: from outside one looked past the wheel at the legs of the driver
static func _wells(n: Node3D) -> void:
	var W: Array = n.get_meta("wheels"); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in 2:
		var c: Vector3 = W[w][0]; var r: float = W[w][1] * 1.13; var s := signf(c.x); var x0 := absf(c.x) - 0.20; var x1 := absf(c.x) + 0.03
		for i in 14:
			var a := deg_to_rad(lerpf(-200.0, 20.0, i / 14.0)); var b := deg_to_rad(lerpf(-200.0, 20.0, (i + 1) / 14.0))   # over the wheel, from behind it to before it
			var p := func(q: float, x: float, k: float) -> Vector3: return Vector3(s * x, maxf(c.y - sin(q) * r * k, 0.17), c.z + cos(q) * r * k)
			for v in [p.call(a, x0, 1.0), p.call(b, x0, 1.0), p.call(b, x1, 1.0), p.call(a, x0, 1.0), p.call(b, x1, 1.0), p.call(a, x1, 1.0), Vector3(s * x0, c.y, c.z), p.call(a, x0, 1.0), p.call(b, x0, 1.0)]: t.add_vertex(v)
	t.generate_normals(); var m := MeshInstance3D.new(); m.mesh = t.commit(); m.name = "Wells"; var k := Build.flat(Color(0.012, 0.012, 0.013), 0.95); k.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 30.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.add_child(m)
static var PLATES: Dictionary = {}
static var plate_no := 0
static func _plates(n: Node3D, id_: String, personal:=false) -> void:   # number plates on both ends and the dark contact shade under the car
	if PLATES.is_empty():
		PLATES = JSON.parse_string(FileAccess.get_file_as_string("res://data/plates.json")); var q := QuadMesh.new(); q.size = Vector2(0.37, 0.185); q.material = Build.shader("res://shaders/plate.gdshader", {"alb": load("res://assets/ui/plates.webp")}); PLATES["mesh"] = q
		var g := PlaneMesh.new(); g.size = Vector2(1, 1); g.material = Build.shader("res://shaders/under.gdshader", {}); g.material.render_priority = -1; PLATES["under"] = g
	var size: Vector3 = n.get_meta("size"); plate_no += 7
	var no := 24 + plate_no % 4 if id_ in ["dump", "kamaz", "garbage", "tanker"] else 28 + plate_no % 4 if id_ in ["bus", "ambulance"] else 16 + plate_no % 8 if id_ in ["hiace", "lada2107b", "sprinter2"] else plate_no % 15
	if personal and no < 15: no = posmod(id_.hash(),15)
	for e in 2:
		var a: Array = PLATES.get(id_, [[], []])[e]
		if a.is_empty(): continue
		var m := MeshInstance3D.new(); m.mesh = PLATES.mesh; m.name = "Plate%d" % e; m.position = Vector3(0, a[0], a[1]); m.rotation = Vector3(atan(a[2]) if e == 0 else atan(a[2]), PI if e == 0 else 0.0, 0)
		m.scale = Vector3(a[3], 1.0 if a[3] < 1.2 else 1.08, 1); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 32.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.set_instance_shader_parameter("no", float(no)); n.add_child(m)
	var u := MeshInstance3D.new(); u.mesh = PLATES.under; u.name = "Under"; u.scale = Vector3(size.x + 0.9, 1, size.z + 0.9); u.position.y = 0.028; u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; u.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	u.visibility_range_end = 90.0; u.set_instance_shader_parameter("box", Vector2(size.x, size.z))
	if SunShade.used() and Prefs.d.quality == 0:   # no real sun shadows on this level: the shade under the car also falls away from the sun
		var far := minf(size.y, 3.0) * 0.8 * SunShade.LONG; u.scale += Vector3(far * 2.0, 0, far * 2.0); u.set_instance_shader_parameter("grow", Vector2(far, far))
	var wh: Array=n.get_meta("wheels")
	u.set_instance_shader_parameter("axles",Vector4(absf(wh[0][0].x),wh[0][0].z,absf(wh[2][0].x),wh[2][0].z))
	n.add_child(u)

var pilot: Person
var cabin: Cabin
var mate: Person
# puts people in the seats; an empty name leaves the seat empty
func crew(driver_look: String, mate_look := "") -> void:
	if spec.get("closed", false): return
	var a := people(body, id, driver_look, mate_look); pilot = a[0]; mate = a[1]; cabin = Cabin.new(); body.add_child(cabin); cabin.build(body, id)
	if Prefs.d.quality == 0:   # seats and dashboard only for eyes inside or right beside the car: as many triangles as the car itself
		for g in cabin.find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = minf(g.visibility_range_end, 3.2) if g.visibility_range_end > 0.0 else 3.2
	for p in [pilot, mate, cabin]:
		if p: for m in p.find_children("*", "GeometryInstance3D", true, false): m.layers = Weather.IN
	if not int(get_meta("custom", {}).get("glass", 0)):   # film the owner chose keeps its own darkness
		for m in mats:
			if m.get_meta("kind", "") == "glass": m.set_shader_parameter("alpha", 0.46)
static func seat_of(n: Node3D, id_: String) -> Vector3:
	if n.has_meta("hip"): return n.get_meta("hip")   # behind the wheel the model came with
	var W: Array = n.get_meta("wheels"); var s: Dictionary = Garage.SPECS.get(id_, Garage.TRAFFIC.get(id_, {})); return Vector3(s.get("seat_x", 0.36), (n.get_meta("size") as Vector3).y - s.get("roof", 0.99), (W[0][0].z + W[2][0].z) * 0.5 + s.get("seat_z", 0.12))
static func people(n: Node3D, id_: String, driver_look: String, mate_look := "") -> Array:
	var seat := seat_of(n, id_); var o := [null, null]; seat.y -= {"swift": 0.11, "sportage": 0.09, "cerato": 0.06, "amggt": 0.09, "p930": 0.08, "punto": 0.07, "xlv": 0.13}.get(id_, 0.0)   # their roofs are lower than their aerials say: heads stay inside
	for q in [[driver_look, -1.0, false], [mate_look, 1.0, true]]:
		if q[0] == "": continue
		var p := Person.make(q[0], q[2]); p.position = Vector3(seat.x * q[1], seat.y, seat.z); p.rotation.y = PI; p.ground = 0.19 - seat.y; p.lift = clampf((n.get_meta("size") as Vector3).y + 0.08 - seat.y - 0.99, 0.0, 0.32)
		if n.has_node("Steer"): var sw: Vector3 = n.get_node("Steer").position; p.wheel_at = Vector3(0, sw.y - seat.y, seat.z - sw.z)
		n.add_child(p); o[1 if q[2] else 0] = p
	return o
func _people(d: float) -> void:
	if not pilot: return
	_push = lerpf(_push, clampf((speed - _was) / maxf(d, 0.001) / 9.81, -1.3, 1.3), 0.2); _was = speed; var g := Vector2(clampf(angular_velocity.y * speed / 9.81, -1.3, 1.3), -_push); pilot.steer = clampf(-steer_now * 3.2, -1.6, 1.6); pilot.sway = g; cabin.turn(-steer_now * 3.2 * 1.5); cabin.swing(g, d)
	if mate: mate.sway = g
var dome: MeshInstance3D
func shell(on: float, burst := false) -> void:   # the shield: a thin glassy skin around the car
	if not dome:
		dome = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 32; s.rings = 16; dome.mesh = s; dome.scale = Vector3(size.x * 1.55, size.y * 1.7, size.z * 1.32); dome.position.y = size.y * 0.45; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; dome.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; dome.material_override = Build.shader("res://shaders/shield.gdshader", {}); dome.material_override = dome.material_override.duplicate(); add_child(dome); dome.set_meta("k", 0.0)
	var e := dome.create_tween(); dome.visible = true; var m: ShaderMaterial = dome.material_override
	if burst: m.set_shader_parameter("hit", 1.0); e.tween_method(func(x: float): m.set_shader_parameter("hit", x); m.set_shader_parameter("on", x), 1.0, 0.0, 0.45)
	else: m.set_shader_parameter("hit", 0.0); e.tween_method(func(x: float): m.set_shader_parameter("on", x), 1.0 - on, on, 0.35)
	e.tween_callback(func(): dome.visible = on > 0.0)
func cheer(t := 1.3) -> void:
	if mate: mate.cheer = t
var _push := 0.0
var _way := 0.0
var shiny: Array[ShaderMaterial] = []   # paint and glass: the street slides over them
var _was := 0.0

func _build(colour: Color, dirt: float) -> void:
	grime=dirt
	var m := model(id, colour, dirt); body = m.node; mats = m.mats; lamps = m.brake; add_child(body); shiny.assign(mats.filter(func(q): return q.get_meta("kind", "") in ["paint", "glass"]))
	size = body.get_meta("size"); var W: Array = body.get_meta("wheels")
	mass = spec.mass + 75.0; center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, spec.get("cg", 0.48), lerpf(W[0][0].z, W[2][0].z, 1.0 - spec.get("front", 0.56)))
	var I := Vector3(size.z * size.z + 1.3, size.z * size.z + size.x * size.x, size.x * size.x + 1.6) * mass / 12.0
	inertia = Vector3(I.x * 1.0, I.y * 1.08, I.z * 1.1)
	continuous_cd = true; contact_monitor = true; max_contacts_reported = 8; can_sleep = false; linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE; linear_damp = 0.0; angular_damp = 0.12
	collision_layer = 2; collision_mask = 1 | 2 | 4
	var pm := PhysicsMaterial.new(); pm.friction = 0.35; pm.bounce = 0.12; physics_material_override = pm
	var hull: PackedVector3Array = body.get_meta("hull"); var low := PackedVector3Array(); var top := PackedVector3Array(); var belt := size.y * 0.66
	for p in hull:
		if p.y <= belt: low.append(Vector3(p.x, maxf(p.y, 0.28), p.z))
		if p.y >= belt - 0.3: top.append(p)
	for s: PackedVector3Array in [low, top]:
		if s.size() < 8: continue
		var sh := ConvexPolygonShape3D.new(); sh.points = s; sh.margin = 0.02; var cs := CollisionShape3D.new(); cs.shape = sh; add_child(cs)
	calm = spec.get("calm", 0.7); gust = float(absi(id.hash()) % 97); mu_ = spec.mu; peak_ = deg_to_rad(spec.get("peak", lerpf(10.0, 6.4, calm))); tc_ = spec.get("tc", 0.6) * maxf(0.2, spec.get("esc", 1.0)); roll_ = spec.get("roll", 0.16)
	var g := 9.81 * mass; var fr: float = spec.get("front", 0.56)
	for i in 4:
		var w: Array = W[i]; var front := i < 2; var load_ := g * (fr if front else 1.0 - fr) * 0.5
		var hz: float = spec.get("hz", 1.65) * (1.0 if front else 1.08); var k := pow(TAU * hz, 2) * load_ / 9.81
		var n: Node3D = body.get_node_or_null(["FL", "FR", "RL", "RR"][i])
		var x := Wheel.new(); x.at = Vector3(signf(w[0].x) * (absf(W[i][0].x) + absf(W[i ^ 1][0].x)) * 0.5, w[0].y, (W[i][0].z + W[i ^ 1][0].z) * 0.5); x.r = w[1]; x.front = front; x.k = k; x.c = 2.0 * sqrt(k * load_ / 9.81); x.rest = load_ / k; x.node = n; x.load = load_; wheels.append(x)
		if n:
			x.rotor = n.get_node_or_null("Rotor")
			x.carrier = n.get_node_or_null("Carrier")   # caliper and arms: they do not turn
	spec = spec.duplicate(); spec.final = Bench.final(spec, wheels[2].r)
	Loss.fit(self); body_entered.connect(_touched); ray.exclude = [get_rid()]; ray.collision_mask = 1

func _physics_process(d: float) -> void:
	if air > 0.0: _lift(d)
	if remote: _follow(d); return
	hit_wait = maxf(0.0, hit_wait - d); shift_wait = maxf(0.0, shift_wait - d)
	var b := global_basis; var v := linear_velocity; speed = -v.dot(b.z)
	if trip and trip.on() and trip.kind != "smoke": steer = clampf(steer * 0.3, -1, 1)   # the wheel turns, the car does not care
	_steering(d); _engine(d)
	var up := b.y; var space := get_world_3d().direct_space_state; skid = 0.0; touching = 0
	# suspension first: loads must be known before the tyres push
	var damp_k: float = spec.get("damp", 1.0)
	for w in wheels:
		var top: Vector3 = to_global(w.at + Vector3(0, 0.22, 0)); var reach: float = 0.22 + w.r + 0.10
		ray.from = top; ray.to = top - up * reach
		var h := space.intersect_ray(ray); var was: float = w.press; w.ground = not h.is_empty() and h.normal.dot(up) > 0.3
		if not w.ground: w.press = move_toward(was, -0.10, d * 1.5); w.load = 0.0; continue
		touching += 1
		w.press = clampf(0.22 + w.r - top.distance_to(h.position) + w.jolt, -0.10, 0.20); w.pos = h.position; w.nrm = h.normal; w.surf = h.collider.get_meta("grip", 1.0) if h.collider else 1.0
		var rate := clampf((w.press - was) / d, -3.0, 3.0)
		var damp: float = w.c * (0.34 if rate > 0 else 0.50) * damp_k
		var f: float = w.k * (w.press + w.rest - (0.105 if flat >= 0 and wheels[flat] == w else 0.0)) + damp * rate
		if w.press > 0.12: f += (w.press - 0.12) * w.k * 6.0   # bump stop
		w.load = maxf(0.0, f)
	for a in [0, 2]:   # anti-roll bars
		var l := wheels[a]; var r := wheels[a + 1]; var f: float = (l.press - r.press) * l.k * spec.get("bar", 0.9)
		if l.ground: l.load = maxf(0.0, l.load + f)
		if r.ground: r.load = maxf(0.0, r.load - f)
	for w in wheels:
		if not w.ground: _air(w, d); continue
		var off: Vector3 = w.pos - global_position
		apply_force(w.nrm * w.load, off); _tyre(w, off, b, d)
	# air
	var sp := v.length()
	apply_central_force(-v * sp * (0.5 * 1.2 * spec.get("cda", 0.68) + drag_extra)); apply_central_force(-up * sp * sp * spec.get("down", 0.0)); apply_force(up * sp * sp * (1.0 - calm) * 0.34, b.z * wheels[2].at.z * 0.45)   # ordinary cars get lighter with speed, the tail first
	var sway := _sway(d)
	if easy: _arcade(b, up, v, d, sway)
	elif touching >= 3: apply_torque(up * sway * inertia.y * 3.2)
	if not easy and assist > 0.0 and touching >= 3 and speed > 7.0 and not (trip and trip.on()):   # stability control: brakes the spin, not the driver's turn
		var lv := b.inverse() * v; var slide := atan2(lv.x, -lv.z); var yaw := angular_velocity.dot(up); var top_yaw: float = spec.mu * grip * 9.81 / speed
		var want := clampf(-tan(steer_now) * speed / 2.6, -top_yaw, top_yaw); var free := deg_to_rad(18.0 if handbrake else 5.0)
		var over := maxf(0.0, absf(slide) - free); var gain := assist * (1.0 if pro else maxf(0.22, spec.get("esc", 1.0))) * clampf(over * 9.0, 0.0, 1.0) * (0.35 if handbrake else 1.0)
		apply_torque(up * (want * 0.6 - yaw - signf(slide) * minf(over, 0.6) * 2.2) * inertia.y * 7.0 * gain)
	if touching == 0 and sp > 2.0: apply_torque(-angular_velocity * mass * 0.35)
	if throttle < 0.02 and touching >= 3 and sp < 0.6: linear_velocity *= 0.86; angular_velocity *= 0.86   # parked cars do not creep
	_show(d); last_v = v

func _sway(d: float) -> float:   # wind, seams of the road and light steering: rad/s this car turns by itself at speed
	gust += d; var k := (1.0 - calm) * smoothstep(20.0, 50.0, speed) * (0.35 if pro else 1.0); var t := gust
	return k * 0.034 * (0.5 * sin(t * 1.13) + 0.32 * sin(t * 2.37 + 1.7) + 0.5 * sin(t * 0.47 + 0.6))
# Arcade handling on top of the same tyres and springs. The car turns at the rate the driver asks for, its path follows its nose,
# a push or a spin dies out by itself and it never rolls. The handbrake lets the tail out to a steady angle. Heavy cars still turn and pull slower.
func _arcade(b: Basis, up: Vector3, v: Vector3, d: float, sway: float) -> void:
	var I := inertia; var stiff := lerpf(0.13, 1.1, calm); var w := b.inverse() * angular_velocity
	if up.y > 0.2:   # stays upright, also in the air
		var tilt := b.inverse() * up.cross(Vector3.UP); apply_torque(b * Vector3((tilt.x * (0.0 if touching >= 2 else 9.0) - w.x * 2.5 * stiff) * I.x, 0, (tilt.z * 14.0 - w.z * 5.0) * stiff * I.z))
	if touching < 2: drift = 0.0; return
	if trip and trip.on() and trip.kind != "smoke": drift = 0.0; return   # oil, nails and water still work
	var side := v.dot(b.x); var fast := absf(speed); var hold: float = spec.mu * grip * 9.81 * 1.35; var slide := atan2(side, maxf(absf(speed), 0.1)); var hand := handbrake and speed > 7.0
	var want := -tan(steer_now) * speed / 2.6; var top := hold / maxf(fast, 5.0)
	var push := clampf(spec.torque * spec.gears[0] / mass / 1.0, 0.0, 1.6) * throttle   # how much the engine asks of its wheels
	if spec.drive == "fwd" and speed > 9.0: top *= 1.0 - 0.17 * throttle   # pulls its nose wide on the gas
	if hand: want = -steer * minf(1.9, top * 1.5 + 0.35)
	else:
		want = clampf(want, -top, top)
		if not is_nan(road_yaw) and absf(steer) < 0.05 and speed > 8.0:
			var off_ := angle_difference(global_rotation.y, road_yaw)
			if absf(off_) < 0.30: want += clampf(off_ * 2.2, -top * 0.5, top * 0.5)
	if hand or fast < 6.0: swim = w.y; swim_v = 0.0
	else:
		want += sway; var loose := smoothstep(12.0, 42.0, fast); var wn := lerpf(15.0, lerpf(2.7, 13.0, calm), loose); var z := lerpf(1.0, lerpf(0.36, 1.0, calm), loose)
		swim_v += ((want - swim) * wn * wn - 2.0 * z * wn * swim_v) * d; swim += swim_v * d; want = swim
	if hand and absf(slide) > 0.62: want = lerpf(want, 0.0, clampf((absf(slide) - 0.62) * 4.0, 0, 1)) if signf(want) == signf(slide) else want   # a drift, not a spin
	apply_torque(up * clampf((want - w.y) * 11.0, -16.0, 16.0) * I.y * clampf(fast / 4.0, 0.0, 1.0))
	# sideways sliding turns into driving forwards
	var k := (1.1 if hand else 5.0 * lerpf(0.55, 1.1, calm) * (1.0 - 0.45 * minf(push, 1.0) * absf(steer) if spec.drive == "rwd" else 1.0)) * clampf(fast / 6.0, 0.0, 1.0); var f := clampf(-side * k, -hold * 0.8, hold * 0.8); apply_central_force(b.x * f * mass)
	if throttle > 0.1 and speed > 4.0: apply_central_force(-b.z * mass * absf(f) * minf(0.9, absf(tan(slide)) + (0.25 if hand else 0.0)))
	drift = drift + d if hand and absf(slide) > 0.2 else 0.0
	if drift > 0.35: nitro = minf(1.0, nitro + d * 0.10)   # a held slide fills the nitro
func max_steer() -> float:   # radians the driver may ask for at this speed: no more than the tyres can use
	var v := absf(speed); return minf(deg_to_rad(34.0), atan(2.6 * spec.mu * grip * 9.81 / maxf(v * v, 1.0)) + deg_to_rad(lerpf(6.4, 4.2, clampf(v / 55.0, 0.0, 1.0))))
func _steering(d: float) -> void:
	var v := absf(speed); var want := steer * max_steer()
	if easy:   # quick to turn in, quicker to come back, no hidden corrections
		want += pull * 0.35 * clampf(v / 18.0, 0.0, 1.0); var back := absf(want) < absf(steer_now) or signf(want) != signf(steer_now); steer_now = move_toward(steer_now, clampf(want, -0.62, 0.62), d * maxf(max_steer(), 0.05) * (11.0 if back else 6.5) * spec.get("turn", 1.0)); return
	if v > 6.0 and assist > 0.0 and speed > 0:   # front wheels lean towards where the car really travels: catches slides
		var lv := global_basis.inverse() * linear_velocity; var slide := atan2(lv.x, -lv.z)
		want += clampf(slide * 0.75, -0.5, 0.5) * assist * clampf(absf(slide) * 7.0, 0.0, 1.0)
	want += pull * clampf(v / 18.0, 0.0, 1.0)
	steer_now = move_toward(steer_now, clampf(want, -0.62, 0.62), d * lerpf(2.7, 1.25, clampf(v / 45.0, 0, 1)) * spec.get("turn", 1.0))

func electric() -> bool: return spec.get("kind", "") == "e"
func gear_name() -> String: return "R" if gear < 0 else "D" if electric() else str(gear)
func ratio(g: int) -> float: return (-spec.gears[0] if g < 0 else 0.0 if g == 0 else spec.gears[g - 1]) * spec.final
func _engine(d: float) -> void:
	var red: float = spec.redline; var front: bool = spec.drive != "rwd"; var rear: bool = spec.drive != "fwd"; var drive := []
	if front: drive += [wheels[0], wheels[1]]
	if rear: drive += [wheels[2], wheels[3]]
	var spin := 0.0
	for w in drive: spin += w.spin / drive.size()
	# automatic gearbox; brake at standstill selects reverse
	if gear > 0:
		if speed < 0.8 and brake > 0.4 and throttle < 0.1 and shift_wait == 0: gear = -1; shift_wait = 0.25
	elif gear < 0:
		if throttle > 0.1 and speed > -1.5 and shift_wait == 0: gear = 1; shift_wait = 0.2
	var back := gear < 0; var gas := brake if back else throttle; var stop := throttle if back else brake
	if not engine_on: gas = 0.0
	var r := ratio(gear); var road := absf(spin * r) * 60.0 / TAU
	if gear > 0 and shift_wait == 0:
		var est: float = maxf(speed, 0.0) / wheels[2].r
		if est * ratio(gear) * 60 / TAU > red * (0.84 if road > red * 0.985 else 0.955) and gear < spec.gears.size() and road > red * 0.9 and Bench.torque(spec, est * ratio(gear + 1) * 60 / TAU) * ratio(gear + 1) * 0.88 * maxf(gas, 0.3) / wheels[2].r > Bench.hold(spec, speed) * (0.0 if gas < 0.3 else 1.0): gear += 1; shift_wait = spec.get("shift", 0.22); shifted.emit()
		elif gear > 1 and est * ratio(gear - 1) * 60 / TAU < red * lerpf(0.50, 0.80, gas): gear -= 1; shift_wait = 0.14; shifted.emit()
	var clutch := clampf(road / 1600.0, 0.0, 1.0); var target := maxf(lerpf(900.0 + gas * 2300.0, road, clutch), 900.0)
	var ev := electric()
	rpm = lerpf(rpm, road if ev else clampf(target, 850.0, red * 1.03), 1.0 - exp(-d * (40.0 if ev else 16.0)))   # a motor stands still when the car does
	var x := rpm / red; var tq: float = Bench.torque(spec, rpm) * Bench.leash(spec, speed) * Bench.kick(spec, speed)
	if ev and back: tq *= clampf((14.0 + speed) / 0.7, 0.0, 1.0)   # the one gear would reverse as fast as it drives: 50 km/h
	var n := 1.0
	if nitro_on and nitro > 0.0 and gas > 0.3 and not back: n = 1.55; nitro = maxf(0.0, nitro - d * 0.17)
	else: nitro_on = false
	# The clutch disengages at idle. Engine drag can slow a driven wheel, never drive it backwards.
	var coupled := smoothstep(650.0, 1500.0, road) if spin * r > 0.0 else 0.0
	var drag: float = spec.torque * .16 * x * (1.0 - gas) * coupled
	var out: float = (tq * gas * n * lerpf(.45, 1.0, health) * power_cut - drag) * r * .88 if shift_wait == 0.0 else 0.0
	# the slower wheel of a pair gets the larger share (limited slip); all-wheel drive splits front and rear
	for a in [0, 2]:
		var on: bool = front if a == 0 else rear; var share := 0.0
		if on: share = 1.0 if front != rear else (spec.get("split", 0.45) if a == 0 else 1.0 - spec.get("split", 0.45))
		var L := wheels[a]; var R := wheels[a + 1]; var axle := out * share
		# Transfer torque to the slower wheel without reversing the speed difference in one tick.
		var bias: float = minf(absf(axle)*spec.get("lsd",.05), .4*(10.35*L.r*L.r+.9)/d)
		var limit := absf(axle)*.42
		var transfer := clampf((L.spin-R.spin)*bias,-limit,limit)
		L.torque = axle*.5 - transfer
		R.torque = axle*.5 + transfer
	for w in wheels:
		w.braking = stop * spec.brake * mass * w.r * (0.62 if w.front else 0.38) * 0.5
		if handbrake and not w.front: w.braking += mass * 9.0 * w.r * 0.5
	_lamps(stop > 0.05 or handbrake)

var mu_ := 1.0
var peak_ := 0.13
var tc_ := 0.6
var roll_ := 0.16
func _tyre(w: Wheel, off: Vector3, b: Basis, d: float) -> void:
	var a: float = -steer_now if w.front else 0.0; var fw: Vector3 = (-b.z).rotated(b.y, a) if w.front else -b.z; fw = (fw - w.nrm * fw.dot(w.nrm)).normalized(); var side: Vector3 = fw.cross(w.nrm).normalized()
	var arm: Vector3 = off - b * center_of_mass; var vel: Vector3 = linear_velocity + angular_velocity.cross(arm); var vl: float = vel.dot(fw); var vs: float = vel.dot(side); var av: float = absf(vl)
	var r: float = w.r; var tq: float = w.torque; var I: float = 10.35 * r * r + (0.9 if tq != 0.0 else 0.0); var N: float = w.load
	var mu: float = mu_ * grip * w.surf * (spec.get("stop", 1.0) if w.braking > 0.0 else 1.0) * (1.0 - 0.10 * clampf(N / (mass * 2.45) - 1.0, -0.6, 1.4)) * N
	# wheel turns by engine and brakes, then slips against the road; solved in small steps to stay stable
	var h: float = d / 5.0; var FL: float = 0.0; var FS: float = 0.0; var s: float = w.spin; var base: float = maxf(av, 2.2); var an: float = atan2(vs, maxf(av, 1.6)) / peak_; var t: float = 0.0; var kap: float = 0.0
	var abs_: bool = w.braking > 0.0 and not handbrake and av > 3.0; var tc: bool = tc_ > 0.0 and assist > 0.0 and tq > 0.0 and not nitro_on; var bk: float = (w.braking / I + 0.10) * h; var dq: float = tq / I * h; var cap0: float = I / (r * r) / h
	for i in 5:
		s = move_toward(s + dq, 0.0, bk); kap = (s * r - vl) / base
		if abs_ and kap < -0.13: s = lerpf(s, vl / r * 0.90, 0.6); kap = (s * r - vl) / base  # ABS
		if tc and kap > 0.16: s = lerpf(s, vl / r * 1.10, tc_ * 0.5 * assist); kap = (s * r - vl) / base
		var kn: float = kap / 0.095; t = sqrt(kn * kn + an * an); var q: float = 1.55 * t; var f: float = mu * sin(1.42 * atan(q - 0.12 * (q - atan(q)))) / maxf(t, 0.0001); var x: float = f * kn
		if t < 0.5:   # never push harder than what would cancel the slip within this step
			var cap: float = absf(s * r - vl) * cap0 + absf(tq) / r; x = clampf(x, -cap, cap)
		s -= x * r / I * h; FL += x * 0.2; FS -= f * an * 0.2
	w.slip = t; w.ratio = kap
	if av < 1.2 and tq == 0.0 and w.braking > 0.0: FL = -vl * mass * 0.05 / d
	var most: float = absf(vs) * mass * 0.1375 / d; FS = clampf(FS, -most, most); w.spin = s
	# side force acts a little above the ground so arcade cornering does not roll the car over
	apply_force(fw * (FL - signf(vl) * N * 0.012 * minf(av, 1.0)), off); apply_force(side * FS, off + b.y * roll_)
	var loud: float = clampf((t - 1.1) * 0.8, 0.0, 1.0) * clampf(vel.length() / 4.0 + absf(s * r - vl) / 5.0, 0.0, 1.0); w.loud = loud; skid = maxf(skid, loud)

func _lamps(on: bool) -> void:
	if on == braking: return
	braking = on
	for l in lamps: l.set_shader_parameter("light", 2.8 if on else 0.12)
func _air(w: Wheel, d: float) -> void:
	w.spin += w.torque / 3.0 * d; w.spin = move_toward(w.spin, 0.0, (w.braking / 2.0 + 0.5) * d); w.slip = 0.0; w.loud = 0.0

var brake_heat:=0.
var grime:=.12
var last_grime:=-1.
func _show(d: float) -> void:
	var v:=absf(speed)
	var load_brake:=brake if gear>=0 else throttle
	brake_heat=clampf(brake_heat+d*(maxf(load_brake-.19,0.)*v*.018-.047-.0007*v-Weather.wet*.10),0.,1.)
	var sandy:=wheels[2].surf<.8 or wheels[3].surf<.8
	grime=clampf(grime+d*v*((.0016 if sandy else .000028)-.00024*Weather.wet),.02,.86)
	if absf(grime-last_grime)>.008:
		last_grime=grime
		for mat in shiny: mat.set_shader_parameter("dirt",grime)
	_people(d); _way = fmod(_way + speed * d, 11700.0)
	for m in shiny: m.set_shader_parameter("way", _way)
	for w in wheels:
		if not w.node: continue
		w.turn = fmod(w.turn - w.spin * d, TAU)
		if w.rotor:
			if w.last_heat != brake_heat:
				w.last_heat = brake_heat
				w.rotor.set_instance_shader_parameter("heat", brake_heat * (1.0 if w.front else 0.78))
		if w.carrier: w.carrier.rotation.x = -w.turn
		var basis_ := Basis(Vector3.RIGHT, w.turn)
		if w.front or w.bent != 0.0:
			basis_ = Basis(Vector3.UP, -steer_now if w.front else 0.0) * Basis(Vector3.BACK, w.bent) * basis_
		if air_y > 0.02 or body.has_meta("stance"):
			var lie := settle(body, wheels.find(w), air_y); w.node.transform = Transform3D(lie.basis * basis_, w.at + lie.origin + Vector3(0, w.press, 0)); continue
		w.node.transform = Transform3D(basis_, w.at + Vector3(0, w.press, 0))

# ---------- crash ----------
func _touched(_n: Node) -> void: pass
func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if remote: return
	for i in s.get_contact_count():   # a barrier pushes a car back on the road, never up the wall
		var w := s.get_contact_collider_object(i)
		if w and w.get_meta("kind", "") == "rail": s.linear_velocity.y = minf(s.linear_velocity.y, 0.8); break
	if hit_wait > 0.0: return
	var sum := {}   # everything one object pushes with counts as one blow
	for i in s.get_contact_count():
		var j := s.get_contact_impulse(i); var l := j.length()
		if l < 1.0: continue
		var n := s.get_contact_local_normal(i); var o := s.get_contact_collider_object(i)
		if absf(n.dot(global_basis.y)) > 0.85 and o is StaticBody3D and l < mass * 3.0: continue
		if not sum.has(o): sum[o] = [Vector3.ZERO, Vector3.ZERO, 0.0]
		sum[o][0] += n * l; sum[o][1] += s.get_contact_local_position(i) * l; sum[o][2] += l
	var who: Object = null; var best := 0.0
	for o in sum:
		if sum[o][2] > best: best = sum[o][2]; who = o
	if best / mass < 0.7: return          # speed lost in the blow, m/s
	hit_wait = 0.10; hit.call_deferred(sum[who][1] / best, sum[who][0] / mass, who)

func hit(at: Vector3, dv: Vector3, who: Object = null) -> void:
	if dv.dot(to_global(center_of_mass) - at) < 0: dv = -dv
	var s := dv.length(); var into := global_basis.inverse() * dv
	if tough: crashed.emit(s, at, who, dv); return
	health = maxf(0.0, health - maxf(0.0, s - 1.5) * 0.020)   # before the dent: the glass cracks by it
	add_dent(skin(to_local(at), into, size) if absf(into.y) < s * 0.7 else to_local(at), into)
	Loss.judge(self)
	var l := to_local(at)
	if l.z < -size.z * 0.25 and s > 3.0: pull = clampf(pull + signf(l.x) * s * 0.0011, -0.035, 0.035)
	crashed.emit(s, at, who, dv)

# the blow is known one step late, when both cars have moved on: put it back on the outside of the body, where the push came from
static func skin(l: Vector3, push: Vector3, z: Vector3) -> Vector3:
	var o := l
	if absf(push.z) > absf(push.x) * 1.2: o.z = -signf(push.z) * z.z * 0.485
	else: o.x = -signf(push.x) * z.x * 0.48
	return Vector3(clampf(o.x, -z.x * 0.5, z.x * 0.5), clampf(o.y, 0.25, z.y), clampf(o.z, -z.z * 0.5, z.z * 0.5))
func add_dent(l: Vector3, push: Vector3) -> void:
	var s := push.length(); var depth := clampf((s - 0.6) * 0.042, 0.0, 0.50); var rad := clampf(0.38 + s * 0.055, 0.38, 1.25)
	# old dent close by grows instead of using a new place
	for q in dents:
		if (q[0] as Vector3).distance_to(l) < rad * 0.5:
			q[2] = (q[2] + push.normalized() * depth * 0.6).limit_length(0.56); q[3] = minf(1.0, q[3] + s * 0.06); q[1] = maxf(q[1], rad); _send_dents(); return
	if dents.size() >= 10:
		dents.sort_custom(func(a, b): return a[2].length() > b[2].length()); dents.pop_back()
	dents.append([l, rad, push.normalized() * depth, clampf(s * 0.13, 0.12, 1.0)]); _send_dents()
func _send_dents() -> void:
	var a := PackedVector4Array(); var b := PackedVector4Array(); a.resize(10); b.resize(10)
	for i in dents.size():
		var q: Array = dents[i]; a[i] = Vector4(q[0].x, q[0].y, q[0].z, q[1]); b[i] = Vector4(q[2].x, q[2].y, q[2].z, q[3])
	for m in mats: m.set_shader_parameter("dent_at", a); m.set_shader_parameter("dent_by", b)
	for mat in shiny:
		if mat.get_meta("kind","")=="glass": mat.set_shader_parameter("crack",clampf((.8-health)*.63,0.,.46))
	for i in 4:   # a wheel close to a deep dent bends too
		var w := wheels[i]; w.bent = 0.0
		for q in dents:
			if (q[0] as Vector3).distance_to(w.at) < 0.75 and q[2].length() > 0.16: w.bent = 0.14 * signf(w.at.x)
func repair() -> void:
	lost = Vector4.ZERO; Loss.tell(self); dents.clear(); health = 1.0; pull = 0.0; grip = 1.0; drag_extra = 0.0; power_cut = 1.0; _send_dents()

func put(t: Transform3D, v := 0.0) -> void:
	global_transform = t; linear_velocity = -t.basis.z * v; angular_velocity = Vector3.ZERO; last_v = linear_velocity; net_pos = t; net_v = linear_velocity; hit_wait = 0.3; gear = 1; steer_now = 0.0
	shift_wait = 0.0
	speed = v
	while gear < spec.gears.size() and absf(v)*ratio(gear)*60.0/TAU/wheels[0].r > spec.redline*.93: gear += 1
	rpm = clampf(absf(v)*ratio(gear)*60.0/TAU/wheels[0].r,0.0 if spec.get("kind","")=="e" else 900.0,spec.redline); swim = 0.0; swim_v = 0.0
	for w in wheels: w.spin = v / w.r; w.press = 0.0; w.slip = 0.0; w.ratio = 0.0
	if trip: trip.stop()
	flat = -1; reset_physics_interpolation()

func signal_to(k: int) -> void:
	if k != blink: blink = k; blink_t = 0.0
func lit() -> int:   # which side shines this moment: 0 none, 1 left, 2 right. Faster than the traffic's, but under three flashes a second
	if blink == 0: return 0
	if blink == 3: return 1 + int(blink_t / 0.17) % 2
	return blink if fmod(blink_t, 0.40) < 0.22 else 0
func blinkers(d: float) -> void:
	if blink: blink_t += d
	if sides.is_empty(): return
	var l := lit()
	for i in 2: if sides[i].visible != (l == 2 - i): sides[i].visible = l == 2 - i
# ---------- network ----------
func pack() -> Array: return [global_position, global_basis.get_rotation_quaternion(), linear_velocity, angular_velocity, steer_now, rpm, skid, float(braking), nitro_on, health, nitro, blink, air_set]   # the lamps, not the pedal: in reverse that one is the gas
func unpack(a: Array, late := 0.05) -> void:   # late = age of the news in seconds
	net_age = 0.0; net_v = a[2]; net_pos = Transform3D(Basis(a[1]), a[0] + net_v * late); angular_velocity = a[3]; steer_now = a[4]; rpm = a[5]; skid = a[6]; brake = a[7]; nitro_on = a[8]
	if a[9] > health + 0.01 and dents.size(): repair()   # mended in a petrol station
	health = a[9]; nitro = a[10]
	if a.size() > 11: signal_to(clampi(int(a[11]), 0, 3))   # older versions do not send it
	if a.size() > 12: air_set = clampf(float(a[12]), -AIR_UP, 0.2) if is_finite(float(a[12])) else low_y
func _follow(d: float) -> void:
	net_age += d
	if net_age > 0.5: net_v *= exp(-d * 3.0)   # the line went dead: it rolls to a stop instead of driving on through the walls
	net_pos.origin += net_v * d; var gap := net_pos.origin - global_position
	if gap.length() > 8.0: global_transform = net_pos; reset_physics_interpolation()
	else:
		linear_velocity = net_v + gap * 6.0
		var q := (net_pos.basis * global_basis.inverse()).get_rotation_quaternion(); angular_velocity = q.get_axis() * wrapf(q.get_angle(), -PI, PI) * 8.0 if q.get_angle() > 0.001 else Vector3.ZERO
	speed = -linear_velocity.dot(global_basis.z)
	for w in wheels: w.spin = speed / w.r; w.press = 0.0; w.loud = skid; w.ground = true; w.pos = to_global(w.at - Vector3(0, w.r, 0))
	_lamps(brake > 0.05)
	_show(d)
