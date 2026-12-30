class_name Person extends Node3D
# A driver or a passenger: real skeleton, posed every frame. Sits, steers, looks around, leans out of the window and throws.
# The body faces +Z in its own space, so its right hand is at -X. Models: Microsoft Rocketbox (MIT).
const LOOKS := ["hoodie", "sport", "tee", "white", "hijab"]
const RELEASE := 0.20           # seconds from the start of a throw until the thing leaves the hand
var who := "hoodie"
var rides := true               # true: passenger, throws with the right hand. false: driver, throws with the left
var steer := 0.0
var sway := Vector2.ZERO        # sideways and forward push in g
var holding := ""               # tool in the hand
var skel: Skeleton3D
var hand_item: MeshInstance3D
var ground := -0.34             # floor of the car below the seat
var wheel_at := Vector3(0, 0.30, 0.47)
var t_throw := 9.0
var aim := Vector3(0, 0, 1)     # throw direction, own space
var out := 0.0                  # 0 inside, 1 leaning out of the window
var look := 0.0
var window := false             # sits on the edge of the window, half the body outside
var lift := 0.0                 # extra height out there, to see over the roof of this car
var ledge := 0.0                # how far of the way there
var cheer := 0.0
var want_look := 0.0
var clock := 0.0
var walking:=false
var gait := NAN                  # a player on foot: where in the step the legs are. Not set: the slow walk of the crowd
var pace := 0.0                  # and how fast, metres a second
var stands := false             # on the pavement instead of in a seat
var hails := false              # one arm up for a microbus
var stance := 0                 # 0 arms down, 1 phone, 2 hands on the hips, 3 arms crossed
var skip := 0
var _st := 0.0
var _sw := Vector2.ZERO
var ix := {}                    # bone name -> index
var L := {}                     # index -> rest, local
var P := {}                     # index -> parent
var G := {}                     # index -> pose now, own space
static var cache := {}
const BONES := ["", "Pelvis", "Spine", "Spine1", "Spine2", "Neck", "Head", "L Clavicle", "L UpperArm", "L Forearm", "L Hand", "R Clavicle", "R UpperArm", "R Forearm", "R Hand", "L Thigh", "L Calf", "L Foot", "R Thigh", "R Calf", "R Foot"]

static func mats(w: String) -> Dictionary:
	if cache.has(w): return cache[w]
	var o := {}; var d := "res://assets/people/src/" + w
	for k in ["body", "head", "opacity"]:
		var m := StandardMaterial3D.new(); m.roughness = 0.82 if k == "body" else 0.62; m.metallic_specular = 0.35
		var f: String = d + "_%s_color.%s" % [k, "png" if k == "opacity" else "jpg"]
		if ResourceLoader.exists(f): m.albedo_texture = load(f)
		if k == "body" and ResourceLoader.exists(d + "_body_normal.jpg"): m.normal_enabled = true; m.normal_texture = load(d + "_body_normal.jpg")
		if k == "opacity": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.45; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 1.0; m.metallic_specular = 0.06; m.alpha_scissor_threshold = 0.3
		o[k] = m
	cache[w] = o; return o
static func make(w: String, passenger: bool) -> Person:
	var p := Person.new(); p.who = w; p.rides = passenger; return p
func _ready() -> void:
	var s: Node3D = (load("res://assets/people/src/%s.fbx" % who) as PackedScene).instantiate(); add_child(s); skel = s.find_children("*", "Skeleton3D", true, false)[0]; var mt := mats(who)
	for a in s.find_children("*", "AnimationPlayer", true, false): a.queue_free()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 90.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.lod_bias = 0.6; m.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 2.4, 2.4))
		for i in m.mesh.get_surface_count():
			for k in mt:
				if m.mesh.surface_get_material(i).resource_name.ends_with(k): m.set_surface_override_material(i, mt[k])
	for b in BONES:
		var i := skel.find_bone(("Bip01 " + b).strip_edges()); ix[b] = i; L[i] = skel.get_bone_rest(i); P[i] = skel.get_bone_parent(i)
	hand_item = MeshInstance3D.new(); add_child(hand_item); hand_item.visible = false; hand_item.visibility_range_end = 60.0; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_INHERIT; clock = randf() * 10; pose(0.0)
	for q in ["L", "R"]: grip(q, 0.35 if rides else 0.95)
