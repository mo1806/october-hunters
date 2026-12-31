extends Race
# Friends in one closed place: drive about, get out, walk, take pictures. No traffic, no crowd, no parked cars, nothing breaks, nobody wins.
# It is a Race so that cars, sounds and the network work as they do on the road; everything that belongs to racing is left out.
const Yard := preload("res://world/yard.gd")
const Walker := preload("res://game/walker.gd")
const Mic := preload("res://game/mic_tag.gd")
const Glass := preload("res://ui/meet_glass.gd")
var main: Node                   # ui/main.gd
const Duel := preload("res://game/duel.gd")
var duel: Node                   # two race beside the place, the others look on
var yard: Node3D
var me: Racer
var glass: Control               # words and, on a phone, the buttons
var walkers := {}                # racer -> who got out
var gone_away := []              # crowd and parked cars that were taken away
var had := -1                    # pieces of the road we have already emptied
var stand: Camera3D              # behind the walker
var eye: Camera3D                # of the pictures
var shooting := false
var turn := Vector2(0, -0.12)    # where we look on foot
var tick := 0
func setup(w: Node3D, cfg_: Dictionary, list: Array, net_: Node = null) -> void:
	world = w; cfg = cfg_; net = net_; rng.randomize(); stretch = world.STAGES[0]; START = stretch.a; FINISH = stretch.b; lane = world.lane(); tough = true; state = "go"
	for n in [traffic, items]: n.process_mode = PROCESS_MODE_DISABLED; add_child(n)
	items.race = self; Items.on = false; world.showcase = true; _empty(); _stock(); _place()
	for i in list.size(): racers.append(null); _add(i, list[i])
	for r in racers: if r.local: me = r
	views = Control.new(); views.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); views.mouse_filter = Control.MOUSE_FILTER_IGNORE; var layer := CanvasLayer.new(); add_child(layer); layer.add_child(views)
	var cam := Chase.new(); cam.target = me.car; cam.driver = me.brain; cams[me] = cam; add_child(cam); cam.make_current()
	stand = Camera3D.new(); eye = Camera3D.new()
	for c in [stand, eye]: c.near = 0.05; c.far = 5000.0; c.fov = 60; c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(c)
	duel = Duel.new(); duel.meet = self; add_child(duel); glass = Glass.new(); glass.meet = self; huds[me] = glass; views.add_child(glass); glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _light()
	if not cfg.get("auto", false): add_child(Steady.new())
func _exit_tree() -> void:
	super(); world.showcase = false
	if Weather.now: Weather.now.show(); _hush_rain(false)
	for n in gone_away: if is_instance_valid(n): n.show()
# ---------- the place ----------
func _empty() -> void:   # nobody and nothing in our way: the crowd and the parked cars wait until we are gone
	if world.pieces.keys().hash() == had: return
	had = world.pieces.keys().hash()
	for n in world.parts(): if (n.has_meta("folk") or n.has_meta("parked")) and n.visible: n.hide(); gone_away.append(n)
func _place() -> void:
	if duel: duel.stop()
	if yard: yard.queue_free(); remove_child(yard)
	yard = Yard.new(); add_child(yard); yard.build(world, int(cfg.meet)); world.sand.position = Vector3(yard.global_position.x, -0.03, yard.global_position.z)
func _light() -> void:
	yard.light(); var in_: bool = yard.inside()
	for c in [stand, eye] + cams.values(): c.environment = yard.env
	if Weather.now: Weather.now.visible = not in_; _hush_rain(in_)
	for r in racers: if not r.gone: _shine(r)
func _hush_rain(on: bool) -> void: if Weather.now and Weather.now.sound: Weather.now.sound.stream_paused = on
func move(at: int, sky: int) -> void:   # the host took everybody somewhere else, or turned the clock
	at = clampi(at, 0, Yard.LIST.size() - 1); sky = clampi(sky, 0, Weather.NAMES.size() - 1); var new: bool = at != cfg.meet; cfg.meet = at; cfg.sky = sky
	if sky != Weather.kind: Weather.shift(self, world, sky, 2.0)
	if new:
		_place()
		for r in racers:
			if r.gone: continue
			_sit(r); r.car.put(yard.spot(racers.find(r))); ghost.erase(r); r.car.collision_layer = 2; r.car.collision_mask = 7
		last.clear()
		if marks: for i in marks.instance_count: marks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -50, 0)))
		say(me, Yard.LIST[at].name, Color(1, 0.8, 0.3), 3.0)
	_light()
