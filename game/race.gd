class_name Race extends Node3D
const LAMPS := preload("res://visual/lamps.gd")
const MIRROR := preload("res://visual/mirror.gd")
# One race on the corridor: grid, countdown, rules, scoring, results. `setup` gives the world and who takes part.
signal over
var drive
var START := 135.0              # metres along the whole road, set from the chosen stretch
var FINISH := 5790.0
var stretch := {}
var world: Node3D
var lane: Lane
var traffic := Traffic.new()
var items := Items.new()
var racers: Array[Racer] = []
var state := "wait"             # wait, count, go, done
var clock := 0.0
var count := 4.0
var net: Node                   # null when offline
var huds := {}                  # racer -> Hud
var cams := {}
var voices := {}
var cfg := {}
var mate_seat: Racer            # the racer whose passenger is played on this computer
var views: Control
var ghost := {}                 # racer -> seconds without collisions after a reset
var rng := RandomNumberGenerator.new()
var send_t := 0
var tough := false               # the host chose that cars do not break
var ending := false
var film: Replay                # what happened, to show it again
var hunt: Node                  # everybody against the hunter, game/hunt.gd
var fare: Fare                  # the microbus job
var rough                       # potholes and speed bumps, game/rough.gd
var pit: Pit                    # the petrol stations to drive through, realistic races only

func from() -> float: return START - 135.0 + cfg.get("from", 135.0)   # the checks may begin further along
func setup(w: Node3D, cfg_: Dictionary, list: Array, net_: Node = null) -> void:
	world = w; cfg = cfg_; net = net_; rng.seed = cfg.get("seed", 1); Ads.pick(cfg.get("seed", 1)); stretch = world.STAGES[clampi(cfg.get("stage", 0), 0, world.STAGES.size() - 1)]
	if cfg.has("route"): stretch=cfg.route
	traffic.sparse_opposite = net == null and cfg.get("mode") == "solo" and not cfg.get("roam", false) and not cfg.has("route")
	traffic.simplify_distant = net == null and cfg.get("mode") == "solo" and not cfg.get("fare", false)
	START = stretch.a; FINISH = stretch.b; lane = world.lane(); Npc.mild = clampi(int(cfg.get("bump", 0)), 0, 2); add_child(traffic); traffic.remote = net != null and not net.host; traffic.few = cfg.get("few", false); traffic.setup(world, cfg.get("traffic", 70), rng.randi(), list.filter(func(q): return q.human).size())
	tough = not cfg.get("damage", true); Npc.tough = tough; add_child(items); items.race = self; Items.on = cfg.get("throws", true); items.setup(rng.randi(), Items.on and not cfg.get("fare", false)); var me := 0; var cops := 0
	for i in list.size():
		var q: Dictionary = list[i]; var r := Racer.new(); racers.append(r); r.name = q.name; r.human = q.human; r.peer = q.get("peer", 1); r.local = net == null or (r.peer == net.id if r.human else net.host); r.bot_mate = q.get("mate", false); r.info = q; r.cop = q.get("cop", false); var looks := Person.LOOKS; var mine: String = q.get("look", looks[(i * 2 + cfg.get("seed", 1)) % 5]); var his: String = q.get("mate_look", looks[(i * 2 + 1 + cfg.get("seed", 1)) % 5]) if r.bot_mate or q.has("mate_look") else ""
		var c := Car.make(q.car, Garage.PAINTS[q.paint], 0.12 if r.human else 0.3); c.name = "racer%d" % i; c.tough = tough; c.easy = r.human and Prefs.d.handling == 0 and not cfg.get("auto", false); c.pro = not r.human; r.car = c; add_child(c); c.suit(Garage.trim(q.get("trim"))); c.crew(mine if looks.has(mine) else looks[0], his if looks.has(his) or his == "" else looks[1]); c.remote = not r.local; r.off = lane.lane_off(1 + i % 2) if list.size() > 1 else -1.8; r.s = from() - (i / 2) * 7.5 - (i % 2) * 3.0; r.place = i + 1
		var had := Garage.trim(q.get("trim")); var C := preload("res://visual/custom.gd")   # power, brakes and so on: paid for, so they work in every kind of race
		if q.has("custom") or r.human and (had.kit.size() or had.low): C.apply(c, q.custom if q.has("custom") else C.normalize(had.kit), q.get("condition", 100), had.low)
		if r.cop: r.s = from() - 78.0 - 9.0 * cops; r.off = lane.lane_off(cops % 4); cops += 1
		c.put(lane.frame(r.s, r.off)); c.position.y += 0.02; c.crashed.connect(_crash.bind(r)); traffic.racers.append(c); traffic.place[c] = [r.s, r.off]
		if r.human: traffic.humans.append(c)
		var lamp := LAMPS.brake(c.id, c.size); c.add_child(lamp); c.set_meta("red", lamp)
		c.sides = LAMPS.sides(c.id, c.size)
		for l in c.sides: c.add_child(l)
		_shine(r)
		if r.cop: Cop.dress(c)
		if r.local:
			if r.human:
				var d := Driver.new(); d.race = self; d.r = r; r.seat = me; d.pad = me; d.alone = cfg.get("mode") != "split"; r.brain = d; me += 1
			else:
				var b: Rival = Cop.new() if r.cop else Rival.new(); b.race = self; b.r = r; b.skill = rng.randf_range(0.86, 1.0) * [0.90, 1.0, 1.08][cfg.get("level", 1)]; r.brain = b
			add_child(r.brain)
	var shown := []
	for r in racers:
		if r.human and r.local: shown.append(r)
	if net and shown.is_empty():   # a passenger in somebody else's car
		for r in racers:
			if r.human and r.peer == net.ride: shown = [r]; mate_seat = r
		if shown.is_empty():   # our driver left while the road was loading: watch somebody who is still here
			for r in racers: if r.human and net.people.has(r.peer): shown = [r]; break
			if shown.is_empty(): shown = [racers[0]]
	if cfg.get("mode") == "crew": mate_seat = shown[0]
	if cfg.get("auto", false):
		for r in shown:
			if not r.brain: continue
			r.brain.queue_free(); var b: Rival = Cop.new() if r.cop else Rival.new(); b.race = self; b.r = r; r.brain = b; add_child(b)
	_stock(); _views(shown)
	for r in racers:
		var v := Voice.new(); v.car = r.car; v.mine = shown.has(r); r.car.add_child(v); voices[r] = v; _dress(r)
	if shown.size() and not cfg.get("roam",false): film = Replay.new(); add_child(film); film.begin(self, racers.find(shown[0])); film.set_process(false)
	if cfg.get("fare", false): fare = Fare.new(); add_child(fare); fare.begin(self, racers[0])
	if cfg.get("hunt", false): hunt = preload("res://game/hunt.gd").new(); add_child(hunt); hunt.begin(self)
	_radars(); _pits()
	if cfg.get("rough", true) and not cfg.get("fare", false): rough = preload("res://game/rough.gd").new(); add_child(rough); rough.setup(self)
	traffic.passed.connect(_near); traffic.begin()
	if shown.size() == 1 and not cfg.get("preview", false) and MIRROR.can(): var mi := MIRROR.new(); mi.hero = shown[0].car; add_child(mi)
	if cfg.get("cinema",false) and shown.size()==1:
		drive=preload("res://visual/drive.gd").new()
		add_child(drive)
		drive.start(self)
	if cfg.get("roam",false): return
	_arch(START + 5.0, "البداية", stretch.from); _arch(FINISH, "النهاية", stretch.to)
