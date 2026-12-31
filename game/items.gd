class_name Items extends Node3D
# Tools: eggs, tomatoes, oil, nails, water, smoke. Boxes along the road hold them.
const ALL := {
	"egg": {"title": "بيض", "n": 4, "say": "بيض على الإزاز!"}, "tomato": {"title": "طماطم", "n": 3, "say": "طماطم على الإزاز!"}, "oil": {"title": "زيت", "n": 1, "say": "زيت! العربية بتزحلق"},
	"nails": {"title": "مسامير", "n": 1, "say": "كاوتش نايم!"}, "water": {"title": "جردل ميه", "n": 2, "say": "الأرض مبلولة!"}, "smoke": {"title": "دخان", "n": 1, "say": "دخان!"},
	"flour": {"title": "كيس دقيق", "n": 2, "say": "دقيق! مش شايف"}, "melon": {"title": "بطيخة", "n": 1, "say": "بطيخة! العربية اتزقت"}, "shield": {"title": "درع", "n": 1, "say": "الدرع صدّها"}}
const THROWN := ["egg", "tomato", "flour", "melon"]   # these must hit the car itself
const BLINDS := ["egg", "tomato", "flour"]            # these cover the glass
const COLS := {"egg": Color(0.95, 0.65, 0.05), "tomato": Color(0.7, 0.03, 0.01), "flour": Color(0.92, 0.90, 0.86), "melon": Color(0.80, 0.05, 0.06)}
const SHIELD := 20.0            # seconds, or until it has stopped one hit
const EFFECT := {"egg": ["blind", 1.5], "tomato": ["blind", 1.5], "oil": ["oil", 1.5], "nails": ["flat", 4.5], "water": ["wet", 1.5], "smoke": ["cough", 1.5], "flour": ["blind", 1.5], "melon": ["shove", 1.0], "shield": ["shield", SHIELD]}
static var on := true          # the rule of this race: with things to throw, or driving only
const BLIND := 1.5              # seconds without sight after an egg or a tomato
var race: Node
var shots: Array = []           # flying things
var slicks: Array = []          # things lying on the road
var boxes: Array = []
var box_s := PackedFloat64Array() # same order as boxes and network IDs
var cooling: Array[int] = []
func collected(i: int) -> void:
	if boxes[i].wait <= 0.0: cooling.append(i)
	boxes[i].wait = 7.0

var soon: Array = []            # throws whose arm is still swinging: [racer, kind, dir, aim, seconds]
var rng := RandomNumberGenerator.new()
const EVERY := 215               # metres between two pairs of boxes (it was 260)
func setup(seed_: int, with_boxes := true) -> void:
	rng.seed = seed_
	if not with_boxes: return
	var far: bool = race.FINISH - race.START > 9000.0
	var m := BoxMesh.new(); m.size = Vector3(0.85, 0.62, 0.6); var red := Build.flat(Color(0.62, 0.02, 0.02), 0.35); red.emission_enabled = true; red.emission = Color(0.8, 0.05, 0.02); red.emission_energy_multiplier = 0.8; m.material = red
	var lid := BoxMesh.new(); lid.size = Vector3(0.90, 0.10, 0.65); lid.material = Build.flat(Color(0.75, 0.75, 0.74), 0.3, 0.6)
	for s in range(int(race.START) + 285, int(race.FINISH) - 149, EVERY):   # from the start of this very road
		for k in 2:
			var n := Node3D.new(); add_child(n); var off: float = race.lane.lane_off(rng.randi() % 4); var q: float = s + k * 6.0
			for a in [[m, 0.0], [lid, 0.34]]:
				var i := MeshInstance3D.new(); i.mesh = a[0]; i.position.y = a[1]; n.add_child(i)
			var l := Label3D.new(); l.text = "?"; l.font = race.world.font; l.font_size = 96; l.pixel_size = 0.005; l.position = Vector3(0, 0, 0.31); n.add_child(l); var l2: Label3D = l.duplicate(); l2.rotation.y = PI; l2.position.z = -0.31; n.add_child(l2)
			n.position = race.lane.at(q, off) + Vector3.UP * 0.85
			if far: for i: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): i.visibility_range_end = 420.0   # the whole corridor has more than two hundred
			box_s.append(q)
			boxes.append({"s": q, "off": off, "n": n, "wait": 0.0})