# ---------- who is here ----------
func guests() -> Array:   # as a newcomer has to build it: same numbers, those who left stay as empty places
	return racers.map(func(r): return (r.info as Dictionary).merged({"gone": r.gone}, true))
func _add(i: int, q: Dictionary) -> void:
	var r := Racer.new(); racers[i] = r; r.name = q.name; r.human = true; r.peer = q.get("peer", 1); r.local = net == null or r.peer == net.id; r.info = q; var look: String = q.get("look", "sport")
	var c := Car.make(q.car, Garage.PAINTS[q.paint], 0.10); c.name = "guest%d_%d" % [i, Time.get_ticks_usec()]; c.tough = true; c.easy = r.local and Prefs.d.handling == 0; r.car = c; add_child(c); var t := Garage.trim(q.get("trim")); c.suit(t); c.crew(look if Person.LOOKS.has(look) else "sport", ""); c.remote = not r.local
	if t.kit.size() or t.low: var C := preload("res://visual/custom.gd"); C.apply(c, C.normalize(t.kit), 100, t.low)
	c.put(yard.spot(i)); c.crashed.connect(_crash.bind(r)); var lamp := LAMPS.brake(c.id, c.size); c.add_child(lamp); c.set_meta("red", lamp); c.sides = LAMPS.sides(c.id, c.size)
	for l in c.sides: c.add_child(l)
	_shine(r)
	if r.local: var d := Driver.new(); d.race = self; d.r = r; r.brain = d; add_child(d)
	var v := Voice.new(); v.car = c; v.mine = r.local; c.add_child(v); voices[r] = v; _dress(r)
	if q.get("gone", false): leave(r)
func admit(i: int, q: Dictionary) -> void:   # somebody came while we are here
	if i < 0 or i > racers.size() or i > 11: return
	if i == racers.size(): racers.append(null)
	else: var old := racers[i]; voices.erase(old); ghost.erase(old); old.car.queue_free()
	for k in 4: last.erase(str(i) + str(k))
	_add(i, q); say(me, q.name + " وصل", Color(0.6, 1, 0.7), 3.0)
func leave(r: Racer) -> void:
	_sit(r); super(r)
	if me and not r.info.get("gone", false): say(me, r.name + " مشي", Color(1, 0.8, 0.3), 3.0)
func here() -> int: return racers.filter(func(r): return not r.gone).size()
# ---------- out of the car and back ----------
func foot() -> Node3D: return walkers.get(me)
func swap(r: Racer) -> void: step(r)   # the key that changes places in a race
func step(_r: Racer = me) -> void:
	if duel.mine() or duel.watching: return
	var c := me.car
	if walkers.has(me):
		if foot().global_position.distance_to(c.global_position) > 4.2: say(me, "قرّب من عربيتك", Color.WHITE, 1.4); return
		_sit(me); snd("click", me); return
	if c.linear_velocity.length() > 2.0: say(me, "اقف الأول", Color.WHITE, 1.2); return
	var p: Vector3 = beside(c)
	if p == Vector3.INF: say(me, "مفيش مكان تنزل", Color.WHITE, 1.4); return
	_get_out(me).stand(p, atan2(-c.global_basis.z.x, -c.global_basis.z.z)); turn = Vector2(atan2(c.global_basis.z.x, c.global_basis.z.z), -0.12); stand.make_current(); snd("click", me)
	me.brain.set_process(false); me.brain.set_physics_process(false)
func beside(c: Car) -> Vector3:   # the first free place around the car, the driver's door first
	var f := PhysicsShapeQueryParameters3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.3; s.height = 1.6; f.shape = s; f.collision_mask = 7; var x := c.size.x / 2 + 0.55; var z := c.size.z / 2 + 0.6
	for q in [Vector3(-x, 0, -0.1), Vector3(x, 0, -0.1), Vector3(-x, 0, 1.2), Vector3(x, 0, 1.2), Vector3(0, 0, z), Vector3(0, 0, -z)]:
		var p: Vector3 = c.global_position + Basis(Vector3.UP, c.global_rotation.y) * q; p.y = c.global_position.y + 0.12; f.transform = Transform3D(Basis(), p + Vector3.UP * 0.95)
		if yard.holds(p, -0.3) and get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty(): return p
	return Vector3.INF