var rad: Radar
func _radars() -> void:
	if cfg.get("radar", true) and not rad: rad = Radar.new(); rad.race = self; add_child(rad)
	elif not cfg.get("radar", true) and rad: rad.queue_free(); rad = null
func _pits() -> void:
	if not pit and cfg.get("damage", true) and not cfg.get("fare", false) and not cfg.get("roam", false) and not cfg.has("route") and not cfg.get("preview", false): pit = Pit.new(); pit.race = self; add_child(pit)
	elif pit and not cfg.get("damage", true): pit.queue_free(); pit = null   # cars do not break any more: the barrier closes again
func _shine(r: Racer) -> void:   # lamps by night
	var c := r.car
	if Weather.night > 0 and not c.has_meta("beams"):
		var tint: Color = preload("res://visual/bmw_lamps.gd").of(c.id, c.get_meta("custom", {})); var b := [LAMPS.beam(c.id, c.size, tint), Weather.headlights(c.size, r.human and r.local, tint)]; c.set_meta("beams", b)
		for n in b: c.add_child(n)
	for n in c.get_meta("beams", []): n.visible = Weather.night > 0
# a rule changed while driving: `cfg` is kept too, so "from the beginning" starts with it. Not in a room: there everybody has to agree first
func rule(k: String, to: Variant) -> void:
	cfg[k] = to
	match k:
		"sky":
			if to != Weather.TURNS and to != Weather.kind: Weather.shift(self, world, to, 3.0)
			for r in racers: _shine(r)
			for n in traffic.cars: n.shine()
		"traffic": traffic.crowd(to, racers.filter(func(r): return r.human).size())
		"radar": _radars()
		"damage":
			tough = not to; Npc.tough = tough
			for r in racers: r.car.tough = tough
			_pits()
		"easy": for r in racers: if r.human and r.local: r.car.easy = to and not cfg.get("auto", false)
		"bump":
			Npc.mild = to
			for n in traffic.cars: n.weigh()
		"throws":
			Items.on = to
			if to and items.boxes.is_empty() and not cfg.get("fare", false): items.setup(rng.randi())
			for b in items.boxes: b.n.visible = to and b.wait <= 0.0
			if not to: for r in racers: r.empty()