static var curl_sign := Vector2(1, 1)
func grip(side: String, k: float) -> void:   # 0 open hand, 1 fist
	var sg := curl_sign.x if side == "L" else curl_sign.y
	for f in range(0, 5):
		for j in 3:
			var i := skel.find_bone("Bip01 %s Finger%d%s" % [side, f, "" if j == 0 else str(j)])
			if i < 0: continue
			var a: float = ([0.75, 1.15, 0.85][j] if f else [0.15, 0.35, 0.45][j]) * k * sg
			skel.set_bone_pose_rotation(i, skel.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, a))
func throw(dir: Vector3) -> void:   # direction in own space
	aim = dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, 1); t_throw = 0.0
static var none: StandardMaterial3D
func headless(on: bool) -> void:   # first person: our own head must not block the view
	if on == no_head: return
	no_head = on
	if not none: none = StandardMaterial3D.new(); none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; none.albedo_color = Color(0, 0, 0, 0); none.alpha_scissor_threshold = 0.5
	for m: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if not m.skin: continue
		for i in m.mesh.get_surface_count():
			for k in ["head", "opacity"]:
				if m.mesh.surface_get_material(i).resource_name.ends_with(k): m.set_surface_override_material(i, none if on else mats(who)[k])
var no_head := false
func eye() -> Vector3: var h: Transform3D = G[ix["Head"]]; return h.origin + Vector3(0, 0.10, 0.10)   # own space
func give(mesh: Mesh, mat: Material) -> void: hand_item.mesh = mesh; hand_item.material_override = mat
# a still copy for far traffic: one mesh, no skeleton work
static var stills := {}
static func still(w: String, stand := -1) -> Mesh:   # stand: 0 to 3 = on the feet in that stance, 9 = on a chair
	var name_ := w if stand < 0 else w + str(stand)
	if stills.has(name_): return stills[name_]
	var p := Person.make(w, stand == 9); p.stands = stand >= 0 and stand < 9; p.stance = maxi(0, stand) if stand < 9 else 0
	if stand == 9: p.ground = -0.48   # on a chair, hands in the lap
	(Engine.get_main_loop() as SceneTree).root.add_child(p); p.set_process(false); p.pose(0.001); var m: MeshInstance3D
	for q: MeshInstance3D in p.skel.find_children("*", "MeshInstance3D", true, false):
		if q.skin: m = q
	var o := ArrayMesh.new(); var bt := []
	for k in m.skin.get_bind_count():
		var b := m.skin.get_bind_bone(k)
		if b < 0: b = p.skel.find_bone(m.skin.get_bind_name(k))
		bt.append(p.skel.get_bone_global_pose(b) * m.skin.get_bind_pose(k))
	for k in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(k); var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var bn = a[Mesh.ARRAY_BONES]; var ws = a[Mesh.ARRAY_WEIGHTS]; var n: int = bn.size() / vs.size()
		for q in vs.size():
			var v := Vector3.ZERO; var nn := Vector3.ZERO
			for x in n:
				var g: float = ws[q * n + x]
				if g > 0.02: var t: Transform3D = bt[bn[q * n + x]]; v += t * vs[q] * g; nn += t.basis * ns[q] * g
			vs[q] = v; ns[q] = nn.normalized()
		a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null; a[Mesh.ARRAY_TANGENT] = null
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mt: StandardMaterial3D = m.get_surface_override_material(k).duplicate(); mt.normal_enabled = false; o.surface_set_material(k, mt)
	stills[name_] = o; p.queue_free(); return o
func hand() -> Vector3: return to_global((G[ix["R Hand" if rides else "L Hand"]] as Transform3D).origin) if not G.is_empty() else global_position
func _process(d: float) -> void:
	clock += d; t_throw += d
	if not is_nan(gait): _stride(d)
	var c := get_viewport().get_camera_3d(); var far := c.global_position.distance_to(global_position) if c else 0.0
	if far > 90 and t_throw > 1: return
	skip += 1; var each := 1 if no_head or not is_nan(gait) and far < 35.0 or t_throw < 1.0 or out > 0.6 and far < 14 else 6 if far > 28 else 3 if far > 9 else 2   # seen small and through glass: fewer poses
	if Prefs.d.quality == 0 and each > 1: each *= 2   # slow processors
	if skip % each: return
	pose(d * each)
# ---------- bones ----------
func _put(b: String) -> void:   # follow the parent, own rest
	var i: int = ix[b]; G[i] = (G[P[i]] if P[i] >= 0 else Transform3D()) * L[i]