func near_box(s: float, off: float) -> bool:
	var i := box_s.bsearch(s + 8.0, false)
	while i < boxes.size() and box_s[i] < s + 90.0:
		if boxes[i].wait <= 0 and absf(boxes[i].off - off) < 1.0: return true
		i += 1
	return false
func give(r: Racer, what := "") -> void:
	if not on or not r.room(): return
	if what == "": what = ALL.keys()[randi() % ALL.size()]
	r.add(what, ALL[what].n); r.car.health = minf(1.0, r.car.health + 0.12)
	if r.human and r.local: race.say(r, "معاك " + ALL[what].title, Color(0.6, 1, 0.6)); race.snd("pick", r)
	race.net_item(r)
# dir 1 = forwards, -1 = backwards; `aim` = free direction of a passenger
func throw(r: Racer, dir: float, aim := Vector3.ZERO) -> void:
	if r.item == "" or r.wait > 0 or r.left <= 0: return
	var kind = r.item; r.left -= 1; r.wait = 0.75
	if r.left == 0: r.spent()
	if kind == "shield": raise_shield(r); race.net_item(r); return
	var p: Person = r.car.mate if r.car.mate else r.car.pilot
	if p:
		var w: Vector3 = aim
		if w == Vector3.ZERO:
			w = -r.car.global_basis.z * dir; var o := target(r, dir, 40.0)
			if o: w = (o.car.global_position - r.car.global_position).normalized()
		p.give(mesh_of(kind), mat_of(kind)); p.throw(p.global_basis.inverse() * w); soon.append([r, kind, dir, aim, Person.RELEASE])
	else: _let_go(r, kind, dir, aim)
func _let_go(r: Racer, kind: String, dir: float, aim: Vector3) -> void:
	var c = r.car; var p: Person = c.mate if c.mate else c.pilot; var fw = -c.global_basis.z; var from = c.to_global(Vector3(c.size.x * 0.5 + 0.15, c.size.y * 0.75, -0.1)); var v: Vector3
	if aim != Vector3.ZERO:
		v = c.linear_velocity + aim * 30.0 + Vector3.UP * 1.5; var t := near_ray(r, aim)
		if t: v = lead(p.hand() if p else from, t.car, c.linear_velocity)
		from = c.to_global(Vector3(signf((c.global_basis.inverse() * aim).x + 0.001) * (c.size.x * 0.5 + 0.15), c.size.y * 0.75, -0.1))
	elif dir > 0:
		v = c.linear_velocity + fw * 26.0 + Vector3.UP * 3.0
		var t = target(r, 1.0, 45.0)
		if t: v = lead(from, t.car, c.linear_velocity)
	else:
		v = c.linear_velocity * 0.55 - fw * 3.0 + Vector3.UP * 2.0; from = c.to_global(Vector3(0, 0.7, c.size.z * 0.5 + 0.3))
		if kind in THROWN:
			var t = target(r, -1.0, 35.0)
			v = lead(from, t.car, c.linear_velocity) if t else c.linear_velocity - fw * 18.0 + Vector3.UP * 3.0
	if p and (aim != Vector3.ZERO or dir > 0 or kind in THROWN): from = p.hand()
	race.net_throw(r, kind, from, v); launch(r, kind, from, v)
func lead(from: Vector3, t: Car, own: Vector3) -> Vector3:
	var to := t.global_position + Vector3.UP * 0.9 - from; var time := clampf(to.length() / 30.0, 0.15, 1.6); to += t.linear_velocity * time
	return to / time + Vector3.UP * 4.9 * time
func target(r: Racer, dir: float, far: float) -> Racer:
	var best: Racer = null; var bd := far
	for o: Racer in race.racers:
		var d = (o.s - r.s) * dir
		if o != r and not o.gone and not race.mates(r, o) and d > 2.0 and d < bd: bd = d; best = o
	return best
func near_ray(r: Racer, aim: Vector3) -> Racer:   # the car a passenger points at, or nearly
	var best: Racer = null; var bc := cos(deg_to_rad(7.0)); var o := r.car.global_position + Vector3.UP * 0.9
	for q: Racer in race.racers:
		if q == r or q.gone or race.mates(r, q): continue
		var to := q.car.global_position + Vector3.UP * 0.7 - o; var l := to.length()
		if l < 2.0 or l > 45.0: continue
		var k := aim.dot(to / l) + minf(0.02, 0.05 / l)
		if k > bc: bc = k; best = q
	return best