func _arch(s: float, big: String, small: String) -> void:   # inflatable-looking gate and a chequered line on the asphalt
	var f := lane.frame(s); var g := Node3D.new(); add_child(g); g.global_transform = f; g.position.y -= 0.10; var red := Build.flat(Color(0.45, 0.01, 0.012), 0.45); var dark := Build.flat(Color(0.02, 0.02, 0.024), 0.5)
	for q in [[Vector3(-9.1, 3.3, 0), Vector3(1.0, 6.6, 1.0), red], [Vector3(9.1, 3.3, 0), Vector3(1.0, 6.6, 1.0), red], [Vector3(0, 7.2, 0), Vector3(19.2, 1.9, 1.0), dark]]:
		var b := BoxMesh.new(); b.size = q[1]; var m := MeshInstance3D.new(); m.mesh = b; m.material_override = q[2]; m.position = q[0]; g.add_child(m)
	for k in [1.0, -1.0]:
		var l := Label3D.new(); l.text = big + "   " + small; l.font = world.font; l.font_size = 128; l.pixel_size = 0.0095; l.position = Vector3(0, 7.2, 0.52 * k); l.rotation.y = 0.0 if k > 0 else PI; l.modulate = Color(1.0, 0.78, 0.25); g.add_child(l)
	var im := Image.create(32, 4, false, Image.FORMAT_RGB8)
	for x in 32:
		for y in 4: im.set_pixel(x, y, Color(0.8, 0.8, 0.8) if (x + y) % 2 else Color(0.02, 0.02, 0.02))
	var p := PlaneMesh.new(); p.size = Vector2(14.4, 1.8); var line := MeshInstance3D.new(); line.mesh = p; var mt := StandardMaterial3D.new(); mt.albedo_texture = ImageTexture.create_from_image(im); mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; mt.roughness = 0.8; line.material_override = mt; line.position.y = 0.118; g.add_child(line)
	for x in [-9.1, 9.1]:
		var c := StaticBody3D.new(); c.collision_layer = 1; var h := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1, 6.6, 1); h.shape = b; h.position = Vector3(x, 3.3, 0); c.add_child(h); g.add_child(c)
func _dress(r: Racer) -> void:   # smoke and flames
	var c := r.car; var out := {}
	for i in [2, 3]:
		for k in ["smoke", "dust", "mist"]:
			var p: GPUParticles3D = Fx.tyre_smoke() if k == "smoke" else Fx.mist() if k == "mist" else Fx.dust(); c.add_child(p); p.position = c.wheels[i].at - Vector3(0, c.wheels[i].r * 0.8, 0); out[k + str(i)] = p
	var f := Fx.flames(c); out.fire = f; var e := Fx.engine_smoke(); c.add_child(e); e.position = Vector3(0, 0.95, -c.size.z * 0.34); out.hot = e; c.set_meta("fx", out)
	if net and r.human: add_child(preload("res://game/mic_tag.gd").make(self, net, r))
	if not (r.human and r.local):
		var l := Label3D.new(); l.text = r.name; l.font = world.font; l.font_size = 48; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position = Vector3(0, c.size.y + 0.55, 0); l.modulate = Color(1, 0.9, 0.6) if r.human else Color(1, 1, 1, 0.8); l.outline_size = 10; l.visibility_range_begin = 9.0; l.visibility_range_end = 130; c.add_child(l)
var manage_occlusion := false
var cull_tick := 0
func _update_occlusion() -> void:
	var root := get_viewport()
	var camera := root.get_camera_3d()
	if not camera: return
	var close := false
	for piece in world.pieces.values():
		if piece.update_panels(camera.global_position): close = true
	if root.use_occlusion_culling != close: root.use_occlusion_culling = close

func _views(shown: Array) -> void:
	views = Control.new(); views.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); views.mouse_filter = Control.MOUSE_FILTER_IGNORE; var layer := CanvasLayer.new(); add_child(layer); layer.add_child(views); var root := get_viewport()
	manage_occlusion = shown.size() == 1 and not root.use_occlusion_culling and world.get("pieces") != null
	for i in shown.size():
		var r: Racer = shown[i]; var cam := Chase.new(); cam.target = r.car; cam.driver = r.brain if r.brain is Driver else null; cams[r] = cam; cam.aboard = r.brain == null; var hud := Hud.new(); hud.race = self; hud.r = r; huds[r] = hud
		if shown.size() == 1 and not Prefs.phone_like(): add_child(Rear.new(r.car)); Rear.now.no_shadows(world, [cam])
		if shown.size() == 1: add_child(cam); cam.make_current(); views.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			var box := SubViewportContainer.new(); box.stretch = true; box.anchor_right = 1; box.anchor_top = i * 0.5; box.anchor_bottom = i * 0.5 + 0.5; box.offset_top = 1 if i else 0; box.offset_bottom = 0 if i else -1; views.add_child(box); var sv := SubViewport.new(); box.add_child(sv); sv.world_3d = root.world_3d; sv.scaling_3d_mode = root.scaling_3d_mode; sv.scaling_3d_scale = root.scaling_3d_scale; sv.use_taa = root.use_taa; sv.positional_shadow_atlas_size = 0; sv.audio_listener_enable_3d = i == 0; sv.mesh_lod_threshold = root.mesh_lod_threshold * 2.0
			sv.add_child(cam); cam.make_current(); sv.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.small = true
	if shown.size() == 1 and not cfg.get("auto", false): add_child(Steady.new())
	if shown.size() > 1: root.disable_3d = true; halved = true; Prefs.halve(world)
var halved := false             # two pictures: the settings of the world were cut down for this race
func _exit_tree() -> void:
	if manage_occlusion:
		get_viewport().use_occlusion_culling = false
		if is_instance_valid(world):
			for piece in world.pieces.values(): piece.clear_panels()
	if halved: get_viewport().disable_3d = false; Prefs.apply(world, get_viewport())
