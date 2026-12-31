extends Node
# Two of the friends race on the strip beside the place, the others stay where they are and look on. The host keeps the word of it in net.duel; every computer times its own car.
# net.duel: st: ask, run, end. by, to: peers. names. len: metres. left: seconds to answer. t: seconds since the start of this state. go: when green comes. res: peer -> [reaction, time, km/h, foul]. win: peer, 0 = nobody
const TELL := 7.0                # the result stays this long
const LATE := 40.0               # who is not there by then has lost
static var long := 0             # which of Strip.LONG was chosen last
var meet: Node
var was := ""                    # the state we have acted on
var seen := 0
var pair := []                   # the two racers, left lane first
var from := 0.0                  # where our own nose stood
var react := NAN
var told := false                # our result is out
var lit := -1
var watching := false            # we look on from beside them
var cam: Camera3D
var side := 1.0
func now() -> Dictionary: return meet.net.duel if meet.net else {}
func st() -> String: return now().get("st", "")
func strip() -> Node3D: return meet.yard.strip
func has(r: Racer) -> bool: return pair.has(r)   # stands on the strip, not in the yard
func mine() -> bool: return pair.has(meet.me)
func running() -> bool: return was == "run"
func asked() -> bool: return st() == "ask" and now().to == meet.net.id
func key() -> void:   # one key for all of it
	match st():
		"": if meet.main and meet.here() > 0: preload("res://ui/gather.gd").duel(meet.main)
		"ask":
			if asked(): meet.net.duel_answer(true)
			elif now().by == meet.net.id: meet.net.duel_answer(false)
		_: if not mine(): watch(not watching)
func no() -> void: if st() == "ask" and meet.net.id in [now().to, now().by]: meet.net.duel_answer(false)
func watch(on: bool) -> void:
	if on == watching: return
	watching = on
	if on: cam = Camera3D.new(); cam.near = 0.05; cam.far = 5000.0; cam.fov = 58; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.environment = meet.yard.env; _look(1000.0); cam.make_current()
	else:
		cam.queue_free(); cam = null
		if not meet.shooting: (meet.stand if meet.foot() else meet.cams[meet.me]).make_current()
func _look(d: float) -> void:   # behind the two and a little above them, swinging slowly over
	var s := 0.0; var gap := 0.0; var l := []
	for r in pair: if is_instance_valid(r.car) and not r.gone: l.append(strip().where(r.car.get_global_transform_interpolated().origin).x)
	if l.is_empty(): return
	s = l.min(); gap = l.max() - s; side = lerpf(side, -1.0 if fmod(now().get("t", 0.0), 14.0) > 7.0 else 1.0, 1.0 - exp(-d * 0.8))
	var at: Vector3 = strip().at(maxf(s - 8.0, -10.0), side * 3.6, 2.7); var to: Vector3 = strip().at(s + 5.0 + minf(gap, 40.0) * 0.6, 0.0, 0.7)
	cam.look_at_from_position(at, to); cam.fov = lerpf(cam.fov, 58.0 + clampf(gap, 0, 20) * 0.4, 1.0 - exp(-d * 3.0))
# ---------- from one state to the next ----------
func follow() -> void:   # every tick
	var s := st(); var n: int = now().get("n", 0)
	if s == was and n == seen: return
	var old := was; was = s; seen = n
	if pair.size() and s in ["", "ask"]: _over()   # the next one may be called in the same moment
	if s == "run": _begin()
	elif s == "ask":
		if asked(): meet.snd("go")
	elif s == "end": meet.snd("win" if now().win == meet.net.id else "beep")
	if s == "" and old == "ask": meet.say(meet.me, "الدراج اتلغى", Color(1, 0.8, 0.3), 2.0)
func _begin() -> void:
	pair = []; told = false; react = NAN; lit = -1; strip().length(now().len)
	for p in [now().by, now().to]: for r in meet.racers: if r.peer == p and not r.gone: pair.append(r); break
	for i in pair.size():
		var r: Racer = pair[i]; meet._sit(r)
		if r == meet.me:
			if watching: watch(false)
			if meet.shooting: meet.leave_photo()
			elif meet.main and meet.main.page: meet.main._resume()
			from = -r.car.size.z / 2 - 0.15
		r.car.put(strip().grid(i if pair.size() > 1 else 0, r.car.size)); r.car.collision_mask = 3; r.car.nitro = 1.0; meet.ghost.erase(r)
	if not mine(): meet.say(meet.me, "بُص على الحارتين" if meet.glass.phone else "بُص على الحارتين   •   \u2066Z\u2069 اتفرج من جنبهم", Color(1, 0.8, 0.3), 4.0)