func launch(r: Racer, kind: String, from: Vector3, v: Vector3) -> void:
	var m := MeshInstance3D.new(); m.mesh = mesh_of(kind); m.material_override = mat_of(kind)
	if not r.local:   # somebody else's throw: show the arm too
		var p: Person = r.car.mate if r.car.mate else r.car.pilot
		if p: p.give(m.mesh, m.material_override); p.throw(p.global_basis.inverse() * (v - r.car.linear_velocity)); p.t_throw = 0.12; p.out = 0.8
	add_child(m); m.global_position = from; m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; shots.append({"by": r, "kind": kind, "v": v, "n": m, "t": 0.0}); race.snd("throw", r, from)
static var made := {}
static func mesh_of(kind: String) -> Mesh:
	if made.has(kind): return made[kind]
	var m: Mesh
	if kind == "melon":
		var s := SphereMesh.new(); s.radius = 0.14; s.height = 0.33; s.radial_segments = 24; s.rings = 12; m = s
	elif kind == "flour":
		var s := CapsuleMesh.new(); s.radius = 0.10; s.height = 0.30; s.radial_segments = 14; m = s
	elif kind in ["egg", "tomato"]:
		var s := SphereMesh.new(); s.radius = 0.055 if kind == "egg" else 0.065; s.height = 0.14 if kind == "egg" else 0.115; s.radial_segments = 20; s.rings = 10; m = s
	else:
		var b := CylinderMesh.new(); b.top_radius = 0.13; b.bottom_radius = 0.10; b.height = 0.26; b.radial_segments = 24; m = b
		if kind == "smoke": b.top_radius = 0.05; b.bottom_radius = 0.05; b.height = 0.20
	made[kind] = m; return m
static func mat_of(kind: String) -> Material:
	if kind == "melon" and not made.has("_melon"): made["_melon"] = Build.shader("res://shaders/melon.gdshader", {})
	if not made.has("_" + kind): made["_" + kind] = Build.flat({"egg": Color(0.85, 0.72, 0.58), "tomato": Color(0.6, 0.02, 0.01), "oil": Color(0.02, 0.02, 0.02), "nails": Color(0.4, 0.4, 0.42), "water": Color(0.05, 0.2, 0.5), "smoke": Color(0.25, 0.27, 0.2), "flour": Color(0.80, 0.76, 0.68), "shield": Color(0.2, 0.5, 0.9)}[kind], 0.4 if kind == "egg" else 0.3)
	return made["_" + kind]
func bot(r: Racer) -> void:
	var f = target(r, 1.0, 32.0); var b = target(r, -1.0, 28.0)
	if r.item == "shield":
		if b or f: throw(r, 1.0)
	elif r.item in THROWN:
		if f: throw(r, 1.0)
		elif b: throw(r, -1.0)
	elif b: throw(r, -1.0)
func _physics_process(d: float) -> void:
	for i in range(soon.size() - 1, -1, -1):
		soon[i][4] -= d
		if soon[i][4] <= 0: var w: Array = soon[i]; soon.remove_at(i); _let_go(w[0], w[1], w[2], w[3])
	var space := get_world_3d().direct_space_state
	for i in range(shots.size() - 1, -1, -1):
		var q: Dictionary = shots[i]; q.t += d; q.v += Vector3.DOWN * 9.81 * d; var a: Vector3 = q.n.global_position; var b: Vector3 = a + q.v * d
		var p := PhysicsRayQueryParameters3D.create(a, b, 1 | 2 | 4)
		if q.by and is_instance_valid(q.by.car): p.exclude = [q.by.car.get_rid()]
		var h := space.intersect_ray(p); q.n.global_position = b; q.n.rotate_x(d * 14)
		if h or q.t > 5.0:
			q.n.queue_free(); shots.remove_at(i)
			if h: _land(q, h)
	for i in range(slicks.size() - 1, -1, -1):
		var q: Dictionary = slicks[i]; q.t -= d
		if q.t < 0:
			slicks.remove_at(i)
			if is_instance_valid(q.n): q.n.queue_free()
			continue
		for r: Racer in race.racers:
			if absf(r.s - q.s) < 12 and r.local and r != q.by and r.car.global_position.distance_to(q.at) < q.r + 0.9: hurt(r, q.kind, q.by)
		q.age += d
	for r: Racer in race.racers:
		r.wait = maxf(0, r.wait - d); r.immune = maxf(0, r.immune - d)
		if r.bot_mate and r.local and r.item != "" and r.wait == 0 and race.state == "go" and randf() < d * 0.8: bot(r)