func start() -> void: state = "count"; count = 4.0

func of(c: Object) -> Racer:
	for r in racers:
		if r.car == c: return r
	return null
func first_human() -> Racer:
	var best: Racer
	for r in racers:
		if r.human and r.time == 0 and (best == null or r.s > best.s): best = r
	return best
func set_boost(r: Racer, k: float) -> void: r.car.set_meta("boost", k)

func _physics_process(d: float) -> void:
	if state == "count":
		var a := ceili(count); count -= d
		if ceili(count) != a and count > 0 and a <= 4: snd("beep", null)
		if count <= 0: state = "go"; snd("go", null)
	if state == "go": clock += d
	if cfg.get("sky", 0) == Weather.TURNS and state == "go":
		var k := Weather.at_time(cfg.get("seed", 1), clock)
		if k != Weather.kind: Weather.shift(self, world, k)
	for r in racers:
		var f := lane.find(r.car.global_position, r.s); r.s = f.x; r.off = f.y; var c := r.car
		_astray(r, d); _hold(r, d)
		if not r.local: continue
		if rough: rough.feel(r)
		if c.easy: var rd := lane.dir(r.s); c.road_yaw = atan2(-rd.x, -rd.z)
		if c.trip: c.trip.edge = signf(r.off) if absf(r.off) > 3.6 else 0.0
		var floor_y := lane.rise(r.s) if absf(r.off) < 9.0 else 0.0; var over_ := c.global_position.y - floor_y
		if over_ < -0.45 and over_ > -4.0:   # slipped under the road: back on top, same speed
			var up := c.global_transform; up.origin.y = floor_y + 0.16; var v0 := c.linear_velocity; var w0 := c.angular_velocity
			if up.basis.y.y < 0.7: up.basis = lane.frame(r.s, r.off).basis
			c.put(up, c.speed); c.linear_velocity = Vector3(v0.x, 0, v0.z); c.angular_velocity = w0 * 0.3; sunk += 1
		for k in r.fx.keys():
			r.fx[k] -= d
			if r.fx[k] <= 0:
				r.fx.erase(k)
				if k == "shield":
					c.shell(0.0)
					if net: net.stain(racers.find(r), "shield", 0.0)
		c.grip = Weather.grip() * (0.09 if r.fx.has("oil") else 0.16 if r.fx.has("wet") else 0.84 if r.fx.has("flat") else 1.0); c.power_cut = c.get_meta("boost", 1.0) * (0.45 if r.fx.has("flat") else 0.0 if r.fx.has("wet") or r.fx.has("cough") or r.fx.has("oil") else 1.0)
		if cfg.get("fuel_reserve",false): c.power_cut*=.38
		if not r.fx.has("flat"): c.flat = -1
		c.drag_extra = 0.9 if r.fx.has("flat") else 0.0
		if ghost.has(r):
			ghost[r] -= d
			if ghost[r] < 0 and not _crowded(c): ghost.erase(r); c.collision_mask = 7; c.collision_layer = 2
		if r.combo_t > 0:
			r.combo_t -= d
			if r.combo_t <= 0: r.combo = 0
		if state == "go" and r.time == 0:
			if r.s >= FINISH and r.cop and hunt: pass   # brought back by the hunt
			elif r.s >= FINISH and r.cop: r.time = 9999.0
			elif r.s >= FINISH and not cfg.get("roam",false): _finish(r, clock)
			if over_ < -4 or over_ > 30 or absf(r.off) > 260: reset(r)
			if c.global_basis.y.y < 0.3 and c.linear_velocity.length() < 2.5: r.stuck += d * 2
			elif r.human and c.speed > 3: r.stuck = 0.0
			if r.human and r.stuck > 5: reset(r)
	if Engine.get_physics_frames() % 4 == 0: _order()
	if film and state == "go": film.tick()
	if due.size(): _settle()
	if net:
		send_t += 1
		if send_t % 2 == 0: net.send(self, send_t / 2)
# off the road or driving against the traffic: three seconds to put it right, then back on the road
const PATIENCE := 3.0
func _astray(r: Racer, d: float) -> void:
	if cfg.get("roam",false): return
	var c := r.car; var along := c.linear_velocity.dot(lane.dir(r.s)); var out := absf(r.off) > 8.2 and not (pit and pit.inside(r)); var against := along < -3.0
	if state != "go" or r.time > 0 or not (out or against): r.away = 0.0; r.why = ""; return
	r.away += d; r.why = "out" if out else "against"
	if r.away > PATIENCE and r.local: r.away = 0.0; reset(r)
var sunk := 0                    # how often a car had to be lifted back onto the road
const CUFFS := 3.0               # seconds beside the police without moving
func _hold(r: Racer, d: float) -> void:
	if state != "go" or r.cop or r.time > 0 or not cfg.get("chase", false): return
	var near := false
	for q in racers:
		if q.cop and absf(q.s - r.s) < 12.0 and q.car.global_position.distance_to(r.car.global_position) < 8.0: near = true
	r.shadowed = near
	r.held = r.held + d if near and r.car.linear_velocity.length() < 3.0 and clock > 6.0 else maxf(0.0, r.held - d * 2.0)
	if r.held < CUFFS or not r.local: return
	r.caught = true; r.time = 9998.0
	if net: net.finished(racers.find(r), r.time)
	if r.human: say(r, "اتمسكت!", Color(1, 0.3, 0.2), 4.0); snd("beep", null)
	_check_over()