func _aim(b: String, dir: Vector3, twist := 0.0) -> void:   # the bone's long axis is its X
	_put(b); var i: int = ix[b]; var g: Transform3D = G[i]; var x := g.basis.x.normalized(); dir = dir.normalized()
	if x.dot(dir) < -0.999: dir = (dir + Vector3(0.05, 0, 0.05)).normalized()
	g.basis = Basis(Quaternion(x, dir)) * g.basis
	if twist: g.basis = Basis(dir, twist) * g.basis
	G[i] = g
func _spin(b: String, axis: Vector3, a: float) -> void:
	var i: int = ix[b]; var g: Transform3D = G[i]; g.basis = Basis(axis, a) * g.basis; G[i] = g
func _limb(a: String, b: String, c: String, to: Vector3, pole: Vector3, end: Vector3) -> void:   # two-bone reach
	_put(a); var o: Vector3 = G[ix[a]].origin; var l1: float = L[ix[b]].origin.length(); var l2: float = L[ix[c]].origin.length(); var v := to - o; var r := clampf(v.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004); v = v.normalized()
	var k := (l1 * l1 + r * r - l2 * l2) / (2 * r); var h := sqrt(maxf(0, l1 * l1 - k * k)); var p := (pole - v * pole.dot(v)).normalized(); var e := o + v * k + p * h
	_aim(a, e - o); _put(b); _aim(b, o + v * r - (G[ix[b]] as Transform3D).origin); _aim(c, end)
var length := 0.235              # half a step
var hop := 0.12                  # how high the foot comes up
func _stride(d: float) -> void:  # longer steps when faster, and the feet stay where they are put down
	var v := absf(pace); walking = v > 0.15; length = lerpf(length, lerpf(0.24, 0.45, clampf((v - 1.2) / 3.2, 0, 1)) * minf(1.0, v / 0.8), 1.0 - exp(-d * 10.0)); hop = lerpf(0.10, 0.26, clampf((v - 1.2) / 3.2, 0, 1)) * minf(1.0, v / 0.8)
	gait = fmod(gait + d * v * PI * 0.5 / maxf(length, 0.15) * signf(pace), TAU)
func _stand() -> void:   # weight on one leg, small movements; the origin is between the feet
	var leg := clock * 6.4 if is_nan(gait) else gait; var br := sin(clock * 1.6) * 0.006; var way := sin(clock * 0.37) * (1.0 if is_nan(gait) or not walking else 0.0); var r0: int = ix[""]; var g0: Transform3D = L[r0]
	g0.origin = Vector3.ZERO; G[r0] = g0; _put("Pelvis"); _put("Spine"); _put("L Thigh"); var foot := 0.09; var long: float = (L[ix["L Calf"]] as Transform3D).origin.length() + (L[ix["L Foot"]] as Transform3D).origin.length(); var top: float = (G[ix["L Thigh"]] as Transform3D).origin.y
	g0.origin = Vector3(way * 0.035, long + foot - top - 0.012, 0); G[r0] = g0; _put("Pelvis"); _spin("Pelvis", Vector3.UP, way * 0.05)
	for b in ["Spine", "Spine1", "Spine2"]: _aim(b, Vector3(-way * 0.02, 1.0, -0.03 + br))
	_aim("Neck", Vector3(0, 1.0, 0.16)); var face := sin(clock * 0.23 + 1.0) * 0.5; _aim("Head", Vector3(0, 1.0, 0.10 + (0.28 if stance == 1 else 0.0))); _spin("Head", Vector3.UP, 0.0 if stance == 1 else face)
	for s in [["L", 1.0], ["R", -1.0]]:
		var n: String = s[0]; var m: float = s[1]
		_limb(n + " Thigh", n + " Calf", n + " Foot", Vector3(m*.115,foot+(hop*maxf(0.,m*cos(leg)) if walking else 0.),length*m*sin(leg) if walking else (.0 if m>0 else .05)), Vector3(m * 0.12, 0, 1), Vector3.DOWN); _put(n + " Foot"); var fi: int = ix[n + " Foot"]; var fg: Transform3D = G[fi]; fg.basis = Basis(Vector3.UP, m * 0.16) * skel.get_bone_global_rest(fi).basis; G[fi] = fg
		_put(n + " Clavicle"); var sh: Vector3 = ((G[ix[n + " Clavicle"]] as Transform3D) * (L[ix[n + " UpperArm"]] as Transform3D)).origin; var to := sh + Vector3(m * 0.13, -0.52, 0.05); var pole := Vector3(m * 0.5, 0, -1); var end := Vector3(-m * 0.05, -1, 0.12)
		if walking: to.z-=m*(.19 if is_nan(gait) else length*.8)*sin(leg); to.y+=0.0 if is_nan(gait) else maxf(0.0,length-.3)*.9
		if hails and m < 0: to = sh + Vector3(m * 0.30, 0.22 + 0.05 * sin(clock * 5.0), 0.34); pole = Vector3(m, -0.6, -0.2); end = Vector3(m * 0.1, 0.5 + 0.35 * sin(clock * 5.0), 0.7)
		elif stance == 1 and m < 0: to = sh + Vector3(0.10, -0.20, 0.30); pole = Vector3(m * 0.6, -1, -0.2); end = Vector3(0.4, 0.55, 0.4)
		elif stance == 2: to = sh + Vector3(m * 0.06, -0.44, 0.06); pole = Vector3(m, 0, -0.5); end = Vector3(-m * 0.7, -0.5, 0.4)
		elif stance == 3: to = sh + Vector3(-m * 0.24, -0.24 - (0.04 if m > 0 else 0.0), 0.22 + (0.04 if m > 0 else 0.0)); pole = Vector3(m, -0.7, 0); end = Vector3(-m, 0.12, 0.1)
		_limb(n + " UpperArm", n + " Forearm", n + " Hand", to, pole, end)
	for i in G:
		if i == r0: skel.set_bone_pose_position(i, g0.origin)
		var pb: Basis = (G[P[i]] as Transform3D).basis if P[i] >= 0 else Basis(); skel.set_bone_pose_rotation(i, (pb.inverse() * (G[i] as Transform3D).basis).get_rotation_quaternion())