func _get_out(r: Racer) -> Node3D:
	var w := Walker.new(); add_child(w); w.build(r.info.get("look", "sport"), r.name, world.font, r == me); walkers[r] = w
	if r.car.pilot: r.car.pilot.hide()
	if shooting and w.tag: w.tag.hide()
	return w
func _sit(r: Racer) -> void:
	if not walkers.has(r): return
	walkers[r].queue_free(); walkers.erase(r)
	if r.car.pilot: r.car.pilot.show()
	if r != me: return
	me.brain.set_process(true); me.brain.set_physics_process(true)
	if not shooting: cams[me].make_current()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
func walks(r: Racer, a: Array) -> void:   # word from another computer
	if r.local or r.gone or a.is_empty(): return
	if not a[0]: _sit(r); return
	if a.size() < 5 or not a[1] is Vector3 or not a[3] is Vector3 or not a[1].is_finite() or not a[3].is_finite() or not yard.holds(a[1], 4.0): return
	var fresh := not walkers.has(r); var w: Node3D = _get_out(r) if fresh else walkers[r]
	if fresh: w.stand(a[1], float(a[2]))
	w.take(a[1], float(a[2]), a[3].limit_length(8.0), clampi(int(a[4]), 0, 4), net.late(r.peer))
func reset(r: Racer) -> void:   # back to the own place, or to the own car
	if duel.has(r): duel.give_up(); return
	if walkers.has(r): var p: Vector3 = beside(r.car); if p != Vector3.INF: walkers[r].stand(p, walkers[r].facing); return
	var i := racers.find(r); var c := r.car
	for k in 12:
		var t: Transform3D = yard.spot(i + k)
		if racers.all(func(q): return q == r or q.gone or q.car.global_position.distance_to(t.origin) > 4.6): c.put(t); break
	r.stuck = 0.0
# ---------- every moment ----------
func busy() -> bool: return shooting or main != null and main.page != null
func _physics_process(d: float) -> void:
	clock += d; tick += 1; world.showcase = true
	if tick % 30 == 0: _empty()
	duel.follow()
	for r in racers:
		if not r.local: continue
		var c := r.car; c.grip = 1.0 if yard.inside() else Weather.grip(); c.power_cut = 1.0; c.nitro = minf(1.0, c.nitro + d * 0.06); c.road_yaw = NAN; var off: bool = walkers.has(r) or busy() or duel.watching
		if duel.has(r): r.stuck = r.stuck + d if c.global_basis.y.y < 0.4 else 0.0; duel.drive(r, d); continue
		if off: c.throttle = 0.0; c.brake = 0.0; c.steer = 0.0; c.nitro_on = false; c.handbrake = true
		if not walkers.has(r): r.brain.set_physics_process(not off); r.brain.set_process(not off)
		r.stuck = r.stuck + d if c.global_basis.y.y < 0.4 and c.linear_velocity.length() < 2.5 else 0.0
		if r.stuck > 2.0 or not yard.holds(c.global_position): reset(r)
		if walkers.has(r):
			var w: Node3D = walkers[r]; w.wish = Vector3.ZERO if busy() or duel.watching else _way()
			if not yard.holds(w.global_position): reset(r)
	if net and net.on:
		if tick % 2 == 0: net.send(self, tick / 2)
		var w := foot(); var i := racers.find(me)
		if w and tick % 3 == 0: net.foot(i, w.pack())
		elif not w and tick % 30 == 0: net.foot(i, [false])   # again and again: somebody new, or a lost word
func _key(k: Array) -> bool: return k.any(func(x): return Input.is_physical_key_pressed(x))
func _way() -> Vector3:   # the keys, the stick or the thumb, as seen from behind
	var v := Vector2(float(_key([KEY_D, KEY_RIGHT])) - float(_key([KEY_A, KEY_LEFT])), float(_key([KEY_S, KEY_DOWN])) - float(_key([KEY_W, KEY_UP]))); var run := _key([KEY_SHIFT]) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() > 0.2: v = j
	if glass.stick.length() > 0.12: v = glass.stick; run = v.length() > 0.92
	v = v.limit_length(1.0); return Basis(Vector3.UP, turn.x) * Vector3(v.x, 0, v.y) * (Walker.RUN if run else Walker.WALK)