func _crowded(c: Car) -> bool:
	for n in traffic.cars:
		if n.live and n.global_position.distance_to(c.global_position) < 5.5: return true
	for r in racers:
		if r.car != c and r.car.global_position.distance_to(c.global_position) < 5: return true
	return false
func rank(r: Racer) -> float: return r.time - (1e6 if r.sure else 5e5) if r.time > 0 and r.time < 9000 else r.time * 10.0 - r.s if r.time > 0 else -r.s   # arrived, still driving, caught or gone
func _order() -> void:
	if hunt:
		var h := racers.duplicate(); h.sort_custom(func(x, y): return hunt.rank(x) < hunt.rank(y))
		for i in h.size(): h[i].place = i + 1
		return
	var a := racers.duplicate(); a.sort_custom(func(x, y): return rank(x) < rank(y))
	a = a.filter(func(x): return not x.cop)
	for i in a.size(): a[i].place = i + 1
func _finish(r: Racer, t: float) -> void:
	r.time = t
	if film and r.human and r.local or film and r == racers[film.main]: film.mark(r, "end", 1.0, "النهاية")
	if fare: fare.arrive()
	if r.human and r.local: snd("win", null)
	if not net: _placed(r, maxf(t, last_in + 0.001))
	elif net.host: arrived(r, t)
	else: net.cross(racers.find(r))
# Online every computer has a clock of its own, a slow one even runs behind. So the host's clock alone decides who came first, and
# a place that has been given is never taken away again.
const SETTLE := 0.35             # a little longer than the oldest news can be (Net.late)
var due: Array = []              # host: [time, racer], over the line, place not given yet
var last_in := 0.0               # time of the last one who got a place
func arrived(r: Racer, t: float) -> void: r.time = t; due.append([t, r])
func _settle() -> void:
	due.sort_custom(func(a, b): return a[0] < b[0])
	while due.size() and due[0][0] <= clock - SETTLE:
		var q: Array = due.pop_front(); var t := maxf(q[0], last_in + 0.001); net.placed(racers.find(q[1]), t); _placed(q[1], t)
func _placed(r: Racer, t: float) -> void:
	r.time = t; r.sure = true; last_in = maxf(last_in, t); _order()
	for p: Person in [r.car.pilot, r.car.mate]:
		if p and (p.rides or r.place == 1): p.cheer = 3.5
	if r.human and r.local: say(r, "وصلت آخر الخط!" if fare else "هربت! محدش مسكك" if hunt else "وصلت! المركز %d" % r.place, Color(1, 0.85, 0.3), 4.0)
	_check_over()
func _check_over() -> void:
	if hunt:
		if state == "go" and hunt.over(): _end_soon()
		return
	for r in racers:
		if r.human and (r.time == 0 or r.time < 9000 and not r.sure): return
	if state != "done": state = "go"; _end_soon()
func _end_soon() -> void:
	if ending: return
	ending = true; var e := create_tween(); e.tween_interval(3.0); e.tween_callback(func(): state = "done"; _guess(); over.emit())
func _guess() -> void:   # those still driving get the time they would need
	for r in racers:
		if r.time == 0 and r.cop: r.time = 9999.0
		if r.time == 0: r.time = maxf(clock, last_in) + (FINISH - r.s) / clampf((r.s - START) / maxf(clock, 1), 15, 60)
	_order()

func _process(_d: float) -> void:
	if manage_occlusion:
		if cull_tick % 20 == 0: _update_occlusion()
		cull_tick += 1
	offer = maxf(0.0, offer - _d)
	Npc.eyes.clear()
	for k in cams: Npc.eyes.append(cams[k].global_position)
	for r in racers:
		var c := r.car; var fx: Dictionary = c.get_meta("fx"); var red: Node3D = c.get_meta("red"); red.visible = c.braking; c.blinkers(_d)
		for i in [2, 3]:
			var w: Car.Wheel = c.wheels[i]; var soft: bool = w.surf < 0.8; Fx.run(fx["smoke%d" % i], w.ground and not soft and w.loud > 0.35); Fx.run(fx["dust%d" % i], w.ground and soft and absf(c.speed) > 5 and Weather.soak < 0.4); Fx.run(fx["mist%d" % i], w.ground and Weather.soak > 0.4 and absf(c.speed) > (5.0 if soft else 11.0))
		_folk(r, _d); Fx.run(fx.fire, c.nitro_on or c.get_meta("backfire", 0) > Time.get_ticks_msec()); Fx.run(fx.hot, c.health < 0.45)
		if r.local and r.human or r == mate_seat: _skids(r)
func next_tool(r: Racer, way := 1) -> void:   # another of the tools we carry comes into the hand
	if not r.next(way): return
	net_item(r)
	if huds.has(r): snd("pick", r, Vector3.INF, 0.4)