func pose(d: float) -> void:
	if not skel: return
	if stands: _stand(); return
	_st = lerpf(_st, steer, 1 - exp(-d * 9)); _sw = _sw.lerp(sway, 1 - exp(-d * 5)); look = lerpf(look, want_look, 1 - exp(-d * 6))
	var sd := -1.0 if rides else 1.0                                   # which side the window is
	var act := t_throw < 0.95; var reach := 1.0 if act or window else (0.45 if holding != "" and rides else 0.0); out = move_toward(out, reach, d * (9.0 if act else 2.2))
	ledge = move_toward(ledge, float(window and rides), d * 2.4); var g_ := smoothstep(0.0, 1.0, ledge)
	var o := smoothstep(0.0, 1.0, out); var lean_k := 0.62 if rides else 0.34; var back := aim.z < -0.2 and act; var br := sin(clock * 1.7) * 0.006
	# hips
	var hip := Vector3(sd * ((0.13 if rides else 0.04) * o + 0.17 * g_), (0.07 if rides else 0.0) * o + (0.17 + lift) * g_, 0.02 * o); var r0: int = ix[""]
	var g0: Transform3D = L[r0]; g0.origin = hip; G[r0] = g0; _put("Pelvis"); _spin("Pelvis", Vector3.RIGHT, -0.25)
	# trunk: reclined, swings with the car, leans out and turns towards the throw
	var turn := clampf(atan2(aim.x, aim.z), -2.6, 2.6) * 0.42 if act else clampf(look, -1.9, 1.9) * 0.45 * g_
	if back: turn = sd * 1.05
	var wind := 0.0
	if act: wind = -smoothstep(0.0, 0.11, t_throw) + 2.0 * smoothstep(0.11, 0.24, t_throw) - smoothstep(0.4, 0.95, t_throw)   # -1 wound up, +1 thrown
	var tw := (turn + sd * -0.35 * wind) * o; var side := clampf(-_sw.x * 0.16, -0.16, 0.16) + sd * lean_k * o + sin(clock * 0.6) * 0.008; var rec := 0.30 - 0.22 * o - clampf(_sw.y * 0.10, -0.10, 0.12)
	for q in [["Spine", 0.45], ["Spine1", 0.8], ["Spine2", 1.0]]:
		var k: float = q[1]; _aim(q[0], Vector3(sin(side * k), cos(side * k) * cos(rec * 0.9), -sin(rec * (1.25 - 0.45 * k)) + br)); _spin(q[0], Vector3.UP, tw * k)
	_aim("Neck", Vector3(sin(side * 0.7), 1.0, 0.10)); _spin("Neck", Vector3.UP, tw * 0.8 + look * 0.35)
	_aim("Head", Vector3(sin(side * 0.25), 1.0, 0.12 + br)); var face := clampf(tw + turn * 0.6 * o + look + _st * 0.22, -1.7, 1.7); _spin("Head", Vector3.UP, face * 0.72)
	# legs
	for s in [["L", 1.0], ["R", -1.0]]:
		var gas := 0.05 * sin(clock * 0.9) if s[0] == "R" and not rides else 0.0
		_limb(s[0] + " Thigh", s[0] + " Calf", s[0] + " Foot", Vector3(s[1] * (0.20 if rides else 0.15), ground + 0.11, 0.70 + gas * 0.6), Vector3(s[1] * 0.25, 1.0, 0.1), Vector3.DOWN); _put(s[0] + " Foot"); var fi: int = ix[s[0] + " Foot"]; var fg: Transform3D = G[fi]; fg.basis = Basis(Vector3.RIGHT, -0.35) * skel.get_bone_global_rest(fi).basis; G[fi] = fg
	# arms
	for s in [["L", 1.0], ["R", -1.0]]:
		var n: String = s[0]; var m: float = s[1]; _put(n + " Clavicle"); var sh: Vector3 = ((G[ix[n + " Clavicle"]] as Transform3D) * (L[ix[n + " UpperArm"]] as Transform3D)).origin; var free := m == sd; var to: Vector3; var end: Vector3; var pole := Vector3(m * 0.8, -1.0, -0.25)
		if not rides:
			var a := (0.35 if m > 0 else PI - 0.35) - _st * 1.5; to = wheel_at + Vector3(cos(a) * 0.196, sin(a) * 0.18, -sin(a) * 0.07 - 0.030); end = Vector3(-m * 0.35, 0.55, 0.75)
		elif free: to = Vector3(m * 0.19, 0.15, 0.34); end = Vector3(m * 0.10, -0.25, 1.0)
		else: to = Vector3(m * 0.13, 0.13, 0.36); end = Vector3(-m * 0.15, -0.25, 1.0)          # on the knee
		if free and o > 0.0:
			var ready := Vector3(m * 0.62, 0.62, 0.16) + Vector3(0, 0, sin(clock * 2.1) * 0.015); var g := ready; var ge := Vector3(m * 0.5, 0.35, 0.8)
			if act:
				var up := sh + Vector3(m * 0.26, 0.40, -0.26 if not back else 0.22); var go := sh + aim * 0.52 + Vector3(m * 0.10, 0.20, 0); var fol := sh + aim * 0.40 + Vector3(m * 0.06, -0.24, 0)
				g = ready.lerp(up, smoothstep(0.0, 0.10, t_throw)).lerp(go, smoothstep(0.11, RELEASE, t_throw)).lerp(fol, smoothstep(RELEASE, 0.36, t_throw)).lerp(ready, smoothstep(0.45, 0.9, t_throw)); ge = Vector3(m * 0.2, 1.0, -0.4).lerp(aim + Vector3.DOWN * 0.3, smoothstep(0.11, 0.28, t_throw))
				pole = Vector3(m, -0.4, -0.5)
			to = to.lerp(g, o); end = end.lerp(ge, o)
		if cheer > 0 and (free or rides): to = to.lerp(sh + Vector3(m * 0.18, 0.46 + 0.05 * sin(clock * 11 + m), 0.08), minf(cheer, 1.0)); end = end.lerp(Vector3(0, 1, 0), minf(cheer, 1.0))
		_limb(n + " UpperArm", n + " Forearm", n + " Hand", to, pole, end)
	cheer = maxf(0.0, cheer - d)
	for i in G:
		if i == r0: skel.set_bone_pose_position(i, g0.origin)
		var pb: Basis = (G[P[i]] as Transform3D).basis if P[i] >= 0 else Basis(); skel.set_bone_pose_rotation(i, (pb.inverse() * (G[i] as Transform3D).basis).get_rotation_quaternion())
	# the tool
	var show_it := (holding != "" and out > 0.05 and not act) or (act and t_throw < RELEASE and hand_item.mesh != null); hand_item.visible = show_it
	if show_it: var h: Transform3D = G[ix[("R" if rides else "L") + " Hand"]]; hand_item.transform = Transform3D(h.basis.orthonormalized(), h.origin + h.basis.x.normalized() * 0.10 + h.basis.y.normalized() * 0.03)