func _folk(r: Racer, d: float) -> void:
	if r.gone: return
	if r == me and (shooting or walkers.has(me) or duel.watching): me.car.pilot.headless(false); me.car.cabin.live(false, me.car); return
	super(r, d)
func _process(d: float) -> void:
	super(d); var w := foot()
	if shooting: _photo(d); return
	if not w: return
	if not busy():
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and not Prefs.phone_like() and not Net.testing() and DisplayServer.window_is_focused(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if j.length() > 0.15: look(j * d * 420.0)
		look(glass.took() * 0.9)
	var o: Vector3 = w.get_global_transform_interpolated().origin + Vector3.UP * 1.45; var b := Basis.from_euler(Vector3(turn.y, turn.x, 0)); var at := o + b * Vector3(0.35, 0.15, 3.1); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, at, 1))
	if h: at = h.position + (o - h.position).normalized() * 0.25
	stand.global_transform = Transform3D(b, yard.clamp_eye(at))
func look(by: Vector2) -> void: turn = Vector2(wrapf(turn.x - by.x * 0.0040, -PI, PI), clampf(turn.y - by.y * 0.0032, -1.1, 0.75))
func press(k: String) -> void:   # a key, a pad button or a button on the glass
	match k:
		"step": step()
		"photo": leave_photo() if shooting else photo()
		"home": reset(me)
		"race": call_race()
		"duel", "yes": duel.key()
		"no": duel.no()
		"pose": pose_(posmod(foot().pose() + 1, 5) if foot() else 0)
func pose_(k: int) -> void: if foot(): foot().strike(k)
var pressed_ := {}
func _input(e: InputEvent) -> void:
	if shooting: _photo_input(e); return
	if busy(): return
	if e is InputEventMouseMotion and foot() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look(e.relative)
	if e is InputEventKey and e.pressed and not e.echo and not preload("res://net/talk.gd").twice(e, pressed_):
		var k: int = e.physical_keycode
		if k == KEY_F or k == KEY_T and foot(): press("step")
		elif k == KEY_P: press("photo")
		elif k == KEY_G: press("race")
		elif k == KEY_Z: press("duel")
		elif k == KEY_X and duel.st() == "ask": press("no")
		elif foot() and k >= KEY_1 and k <= KEY_5: pose_(k - KEY_1)
		elif foot() and k == KEY_R: press("home")
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_BACK: press("photo")
		elif e.button_index == JOY_BUTTON_DPAD_UP: press("race")
		elif foot(): match e.button_index:
			JOY_BUTTON_DPAD_DOWN: press("step")
			JOY_BUTTON_X: press("pose")
			JOY_BUTTON_Y: press("home")
# ---------- a race from here ----------
func call_race() -> void:
	if duel.st() != "": say(me, "استنى الدراج يخلص", Color(1, 0.8, 0.3), 1.6); return
	if net and net.on: net.race_key()   # calls for one; when one is called, in or out
func called(_by: String) -> void: snd("go")   # the board on the glass says who
# ---------- pictures ----------
var on_whom := 0                 # what the picture turns around: me, my car, all of us, then each friend
var aim := Vector3.ZERO          # moved away from there by hand
var spin := Vector2(0.6, 0.16)
var far := 5.0
var lens: CameraAttributesPractical
var three := 0.0                 # seconds until the group picture
var note: Label
var booth: Control               # the buttons, ui/gather.gd
func photo() -> void:
	if shooting or busy() or duel.mine(): return
	if duel.watching: duel.watch(false)
	shooting = true; on_whom = 0; aim = Vector3.ZERO; three = 0.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; views.hide(); names(false); eye.fov = 42; lens = CameraAttributesPractical.new(); lens.dof_blur_far_enabled = true; lens.dof_blur_far_transition = 6; lens.dof_blur_amount = 0.07; eye.attributes = lens
	var f: float = turn.x if foot() else atan2(me.car.global_basis.z.x, me.car.global_basis.z.z); spin = Vector2(f + PI - 0.6, 0.12); far = 3.4 if foot() else 6.4; eye.make_current(); _photo(0.0)
	if main: preload("res://ui/gather.gd").booth(main, self)
func leave_photo() -> void:
	if not shooting: return
	shooting = false; three = 0.0; names(true); views.show(); (stand if foot() else cams[me]).make_current()
	if main: main.ui.show(); main._resume(); glass.fresh()
func names(on: bool) -> void:
	for w in walkers.values(): if w.tag: w.tag.visible = on
	for r in racers: for n in r.car.get_children(): if n is Label3D and n.text == r.name: n.visible = on