func _folk(r: Racer, d: float) -> void:   # what the people in the car do
	var c := r.car
	for p: Person in [c.pilot, c.mate]:
		if not p or p.t_throw < 0.95: continue   # while the arm swings the hand keeps what it throws
		var has := r.item != "" and (p == c.mate or not c.mate)
		if has and p.holding != r.item: p.give(Items.mesh_of(r.item), Items.mat_of(r.item))
		p.holding = r.item if has else ""
	if c.mate:   # looks at whoever is close
		var w := 0.0; var bd := 26.0
		for q in racers:
			var g := absf(q.s - r.s)
			if q != r and g < bd: bd = g; w = (-2.1 if q.s < r.s else clampf((q.off - r.off) * 0.25, -0.7, 0.7))
		c.mate.want_look = w; var out := false
		if cams.has(r) and cams[r].aboard: out = cams[r].window; c.mate.want_look = clampf(cams[r].look.x, -2.4, 2.4)
		elif r.gaze_t > 0.0: r.gaze_t -= d; out = r.lean; c.mate.want_look = clampf(r.gaze.x, -2.4, 2.4)
		c.mate.window = out
	if cams.has(r) and c.pilot:
		var eye_: Chase = cams[r]; var own: bool = eye_.within(); var me: Person = c.mate if eye_.aboard and c.mate else c.pilot
		me.headless(own); c.cabin.live(own, c)
# ---------- driver and passenger change places ----------
var offer := 0.0                 # seconds left to say yes to the other one
var flipped := false             # same computer: which pad drives
func swap(r: Racer) -> void:     # somebody in this car pressed the key
	if cfg.get("mode") == "crew":
		flipped = not flipped
		if r.brain is Driver: r.brain.pad = int(flipped)
		say(r, "بدّلتوا الدراعات" if Input.get_connected_joypads().size() > 1 else "بدّلوا الأماكن", Color(0.6, 1, 0.7)); return
	if not net or state != "go" or r.time > 0: return
	if offer > 0.0: offer = 0.0; net.swap_yes(racers.find(r))
	elif net.swap_ask(racers.find(r)): say(r, "طلبت التبديل. مستني الموافقة", Color.WHITE)
func offered(r: Racer) -> void: offer = 7.0; say(r, "صاحبك عايز يبدّل مكانك. دوس T للموافقة", Color(0.6, 1, 0.7), 6.0)
func hand_over(r: Racer) -> Dictionary: return {"nitro": r.car.nitro, "score": r.score, "best": r.best, "combo": r.combo, "combo_t": r.combo_t, "fines": r.fines, "crashes": r.crashes, "resets": r.resets, "held": r.held, "bag": r.pack_bag(), "fx": r.fx.duplicate(), "flat": r.car.flat}
func _take(r: Racer, st: Dictionary) -> void:
	r.car.nitro = clampf(float(st.get("nitro", 0.35)), 0, 1); r.combo_t = float(st.get("combo_t", 0.0)); r.held = float(st.get("held", 0.0)); r.car.flat = clampi(int(st.get("flat", -1)), -1, 3); r.load_bag(st.get("bag"))
	for k in ["score", "best", "combo", "fines", "crashes", "resets"]: r.set(k, maxi(0, int(st.get(k, 0))))
	r.fx.clear(); var fx: Dictionary = st.get("fx", {})
	for k in fx: r.fx[k] = clampf(float(fx[k]), 0.0, 60.0)
func seats(r: Racer, now: int, st := {}) -> void:   # from this moment `now` drives, on every computer
	r.peer = now; offer = 0.0; var c := r.car; var mine: bool = now == net.id; var was := r.local; r.local = mine; r.immune = 1.0
	if mine == was: return
	if mine: _take(r, st)
	else: r.fx = {"shield": 999.0} if r.fx.has("shield") else {}   # from here the new driver counts the seconds
	c.net_pos = c.global_transform; c.net_v = c.linear_velocity; c.remote = not mine; c.steer = 0.0; c.throttle = 0.0; c.brake = 0.0; c.easy = mine and Prefs.d.handling == 0
	if r.brain: r.brain.queue_free(); r.brain = null
	if mine: var b := Driver.new(); b.race = self; b.r = r; r.brain = b; add_child(b); mate_seat = null
	else: mate_seat = r
	if cams.has(r): cams[r].driver = r.brain; cams[r].aboard = r.brain == null; cams[r].sit_down()
	r.gaze_t = 0.0
	for p: Person in [c.pilot, c.mate]:
		if p: p.headless(false)
	say(r, "إنت اللي سايق!" if mine else "بقيت الراكب", Color(0.6, 1, 0.7), 2.5)
func leave(r: Racer) -> void:   # whoever drove it left the room: the car goes, and nobody brakes for it, aims at it or hears it
	var c := r.car; r.gone = true; r.empty(); c.set_physics_process(false); c.freeze = true; c.linear_velocity = Vector3.ZERO; c.speed = 0.0; c.visible = false; c.collision_layer = 0; c.collision_mask = 0
	traffic.humans.erase(c); traffic.racers.erase(c); traffic.place.erase(c)
	if voices.has(r): voices[r].hush()
	if cams.has(r) and not r.local: _watch_other(r)
