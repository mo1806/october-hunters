extends Node
# The hunt: one of the players hunts the others, whoever is caught becomes police too and hunts on. Reaching the end of the road is an escape.
# Only the host decides who is caught (alone: this computer). The others count along, so that their picture shows the same.
const Cop_ := preload("res://game/cop.gd")
const REACH := 8.0              # metres between the middles of the two cars
const GRAB := 4.0               # seconds within reach until caught
const BOXED := 2.0              # so much faster for somebody who hardly moves
const SLIP := 1.3               # seconds given back in each second out of reach
const EARLY := 10.0             # nobody is caught before this
const FEAR := 60.0              # from here on the hunted one feels the hunter
const LOST := 700.0             # a hunter this far from everybody...
const LOST_T := 3.0             # ...for so long is brought back
const BEHIND := 90.0            # and stands this far behind the nearest one
const PUSH := 0.0016            # more engine for each metre the hunter is behind
const PUSH_MOST := 0.6         # at most so much more, for a hunter alone. A pack shares it, or nobody would ever get away
const BREATH := 0.035           # nitro a second for somebody with a hunter close behind
var race: Race
var far := {}                   # hunter -> seconds too far away
static var had := {}            # player -> the last round this one began as the hunter
static var round_ := 0

# who begins as the hunter: with friends the one who has waited longest, alone the computer first and then in turns
static func choose(list: Array, alone: bool) -> void:
	for q in list: q.erase("cop")
	if list.size() < 2: return
	round_ += 1
	if alone: list[0 if round_ % 2 == 0 else randi_range(1, list.size() - 1)]["cop"] = true; return
	var who := list.filter(func(q): return q.human); var least: int = who.map(func(q): return had.get(q.peer, 0)).min()
	var one: Dictionary = who.filter(func(q): return had.get(q.peer, 0) == least).pick_random(); one["cop"] = true; had[one.peer] = round_
func judge() -> bool: return race.net == null or race.net.host
func begin(r: Race) -> void:
	race = r
	for q in race.racers: if q.cop: q.first = true; _quiet(q)
func _quiet(r: Racer) -> void:   # the siren on our own roof must not drown everything
	var s := r.car.get_node_or_null("Siren") as AudioStreamPlayer3D
	if s and race.huds.has(r): s.volume_db = -20.0
func running() -> Array: return race.racers.filter(func(q): return not q.cop and not q.gone and q.time == 0)
func hunters() -> Array: return race.racers.filter(func(q): return q.cop and not q.gone)
func nearest(r: Racer, list: Array) -> Racer:
	var best: Racer = null; var bd := 1e9
	for q: Racer in list:
		var g := absf(q.s - r.s)
		if q != r and g < bd: bd = g; best = q
	return best
func over() -> bool:
	for q: Racer in race.racers: if not q.cop and not q.gone and q.time > 0 and q.time < 9000 and not q.sure: return false   # over the line, but the host has not said so yet
	var n := running().size(); return n == 0 or n == 1 and hunters().is_empty()
func rank(r: Racer) -> float:
	if r.gone or r.time >= 9000 and not r.cop: return 5e5
	if r.first: return 4e5
	if r.cop: return -r.caught_at
	return r.time - 1e6 if r.time > 0 else -5e5 - r.s
func _physics_process(d: float) -> void:
	if race.state != "go" or race.ending: return
	var prey := running(); var pack := hunters()
	for r: Racer in prey:
		_grab(r, pack, d)
		if r.local:
			var h := nearest(r, pack)
			if h and absf(h.s - r.s) < FEAR: r.car.nitro = minf(1.0, r.car.nitro + d * BREATH)
	for r: Racer in pack: if r.local: _drive(r, d)
	if pack.is_empty() and prey.size() > 1 and judge(): _tell(prey.pick_random(), null)   # the only hunter left the room
func _grab(r: Racer, pack: Array, d: float) -> void:
	var by: Racer = null; var bd := REACH
	for q: Racer in pack:
		var g := q.car.global_position.distance_to(r.car.global_position)
		if g < bd: bd = g; by = q
	r.shadowed = by != null
	if by == null or race.clock < EARLY or race.ghost.has(r): r.held = maxf(0.0, r.held - d * SLIP); return
	r.held += d * (BOXED if r.car.linear_velocity.length() < 3.0 else 1.0)
	if r.held < GRAB: return
	if judge(): _tell(r, by)
	else: r.held = GRAB - 0.01   # the word comes from the host
func _tell(r: Racer, by: Racer) -> void:
	var i := race.racers.find(r); var k := race.racers.find(by) if by else -1
	if race.net: race.net.tag(i, k, race.clock)
	tag(i, k, race.clock)
func tag(i: int, k: int, t: float) -> void:   # on every computer: this one is police from now on
	if i < 0 or i >= race.racers.size(): return
	var r := race.racers[i]; var by: Racer = race.racers[k] if k >= 0 and k < race.racers.size() else null
	if r.cop or r.gone or r.sure: return
	r.time = 0.0   # it may have crossed the line on its own computer a moment too late
	r.cop = true; r.caught = true; r.caught_at = t; r.held = 0.0; r.shadowed = false; r.empty(); Cop_.dress(r.car); _quiet(r)
	if by: by.catches += 1; r.caught_by = by.name
	if r.brain is Rival: r.brain.queue_free(); var b: Rival = Cop_.new(); b.race = race; b.r = r; b.skill = 0.97; r.brain = b; race.add_child(b)
	race.snd("beep", null)
	for h: Racer in race.huds:
		if h == r: race.say(h, "اتمسكت! بقيت شرطة، صيد الباقيين" if by else "الصياد خرج. إنت الصياد دلوقتي", Color(1, 0.4, 0.3), 4.0)
		elif h == by: race.say(h, "مسكت %s!" % r.name, Color(0.5, 1, 0.5), 3.0)
		else: race.say(h, "%s اتمسك وبقى شرطة" % r.name if by else "%s بقى الصياد" % r.name, Color(1, 0.8, 0.3), 3.0)
	if race.film:
		if by: race.film.mark(by, "hit", 9.0, "مسكة %s" % r.name)
	race._order(); race._check_over()
func push(gap: float) -> float: return 1.0 + clampf(gap * PUSH, 0.0, PUSH_MOST) / maxi(1, hunters().size())
func _drive(r: Racer, d: float) -> void:   # what a hunter gets so that the hunt stays close
	var q := nearest(r, running())
	if q == null: race.set_boost(r, 1.0); return
	var gap := q.s - r.s; far[r] = far.get(r, 0.0) + d if absf(gap) > LOST else 0.0
	if r.s >= race.FINISH or far[r] > LOST_T: back(r, q); return
	if r.brain is Rival: return   # the computer's own rule
	race.set_boost(r, push(gap))
	if gap > 40.0: r.car.nitro = minf(1.0, r.car.nitro + d * 0.05)
func back(r: Racer, q: Racer) -> void:   # behind the nearest one, not slower than the road there
	far[r] = 0.0; r.s = maxf(q.s - BEHIND, 25.0); race.reset(r)
	var c := r.car; c.put(c.global_transform, clampf(q.car.speed * 0.9, 9.0, 40.0)); race.say(r, "رجعت ورا %s" % q.name, Color(1, 0.85, 0.3), 2.5)