func targets() -> Array:   # [name, where]
	var a := [["إنت" if foot() else "عربيتك", foot().global_position + Vector3.UP * 1.15 if foot() else me.car.global_position + Vector3.UP * 0.7]]
	if foot(): a.append(["عربيتك", me.car.global_position + Vector3.UP * 0.7])
	var mid := Vector3.ZERO; var n := 0
	for r in racers: if not r.gone: mid += (walkers[r] if walkers.has(r) else r.car).global_position; n += 1
	if n > 1: a.append(["كلنا", mid / n + Vector3.UP * 1.0])
	for r in racers: if not r.gone and r != me: a.append([r.name, walkers[r].global_position + Vector3.UP * 1.15 if walkers.has(r) else r.car.global_position + Vector3.UP * 0.7])
	return a
func next_target() -> String: on_whom += 1; aim = Vector3.ZERO; var a := targets(); on_whom %= a.size(); far = 13.0 if a[on_whom][0] == "كلنا" else far; return a[on_whom][0]
func _photo(d: float) -> void:
	var a := targets(); var o: Vector3 = a[mini(on_whom, a.size() - 1)][1]
	var v := Vector3(float(_key([KEY_D])) - float(_key([KEY_A])), 0, float(_key([KEY_S])) - float(_key([KEY_W]))); aim += Basis(Vector3.UP, spin.x) * v * d * 4.0; aim = aim.limit_length(30.0)
	eye.fov = clampf(eye.fov + 32.0 * d * (float(_key([KEY_E])) - float(_key([KEY_Q]))), 14, 87); lens.exposure_multiplier = clampf(lens.exposure_multiplier + d * (float(_key([KEY_UP])) - float(_key([KEY_DOWN]))), 0.25, 3.0)
	var to: Vector3 = yard.clamp_eye(o + aim); var from := to + Basis.from_euler(Vector3(-spin.y, spin.x, 0)) * Vector3(0, 0, far); from = yard.clamp_eye(from); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to, from, 1))
	if h and h.position.distance_to(to) > 0.6: from = h.position + (to - h.position).normalized() * 0.2
	if from.distance_to(to) > 0.05: eye.look_at_from_position(from, to)
	lens.dof_blur_far_distance = from.distance_to(to) + 2.0
	if three > 0.0:
		var was := ceili(three); three -= d
		if ceili(three) != was and three > 0.0: snd("beep")
		if note: note.text = "%d" % ceili(maxf(three, 0.0))
		if three <= 0.0: three = 0.0; capture()
func timer() -> void:   # everybody hears about it, so that they can stand still
	if three > 0.0: return
	three = 3.0; snd("beep")
	if net and net.on: net.meet_shot()
func posing(who: String) -> void: say(me, who + " بيصوّر! 3 ثواني", Color(1, 0.8, 0.3), 3.2); snd("beep")
var taken := ""                  # the last picture
func capture() -> void:
	if main: main.ui.hide()
	RenderingServer.force_draw(false); taken = preload("res://ui/snap.gd").keep(get_viewport()); snd("click")
	if main: main.ui.show()
	if note: note.text = "اتحفظت في الصور  •  " + taken if taken != "" else "الصورة متحفظتش"
func _photo_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_P: leave_photo()
			KEY_F8: capture()
			KEY_H: if main: main.ui.visible = not main.ui.visible
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: pose_(e.physical_keycode - KEY_1)
	if main and not main.ui.visible and Prefs.phone_like() and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed: main.ui.show(); get_viewport().set_input_as_handled(); return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: spin = Vector2(spin.x - e.relative.x * 0.006, clampf(spin.y + e.relative.y * 0.005, -0.25, 1.45))
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom(-1)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom(1)
func zoom(way: int) -> void: far = clampf(far * (1.0 + 0.1 * way), 1.2, 32.0)
func go_back() -> bool:   # Esc
	if not shooting: return false
	leave_photo(); return true
# ---------- nothing of a race ----------
func _check_over() -> void: pass
func _end_soon() -> void: pass
func start() -> void: pass
func rule(_k: String, _to: Variant) -> void: pass
func next_tool(_r: Racer, _w := 1) -> void: pass
func horn(r: Racer) -> void:
	honk(r)
	if net and net.on: net.stain(racers.find(r), "horn", 0.0)