func _watch_other(r: Racer) -> void:   # we sat in that car: look on from somebody else's
	var to: Racer = null
	for q in racers: if q != r and not q.gone and not q.cop and (to == null or q.human and not to.human): to = q
	if mate_seat == r: mate_seat = null
	if to == null or cams.has(to): return
	for p: Person in [r.car.pilot, r.car.mate, to.car.pilot, to.car.mate]: if p: p.headless(false)
	var cam: Chase = cams[r]; var hud: Hud = huds[r]; cams.erase(r); huds.erase(r); cam.watch(to.car); hud.r = to; cams[to] = cam; huds[to] = hud
	if Rear.now: Rear.now.car = to.car
	say(to, "السواق خرج. بتتفرج على " + to.name, Color(1, 0.8, 0.3), 5.0)
# ---------- tyre marks ----------
var marks: MultiMesh
var mark_i := 0
var last := {}
func _skids(r: Racer) -> void:
	if not marks:
		marks = MultiMesh.new(); marks.transform_format = MultiMesh.TRANSFORM_3D; var p := PlaneMesh.new(); p.size = Vector2(0.20, 1.0); marks.mesh = p; marks.instance_count = 1400
		for i in 1400: marks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -50, 0)))
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.008, 0.008, 0.008, 0.55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.8; var n := MultiMeshInstance3D.new(); n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; n.multimesh = marks; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-4000, -5, -4000), Vector3(8000, 20, 8000)); n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(n)
	for i in 4:
		var w: Car.Wheel = r.car.wheels[i]; var k := [r, i]; var key := str(racers.find(r)) + str(i)
		if w.ground and w.loud > 0.25 and w.surf > 0.8:
			var p: Vector3 = w.pos + Vector3.UP * 0.012
			if last.has(key) and last[key].distance_to(p) > 0.25:
				var o: Vector3 = last[key]; var e := p - o
				if e.length() < 3.0: marks.set_instance_transform(mark_i, Transform3D(Basis.looking_at(e.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, e.length())), (o + p) * 0.5)); mark_i = (mark_i + 1) % 1400
				last[key] = p
			elif not last.has(key): last[key] = p
		else: last.erase(key)
# ---------- events ----------
func _crash(strength: float, at: Vector3, other: Object, dv: Vector3, r: Racer) -> void:
	if strength > 1.0: snd("crash%d" % (0 if strength < 3 else 1 if strength < 8 else 2), null, at, clampf(strength / 8.0, 0.25, 1.0)); Fx.crash(self, at, strength)
	if other is Npc and r.local and strength > 0.9:
		traffic.hit(r.car, other, dv, at)
		if not Npc.mild: other.net_hold = 0.5
		if net and not net.host: net.bump(other.index, (-dv * r.car.mass / other.info.mass).limit_length(22.0), at)
	if film and strength > 3.0 and r.human: film.mark(r, "hit", strength, "أكبر خبطة")
	if net and r.local and strength > 1.2 and not r.car.tough:   # the others see the damage too
		var c := r.car; var into := c.global_basis.inverse() * dv; var l := c.to_local(at)
		if absf(into.y) < strength * 0.7: l = Car.skin(l, into, c.size)
		net.stain(racers.find(r), "dent %.2f %.2f %.2f %.2f %.2f %.2f" % [l.x, l.y, l.z, into.x, into.y, into.z], 0.0)
	if strength > 2.5:
		r.crashes += 1
		if r.combo > 1 and r.human: say(r, "الغرزة اتكسرت", Color(1, 0.4, 0.3))
		r.combo = 0
func dented(r: Racer, a: PackedFloat64Array) -> void:   # a blow another computer's car took: only how it looks
	if a.size() != 6 or r.car.tough: return
	for x in a: if not is_finite(x): return
	var z := r.car.size; r.car.add_dent(Vector3(a[0], a[1], a[2]).clamp(Vector3(-z.x, 0, -z.z) * 0.5, Vector3(z.x * 0.5, z.y, z.z * 0.5)), Vector3(a[3], a[4], a[5]).limit_length(40.0)); Car.Loss.judge(r.car)
func _near(car: Car, _n: Npc, gap: float, fast: float) -> void:
	var r := of(car)
	if not r or not r.local or state != "go" or r.time > 0: return
	var close := gap < 1.15
	if close: r.combo += 1; r.combo_t = 4.5; r.best = maxi(r.best, r.combo)
	var p := int((40 + (180 * (1.2 - gap) if close else 0.0)) * maxi(1, r.combo) * clampf(fast / 20.0, 0.5, 2.0)); r.score += p; r.car.nitro = minf(1.0, r.car.nitro + (0.07 + 0.07 * (1.15 - gap) if close else 0.015))
	if close and film and r.human: film.mark(r, "pass", r.combo * 0.35 + (1.15 - gap) * 2.0 + fast * 0.03, "أحسن غرزة  ×%d" % r.combo if r.combo > 1 else "أحسن غرزة")
	if close:
		snd("near", r, Vector3.INF, 0.5); snd("whoosh", null, _n.global_position)
		say(r, ("غرزة" if gap > 0.55 else "غرزة على الشعرة") + ("  ×%d" % r.combo if r.combo > 1 else "") + "   +%d" % p, Color(1, 0.8, 0.25))
		if randf() < 0.45: snd("horn_bus" if _n.size.y > 2.3 else "horn" if randf() < 0.6 else "horn_small", null, _n.global_position)
		if r.combo % 5 == 0 and r.room() and not fare: items.give(r)