func _process(d: float) -> void:
	if boxes.is_empty(): return
	for j in range(cooling.size() - 1, -1, -1):
		var box: Dictionary = boxes[cooling[j]]
		box.wait -= d
		if box.wait <= 0.0: cooling.remove_at(j)
	# Merge nearby intervals in road order so shared pickups are processed once.
	var positions := PackedFloat64Array()
	for r: Racer in race.racers: positions.append(r.s)
	positions.sort()
	var next := 0
	for at in positions:
		var first := maxi(next, box_s.bsearch(at - 220.0, false))
		next = box_s.bsearch(at + 220.0)
		for i in range(first, next): _update_box(i, d)

func _update_box(i: int, d: float) -> void:
	var b: Dictionary = boxes[i]
	b.n.rotation.y += d * 1.6
	if b.n.visible != (on and b.wait <= 0): b.n.visible = on and b.wait <= 0
	if b.wait > 0 or not on: return
	for r: Racer in race.racers:
		if absf(r.s - b.s) < 14 and r.local and (not r.cop or race.hunt != null) and r.car.global_position.distance_to(b.n.position) < 2.1:
			collected(i); race.net_box(i)
			if r.room(): give(r)
			else: r.car.nitro = minf(1, r.car.nitro + 0.2)
			break
func _land(q: Dictionary, h: Dictionary) -> void:
	var o: Object = h.collider; var at: Vector3 = h.position; var kind: String = q.kind
	if kind in THROWN:
		Fx.splash(race, at, COLS[kind], 0.04 if kind != "melon" else 0.09); race.snd("splat", null, at)
		if kind == "flour": Fx.burst(race, at, "flour", func(): return Fx.cloud(Color(0.95, 0.94, 0.91), 70, 1.5, 0.7, 4.2, 0.95), 1.7)
		if kind == "melon": Fx.burst(race, at, "melon", func(): return Fx.bits(Color(0.05, 0.22, 0.04), 16, 1.1, Vector3(0.12, 0.02, 0.09), 6.0), 1.4)
		if not (o is Car and race.of(o) and race.of(o).fx.has("shield")): stain(o, at, h.normal, kind)
		if o is Car:
			var r: Racer = race.of(o)
			if r and r.local: hurt(r, kind, q.by)
		return
	if o is Car or o is Npc: at = (o as Node3D).global_position
	var f: Vector2 = race.lane.find(at); at.y = 0.11 + (race.lane.rise(f.x) if absf(f.y) < 9.0 else 0.0); lay(kind, at, f, q.by)
func stain(o: Object, at: Vector3, n: Vector3, kind: String) -> void:
	if not o is Node3D: return
	var m := MeshInstance3D.new(); var p := QuadMesh.new(); p.size = Vector2.ONE * randf_range(0.5, 0.75); m.mesh = p; var s := StandardMaterial3D.new(); s.albedo_texture = splat_tex(); s.albedo_color = {"egg": Color(0.95, 0.70, 0.10), "flour": Color(0.90, 0.88, 0.84), "melon": Color(0.70, 0.05, 0.05)}.get(kind, Color(0.55, 0.03, 0.01)); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.alpha_scissor_threshold = 0.35; s.roughness = 0.12; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = s
	(o as Node3D).add_child(m); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT), at + n * 0.03); var e := m.create_tween(); e.tween_interval(14); e.tween_callback(m.queue_free)