func _over() -> void:
	if watching: watch(false)
	var l := pair; pair = []
	for r in l:
		if r.gone: continue
		r.car.collision_mask = 7
		if r.local: meet.reset(r)
	for i in 2: strip().show_lamps(i, [])
func stop() -> void: if pair.size() or watching: was = ""; _over()   # the place is taken away
# ---------- driving ----------
func drive(r: Racer, d: float) -> void:   # instead of the rules of the yard, for our own car
	var c := r.car; var q := now(); var t: float = q.get("t", 0.0); var s: float = strip().where(c.global_position).x; c.power_cut = 1.0; c.road_yaw = strip().yaw()
	var hold: bool = q.st == "run" and t < q.go - 1.5; var free: bool = q.st == "run" and not hold and not told
	r.brain.set_physics_process(free and not meet.busy()); r.brain.set_process(true)
	if hold:
		c.throttle = 0.0; c.brake = 0.0; c.steer = 0.0; c.handbrake = true; c.nitro_on = false; c.nitro = 1.0
		if r.brain.on("up") and c.spec.get("kind", "") != "e": c.rpm = lerpf(c.rpm, c.spec.redline * 0.7, 0.08)
		return
	if free:
		if not c.easy and absf(c.steer) < 0.05 and c.speed > 5.0 and c.touching >= 3:   # nobody turns the wheel: the realistic car also keeps its lane (the easy one does it by road_yaw)
			c.apply_torque(Vector3.UP * clampf(angle_difference(c.global_rotation.y, strip().yaw()) * 14.0 - c.angular_velocity.y * 4.0, -2.0, 2.0) * c.inertia.y)
		if meet.busy(): c.throttle = 0.0; c.brake = 0.0; c.steer = 0.0; c.nitro_on = false
		if is_nan(react) and s > from + 0.3: react = t - q.go; if react < 0.0: meet.say(r, "طلعت قبل الأخضر!", Color(1, 0.35, 0.25), 3.0); meet.snd("beep")
		var over: float = s + c.size.z / 2 - q.len
		if over >= 0.0: _tell([react, t - q.go - over / maxf(c.speed, 5.0), c.speed * 3.6, react < 0.0])
		elif t > q.go + LATE or not strip().holds(c.global_position) or r.stuck > 2.0: give_up()
		return
	# over the line: it brakes itself, straight on, with more than the tyres can do
	var off: float = strip().where(c.global_position).y; var lane: float = strip().LANE * (1 if pair.find(r) else -1); c.throttle = 0.0; c.nitro_on = false; c.brake = 1.0 if c.speed > 4.0 else 0.0; c.handbrake = c.speed < 4.0
	c.steer = clampf(-angle_difference(c.global_rotation.y, strip().yaw()) * 3.0 + clampf((lane - off) * 0.04, -0.1, 0.1), -1.0, 1.0) if c.speed > 4.0 else 0.0
	if c.speed > 2.0: var v: Vector3 = c.linear_velocity; c.linear_velocity -= Vector3(v.x, 0, v.z).normalized() * minf(d * 16.0, c.speed)
func give_up() -> void: if mine() and st() == "run" and not told: _tell([0.0 if is_nan(react) else react, 9999.0, 0.0, not is_nan(react) and react < 0.0])
func _tell(a: Array) -> void:
	told = true; meet.net.duel_done(a)
	if a[1] < 9000.0 and not a[3] and meet.main:   # over the line and not too early: for the leaderboards
		var id: String = meet.me.car.id
		for q in [["react", a[0]], ["drag%d" % int(now().len), a[1]], ["speed", a[2]]]: meet.main.recs.add(q[0], q[1], id)
# ---------- lamps and pictures ----------
func _process(d: float) -> void:
	if watching: _look(d)
	var q := now()
	if not q.get("st", "") in ["run", "end"] or pair.is_empty(): return
	var n := step(q); if n != lit and q.st == "run": lit = n; if n in [1, 2, 3]: meet.snd("beep")
	elif n == 4: meet.snd("go")
	for i in 2:
		var p: int = q.to if i else q.by; var foul: bool = q.res.has(p) and q.res[p][3] or i < pair.size() and pair[i] == meet.me and react < 0.0
		strip().show_lamps(i, [4] if foul else [3] if n == 4 else range(n))
static func step(q: Dictionary) -> int:   # 0 dark, 1-3 yellow, 4 green
	var l: float = q.go - q.t; return 4 if l <= 0.0 or q.st == "end" else 3 if l <= 0.5 else 2 if l <= 1.0 else 1 if l <= 1.5 else 0