func mates(a: Racer, b: Racer) -> bool: return hunt != null and a != null and b != null and a.cop and b.cop   # hunters do not harm each other
func runners() -> int: return racers.filter(func(x): return not x.cop).size()
func reset(r: Racer) -> void:
	if r.shadowed and r.human and r.held > 0.0: say(r, "مش وإنت محاصر", Color(1, 0.5, 0.3), 1.0); return
	r.stuck = 0.0; r.away = 0.0; r.resets += 1; r.combo = 0; var guard: float = r.fx.get("shield", 0.0); r.fx.clear(); var best := lane.lane_off(1); var room := -1.0
	for i in 4:   # the emptiest lane
		var o := lane.lane_off(i); var free := 99.0
		for n in traffic.cars:
			if n.live:
				var d := n.global_position.distance_to(lane.at(r.s, o)); free = minf(free, d)
		if free > room + 0.5: room = free; best = o
	var c := r.car; c.put(lane.frame(clampf(r.s, 20, lane.length - 20.0), best), 9.0); c.position.y += 0.06; c.collision_mask = 1; c.collision_layer = 0; ghost[r] = 1.5
	if guard > 0: r.fx["shield"] = guard
	if c.health < 0.7: c.repair(); c.health = 0.75
func honk(r: Racer) -> void: snd("horn_bus" if fare else Garage.HORNS[Garage.trim(r.info.get("trim")).horn], null, r.car.global_position + r.car.global_basis.z * -2)
var hissed := {}
func air(r: Racer, way: float, d: float) -> void:   # the air suspension while its key is held
	if way == 0.0: hissed.erase(r); return
	if not r.car.lift(way, d): return
	var t: float = hissed.get(r, 1.0) + d
	if t > 0.45:
		t = 0.0; snd("hiss", null, r.car.global_position + Vector3.UP * 0.3, 0.6)
	hissed[r] = t; var cm := roundi((r.car.low_y - r.car.air_set) * 100.0); if huds.has(r): huds[r].now("الارتفاع ", "العادي" if cm == 0 else "+%d سم" % cm if cm > 0 else "-%d سم" % -cm)
func horn(r: Racer) -> void:
	honk(r)
	if net: net.stain(racers.find(r), "horn", 0.0)
	for n in traffic.cars:   # some drivers do move over
		if n.live and not n.loose and n.stream == 0 and n.lane > 0 and n.s > r.s and n.s < r.s + 35 and absf(n.off - r.off) < 2 and n.move_t >= 1 and n.blink == 0 and randf() < 0.5: n.signal_to(-1, 0.7)
func say(r: Racer, t: String, c: Color, long := 1.6) -> void:
	if huds.has(r): huds[r].say(t, c, long)
func stain_screen(r: Racer, kind: String) -> void:
	if not kind in Items.BLINDS: return
	if huds.has(r): huds[r].stain(kind)
	if net and r.local: net.stain(racers.find(r), kind, 0.0)   # a passenger on another computer
func tripped(r: Racer, kind: String, way: float) -> void:   # sound and, for the other computers, the look of it
	snd({"oil": "skid", "nails": "burst", "water": "wave", "smoke": "choke", "melon": "crash1"}[kind], null, r.car.global_position + Vector3.UP * 0.5, 1.6)
	if net and r.local: net.stain(racers.find(r), kind, way)
var flat_: Array[AudioStreamPlayer] = []     # players made once, used in turn
var deep: Array[AudioStreamPlayer3D] = []
var flat_i := 0
var deep_i := 0
func _stock() -> void:   # everything a crash needs, before the race
	for i in 8: var p := AudioStreamPlayer.new(); add_child(p); flat_.append(p)
	for i in 20: var p := AudioStreamPlayer3D.new(); p.unit_size = 12; p.max_distance = 260; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(p); deep.append(p)
	for n in ["crash0", "crash1", "crash2", "near", "whoosh", "horn", "horn_small", "horn_bus", "pick", "throw", "splat"]: sounds.append(Voice.sound(n))
	Fx.stock(self)
var sounds := []                # keeps them in memory
func snd(n: String, r: Racer = null, at := Vector3.INF, loud := 1.0) -> void:
	if r and not huds.has(r) and at == Vector3.INF: return
	var s := Voice.sound(n)
	if not s: return
	if at == Vector3.INF:
		var p: AudioStreamPlayer = flat_[flat_i]; flat_i = (flat_i + 1) % flat_.size(); p.stream = s; p.volume_db = linear_to_db(loud * 0.7); p.play()
	else:
		var p: AudioStreamPlayer3D = deep[deep_i]; deep_i = (deep_i + 1) % deep.size(); p.stream = s; p.volume_db = linear_to_db(loud); p.pitch_scale = randf_range(0.92, 1.08); p.global_position = at; p.play()
func net_item(r: Racer) -> void:
	if net: net.item(racers.find(r), r.pack_bag())
func net_throw(r: Racer, k: String, from: Vector3, v: Vector3) -> void:
	if net: net.throw(racers.find(r), k, from, v)
func net_box(i: int) -> void:
	if net: net.box(i)
func net_scored(by: Racer, r: Racer) -> void:
	if net and not by.local: net.scored(racers.find(by), racers.find(r))