static var splat: Texture2D
static func splat_tex() -> Texture2D:
	if splat: return splat
	if ResourceLoader.exists("res://assets/ui/splat.webp"): splat = load("res://assets/ui/splat.webp"); return splat   # made once by dev/bake_splat
	var n := 256; var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var g := RandomNumberGenerator.new(); g.seed = 5; var blobs := [[Vector2(128, 128), 52.0]]
	for i in 26:
		var a := g.randf() * TAU; var l := g.randf_range(40, 112); blobs.append([Vector2(128, 128) + Vector2.from_angle(a) * l, g.randf_range(4, 24) * (1.25 - l / 140)])
	for y in n:
		for x in n:
			var f := 0.0
			for b in blobs: f += b[1] * b[1] / maxf(1.0, Vector2(x, y).distance_squared_to(b[0]))
			var e := smoothstep(0.8, 1.1, f); var k := 0.75 + 0.25 * clampf((f - 1.0) * 0.4, 0, 1); im.set_pixel(x, y, Color(k, k, k, e))
	im.generate_mipmaps(); splat = ImageTexture.create_from_image(im); return splat
func lay(kind: String, at: Vector3, f: Vector2, by: Racer) -> void:
	var n: Node3D; var r := 2.4; var life := 22.0
	match kind:
		"oil", "water":
			var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(5.4, 5.4); m.mesh = p; var s := StandardMaterial3D.new(); s.albedo_texture = splat_tex(); s.albedo_color = Color(0.012, 0.010, 0.014, 1.0) if kind == "oil" else Color(0.05, 0.06, 0.07, 0.75); s.roughness = 0.03; s.metallic_specular = 0.9; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n = m; m.rotation.y = randf() * TAU
			if kind == "water": Fx.splash(race, at, Color(0.6, 0.75, 0.85), 0.05); life = 12.0
		"nails":
			var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.012; c.height = 0.10; c.radial_segments = 5; c.material = Build.flat(Color(0.55, 0.55, 0.57), 0.25, 1.0); var x: Array[Transform3D] = []
			for i in 150:
				var q := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 2.4; x.append(Transform3D(Basis(Vector3(randf(), 0, randf() + 0.01).normalized(), randf_range(-1.2, 1.2)), Vector3(q.x, 0.03, q.y)))
			n = Node3D.new(); Build.many(n, c, c.material, x, 120.0)
		"smoke":
			var p := Fx.smoke_wall(); p.emitting = true; n = p; r = 3.4; life = 9.0; var e := create_tween(); e.bind_node(p); e.tween_interval(4.5); e.tween_callback(p.set_emitting.bind(false))
	add_child(n); n.global_position = at + Vector3.UP * 0.02; race.snd("splat" if kind != "smoke" else "hiss", null, at); slicks.append({"kind": kind, "at": at, "s": f.x, "off": f.y, "r": r, "t": life, "age": 0.0, "by": by, "n": n})
func raise_shield(r: Racer) -> void:
	r.fx["shield"] = SHIELD; r.car.shell(1.0); race.snd("shield", null, r.car.global_position)
	if race.net: race.net.stain(race.racers.find(r), "shield", 1.0)
func hurt(r: Racer, kind: String, by: Racer) -> void:
	if r == by or race.mates(r, by): return   # what you throw never comes back to you
	var e: Array = EFFECT[kind]
	if r.immune > 0 or r.time > 0: return
	if r.fx.has("shield"):   # one hit is stopped, then it is gone
		r.fx.erase("shield"); r.immune = 1.2; race.snd("shield", null, r.car.global_position, 1.4); r.car.shell(0.0, true)
		if race.net: race.net.stain(race.racers.find(r), "shield", 0.0)
		if r.human: race.say(r, ALL.shield.say, Color(0.5, 0.85, 1.0))
		return
	r.immune = 3.0 + e[1] * 0.5; r.fx[e[0]] = e[1]; var way: float = [-1.0, 1.0][randi() % 2] if absf(r.off) < 1.5 else signf(r.off)   # never thrown off the road
	if not kind in BLINDS: Trip.hit(r.car, kind, way); race.tripped(r, kind, way)
	if r.human: race.say(r, ALL[kind].say, Color(1, 0.55, 0.3)); race.stain_screen(r, kind)
	if by and by != r:
		if by.human and by.local: by.score += 250; by.car.cheer(); by.car.nitro = minf(1, by.car.nitro + 0.15); race.say(by, "إصابة! " + r.name, Color(0.5, 1, 0.5))
		race.net_scored(by, r)
