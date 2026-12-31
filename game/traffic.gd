class_name Traffic extends Node3D
# Keeps a moving crowd of ordinary cars around the human players, on four carriageways.
signal passed(car: Car, npc: Npc, gap: float, fast: float)   # overtaken with this much air in between
signal knocked(npc: Npc)
var streams: Array[Lane] = []   # 0 the race road, 1 the other direction, 2 service road with us, 3 service road against us
var share := [0.62, 0.22, 0.09, 0.07]
var cars: Array[Npc] = []
var humans: Array[Car] = []     # traffic lives around these
var racers: Array[Car] = []     # traffic sees all of these
var place := {}                 # racer -> [s, off] on stream 0
var tick := 0
var wrecks: Array[Npc] = []
var moves := 0                   # lane changes so far
var remote := false
var simplify_distant := false
var fill := 1.0                 # density setting
var rng := RandomNumberGenerator.new()
var boxes: Array[Rect2] = []    # where each stream lies, to pass over those far away
func _box(L: Lane) -> Rect2:
	var b := Rect2(L.p[0], Vector2.ZERO)
	for q in L.p: b = b.expand(q)
	return b.grow(100.0)

# Several players: everybody has a crowd of the same size around them. Cars near two players count for both, so side by side it
# is one crowd, and far apart nobody takes the cars of the other.
const GROUP := 0.8              # of the chosen crowd around each one: the players themselves need room too
const MOST := 240               # the network counts cars in one byte
var each := 0                   # cars around one player, 0 = one player only, who has them all
var round_ := {}                # player -> cars around now
func crowd(count: int, players: int) -> void:
	each = roundi(count * GROUP) if players > 1 else 0
	amount(mini(MOST, roundi(count * minf(players * GROUP, 2.0 if few else 3.0))) if players > 1 else count)
# Position along the road changes only when place is updated.
var headings := {}
func _heading(h: Car) -> Vector3:
	var at: float = place[h][0] if place.has(h) else 130.0
	if not headings.has(h) or headings[h][0] != at:
		headings[h] = [at, streams[0].dir(clampf(at, 0, streams[0].length))]
	return headings[h][1]
func _by(p: Vector3, h: Car, back := 110.0, front := 780.0) -> bool:
	var to := p - h.global_position
	if to.length_squared() > (front + 200.0) * (front + 200.0): return false   # the road bends: far away to the side is not beside
	var a := to.dot(_heading(h)); return a > -back and a < front
func _count() -> void:
	round_.clear()
	for h in humans: round_[h] = 0
	for n in cars:
		if n.live: for h in humans: if _by(n.global_position, h): round_[h] += 1
func _shows(p: Vector3) -> bool:   # would somebody see it appear? Behind a player it may be a little closer
	for h in humans:
		var d := h.global_position.distance_to(p)
		if d < (CLEAR if _by(p, h, 0.0, 1e6) else BEHIND): return true
	return false
const BEHIND := 320.0
func setup(world: Node3D, count: int, seed_: int, players := 1) -> void:
	rng.seed = seed_; var o: Vector2 = world.shift; streams.append(world.lane())
	for q: Dictionary in world.road().streams: streams.append(Lane.make(q.p.map(func(x): return Vector2(x[0], x[1]) - o), int(q.lanes), q.y, q.h if q.h.size() else null))
	share = [0.62, 0.22]
	for i in streams.size() - 2: share.append(0.16)
	for L in streams: boxes.append(_box(L))
	bag.clear()
	for k in _kinds():
		for i in Garage.TRAFFIC[k].w: bag.append(k)
	crowd(count, players)
var bag := []
static var reach := 1.0          # less on a slow processor, see ui/steady.gd
var few := false                # 3 GB phones: the most common cars and one lorry. Whoever hosts decides, so that everybody sees the same cars
func _kinds() -> Array:
	var a := Garage.TRAFFIC.keys()
	if not few: return a
	var o := a.filter(func(k): return Garage.TRAFFIC[k].w >= 4); o.sort_custom(func(p, q): return Garage.TRAFFIC[p].w > Garage.TRAFFIC[q].w); return o.slice(0, 11) + ["dump"]
func amount(count: int) -> void:   # also in the middle of a race, when the player asks for more or fewer
	while cars.size() > count: var n: Npc = cars.pop_back(); n.rest(); reserved.erase(n); wrecks.erase(n); n.queue_free()
	by.clear(); var step := 7
	while bag.size() % step == 0: step += 4 if step == 7 else 2   # a step that divides the bag would only ever reach a few kinds
	for i in range(cars.size(), count):
		var k: String = bag[(i * step) % bag.size()]; var ps: Array = Garage.TRAFFIC[k].paints; var n := Npc.new(); add_child(n); n.setup(k, ps[i % ps.size()], i); cars.append(n)
		if begun: n.rest()
	Npc.looks.clear() # Live cars retain their own overrides.
	Npc.opened.clear()
	Npc.hulls.clear()
# Single-player only: nobody drives on the other side (asked for on 31 December 2026,
# dev/other_side.gd has what it saves). Reserve the other slots so they cannot crowd the race lanes.
var sparse_opposite := false
var opposite_count := 0
var one_in := 0                  # how many of the other side drive: 0 none, 10 every tenth, on its service road too
var reserved := {} # parked NPC -> last simulated tick

func _still_passing(n: Npc) -> bool:
	if not reserved.has(n): return false
	var elapsed: int = tick - reserved[n]
	n.s += n.v * elapsed / float(Engine.physics_ticks_per_second)
	reserved[n] = tick
	if n.s < n.path.length - 12 and not humans.is_empty():
		var h := humans[0]
		var along := (n.path.at(n.s, n.off) - h.global_position).dot(_heading(h))
		if along > -110.0 and along < 780.0: return true
	reserved.erase(n)
	return false

var begun := false
func begin() -> void:
	begun = true
	reserved.clear()
	opposite_count = 0
	for n in cars: n.rest()
	_count()
	spawn_at.clear()
	spawn_rows.clear()
	for n in cars: _enter(n, true)
func _sees(p: Vector3) -> float:
	var d := 1e9
	for h in humans: d = minf(d, h.global_position.distance_to(p))
	return d
# Each batch can retry several placements for the same driver. Only the
# projection depends on the road, not on the random slot or its occupants.
var spawn_at := {}
# Build only when a spawn is attempted. The thinking pass has already
# applied lane changes. Positions and live flags can still change as cars drive.
var spawn_rows := {}
func _spawn_row(stream: int, lane: int) -> Array:
	if spawn_rows.is_empty():
		for o in cars:
			if o.live or reserved.has(o): spawn_rows.get_or_add(Vector2i(o.stream, o.lane), []).append(o)
	return spawn_rows.get_or_add(Vector2i(stream, lane), [])

func _roads(h: Car) -> Dictionary:
	if not spawn_at.has(h):
		var pos := h.global_position
		var flat := Vector2(pos.x, pos.z)
		var pick: Array[int] = []
		var total := 0.0
		for k in streams.size():
			if boxes[k].has_point(flat):
				pick.append(k)
				total += share[k]
		spawn_at[h] = {"pick": pick, "total": total, "projected": {}}
	return spawn_at[h]

const CLEAR := 440.0             # a new car never appears closer to any player than this
func _enter(n: Npc, first := false) -> void:
	if humans.is_empty(): return
	var short: Array[Car] = []
	if each == 0: short = humans
	else:   # whoever has the emptiest road comes first
		short.assign(humans.filter(func(h): return round_.get(h, 0) < each))
		if short.is_empty(): return
		short.sort_custom(func(a, b): return round_.get(a, 0) < round_.get(b, 0))
	for go in 6:
		var h: Car = short[go / 2 % short.size()] if each > 0 else short[rng.randi() % short.size()]
		var roads := _roads(h)
		var pick: Array[int] = roads.pick
		var sum: float = roads.total
		if pick.is_empty(): continue
		var x := rng.randf() * sum; var i := 0
		while i < pick.size() - 1 and x > share[pick[i]]: x -= share[pick[i]]; i += 1
		var k := pick[i]; var L := streams[k]
		var projected: Dictionary = roads.projected
		if not projected.has(k):
			var pos := Vector2(place[h][0], place[h][1]) if k == 0 and place.has(h) else L.find(h.global_position)
			projected[k] = [pos, L.dir(clampf(pos.x, 0, L.length)).dot(_heading(h)) > 0]
		var here: Vector2 = projected[k][0]
		var with: bool = projected[k][1]
		if here.y > 90 or here.y < -90: continue
		var far := rng.randf_range(65, 640) if first else rng.randf_range(500, 740); var s := here.x + (far if with else -far)
		if first and not with and rng.randf() < 0.3: s = here.x - far * 0.4
		if s < 6 or s > L.length - 30: continue
		if not first and (_shows(L.at(s)) if each > 0 else _sees(L.at(s)) < CLEAR): continue   # far ahead of one player may be right in front of another
		var l := rng.randi() % L.lanes
		if n.size.y > 2.3 or n.kind == "hiace" and rng.randf() < 0.6: l = rng.randi() % mini(2, L.lanes)
		var ok := true
		var row := _spawn_row(k, l)
		for o: Npc in row:
			if (o.live or reserved.has(o)) and absf(o.s - s) < 16.0 + o.size.z: ok = false; break
		if ok:
			n.enter(L, k, l, s)
			if sparse_opposite and not with and humans.size() == 1 and not remote:
				if one_in == 0 or opposite_count % one_in != 0:
					n.rest()
					reserved[n] = tick
				opposite_count += 1
			row.append(n)
			if each > 0: for q in humans: if _by(n.global_position, q): round_[q] = round_.get(q, 0) + 1
			return

func _by_distance(a: Npc, b: Npc) -> bool: return a.s < b.s
var racer_positions := PackedVector3Array()
var by := []                    # per stream, sorted by place
func _physics_process(_d: float) -> void:
	tick += 1; var d := 2.0 / Engine.physics_ticks_per_second
	if tick % 2 == 0:
		for r in racers:
			if not is_instance_valid(r): continue
			var f := streams[0].find(r.global_position, place[r][0] if place.has(r) else -1.0); place[r] = [f.x, f.y]
	# All distance checks in a physics tick see the same racer transforms.
	racer_positions.clear()
	for r in racers:
		if is_instance_valid(r): racer_positions.append(r.global_position)
	if remote:
		_follow(d, tick % 2)
		return
	spawn_at.clear()
	spawn_rows.clear()
	if each > 0 and tick % 12 == 0: _count()
	var half := tick % 2   # one half of the cars at each step
	if half == 0:
		while by.size() < streams.size(): by.append([])
		for row: Array in by: row.clear()
		wrecks.clear()
		for n in cars:
			if n.loose: wrecks.append(n)
			if n.live and not n.loose: by[n.stream].append(n)
		for row: Array in by: row.sort_custom(_by_distance)
	for row: Array in by:
		for i in row.size():
			var n: Npc = row[i]
			if n.index % 2 != half or not n.live or n.loose: continue
			if tick / 2 % 2 == n.index / 2 % 2:
				n.away = _away(n)
				if simplify_distant or n.lane_only:
					n.set_lane_only(simplify_distant and n.away and _clear_of_action(n))
			elif n.away: continue
			_think(n, row, i, d * 2.0 if n.away else d)
	for i in range(half, cars.size(), 2):
		var n: Npc = cars[i]
		if n.away and n.live and not n.loose:   # nobody is near: half as often
			if tick / 2 % 2 != n.index / 2 % 2: continue
			n.drive(d * 2.0)
			if n.s > n.path.length - 12 or n.s < 2: n.rest()
			elif tick / 4 % 4 == n.index / 4 % 4 and _gone(n): n.rest()
			continue
		if not n.live:
			if tick / 2 % 6 == n.index / 2 % 6 and not _still_passing(n): _enter(n)
			continue
		if n.loose:
			n.loose_t += d
			if n.global_position.y < -6 or (n.loose_t > 5.0 and _sees(n.global_position) > 130.0) or n.loose_t > 45.0 and _sees(n.global_position) > 60.0: n.rest()
			elif n.loose_t > 0.4 and n.global_basis.y.y > 0.8: n.linear_velocity *= 0.992
			continue
		n.drive(d); _watch(n)
		var L := n.path
		if n.s > L.length - 12 or n.s < 2: n.rest(); continue
		if n.index / 2 % 8 == (tick / 2) % 8:
			if _gone(n): n.rest()

func _gone(n: Npc) -> bool:
	if each > 0:
		for h in humans: if _by(n.global_position, h): return false
		return true
	for h in humans:
		var to := n.global_position - h.global_position; var a := to.dot(_heading(h))
		if a > -110 and a < 780: return false
	return true
func _clear_of_action(n: Npc) -> bool:
	# Hysteresis keeps a car from switching back and forth near the boundary.
	var limit := 240.0 * 240.0 if n.lane_only else 300.0 * 300.0
	var here := n.global_position
	for pos in racer_positions:
		if pos.distance_squared_to(here) < limit: return false
	for pos in Npc.eyes:
		if pos.distance_squared_to(here) < limit: return false
	for wreck in wrecks:
		if wreck.live and wreck.global_position.distance_squared_to(here) < 10000.0: return false
	return not racer_positions.is_empty()

func _away(n: Npc) -> bool:
	var here := n.global_position
	var limit := 48000.0 * reach
	for pos in racer_positions:
		if pos.distance_squared_to(here) < limit: return false
	return true
const UNKNOWN := [0, 99]
func _think(n: Npc, row: Array, i: int, d: float) -> void:
	var gap := 200.0; var lv := n.v
	for j in range(i + 1, mini(i + 14, row.size())):
		var o: Npc = row[j]
		if o.s - n.s > 130: break
		if o.lane == n.lane or absf(o.off - n.off) < 1.9: gap = o.s - n.s - (o.size.z + n.size.z) * 0.5; lv = o.v; break
	if n.stream == 0:   # racers and wrecks are obstacles too
		for r in racers:
			var q: Array = place.get(r, UNKNOWN); var g: float = q[0] - n.s
			if g <= 0 or g - 5 >= gap: continue
			var wide := 1.8
			if Npc.mild: var x := absf(r.global_basis.z.dot(n.global_basis.x)); wide = maxf(1.8, (r.size.z * x + r.size.x * sqrt(maxf(0.0, 1.0 - x * x)) + n.size.x) * 0.5 + 0.1)   # it cannot be pushed aside, so it brakes for a car that stands across
			if absf(q[1] - n.off) < wide: gap = maxf(0.1, g - 5); lv = maxf(0.0, r.speed if wide < 2.4 else -r.linear_velocity.dot(n.global_basis.z))
		for o in wrecks:
			if o.loose:
				var to := o.global_position - n.global_position; var g := to.dot(n.ahead())
				if g > 0 and g - 4 < gap and absf(to.dot(n.global_basis.x)) < 2.2: gap = maxf(0.1, g - 4.5); lv = 0.0
	var v0 := n.pace()
	n.stop_in -= d
	if n.stop_in < 0.0:   # the microbus sees a passenger
		n.stop_for += d
		n.acc = -5.8 if n.v > .3 else 0.
		if n.v<=.3:
			n.v=0.
			if not n.unloading:
				n.unloading=true
				n.stop_for=.01
				if _sees(n.global_position)<135: _passengers(n)
			if n.stop_for>3.9:
				n.stop_for=0.
				n.unloading=false
				n.stop_in=rng.randf_range(15,50)
		return
	var star := 2.2 + maxf(0.0, n.v * 1.05 + n.v * (n.v - lv) / (2.0 * sqrt(1.7 * 2.6)))
	n.acc = clampf(1.7 * (maxf(1.0 - pow(n.v / v0, 4), -2.6) - pow(star / maxf(gap, 0.3), 2)), -8.5, 1.7)
	if n.move_t < 1.0: return
	if n.blink != 0:   # has been signalling: goes once the time is up and the lane is still free
		n.blink_t -= d
		if n.blink_t <= 0.0:
			var l: int = clampi(n.lane + n.blink, 0, n.path.lanes - 1)
			if l != n.lane and _free(n, l, row): n.from_off = n.off; n.lane = l; n.move_t = 0.0; moves += 1
			elif n.blink_t < -3.0: n.blink = 0
	elif n.s > 40 and (n.index + tick / 2) % 30 == 0 and gap < 30.0 and lv < v0 * 0.6 and rng.randf() < 0.22:   # stays in its lane unless the one in front crawls
		for side in ([1, -1] if rng.randf() < 0.7 else [-1, 1]):
			var l: int = n.lane + side
			if l < 0 or l >= n.path.lanes or (n.size.y > 2.3 and l > 1): continue
			if _free(n, l, row): n.signal_to(side); break
func _free(n: Npc, l: int, row: Array) -> bool:
	var o0 := n.path.lane_off(l)
	for o: Npc in row:
		if o == n or (o.lane != l and absf(o.off - o0) > 1.9): continue
		var g := o.s - n.s
		if g > -(9.0 + maxf(0.0, (o.v - n.v)) * 2.5 + o.size.z * 0.5) and g < 12.0 + maxf(0.0, n.v - o.v) * 3.0 + o.size.z * 0.5: return false
	if n.stream == 0:
		for r in racers:   # looks in the mirror, though not very far
			var q: Array = place.get(r, UNKNOWN); var g: float = q[0] - n.s
			if absf(q[1] - o0) < 2.0 and g > -14.0 - maxf(0.0, r.speed - n.v) * 0.7 and g < 12: return false
	return true
func _watch(n: Npc) -> void:
	for r in humans:
		if n.stream == 0 and place.has(r) and absf(place[r][0] - n.s) > 75.0: n.was.erase(r); continue
		var to := r.global_position - n.global_position; var a := to.dot(n.ahead())
		if absf(a) > 60: n.was.erase(r); continue
		var b: float = n.was.get(r, a); n.was[r] = a
		if b < 0.0 and a >= 0.0:
			var gap := absf(to.dot(n.global_basis.x)) - (n.size.x + r.size.x) * 0.5; var fast := r.speed - n.v
			if gap < 2.4 and gap > -0.4 and fast > 4.0: passed.emit(r, n, gap, fast)

func hit(car: Car, n: Npc, dv: Vector3, at: Vector3) -> void:   # `dv` = what the racer's own speed changed by
	n.knock((-dv * car.mass / n.info.mass).limit_length(22.0), at); knocked.emit(n)

# ---------- network: the host sends, the others follow ----------
func parts(eye: Car = null) -> int: return maxi(2, ceili(cars.size() / 43.0)) if eye == null else maxi(2, ceili((round_.get(eye, cars.size()) * 1.3 * 27.0 + cars.size() * 2.0) / 1255.0))   # 2 bytes for every car, 27 more for one that is there
func pack(part: int, eye: Car = null) -> PackedByteArray:   # a share of the cars each time, so that a message stays about 1 KB. `eye`: only what is around this player, the rest counts as not there
	var of := parts(eye)
	var b := StreamPeerBuffer.new()
	if part < 0 or part >= of: return PackedByteArray()
	for i in range(part, cars.size(), of):
		var n := cars[i]
		var here := n.live and (eye == null or _by(n.global_position, eye, 260.0, 930.0)); b.put_u8(n.index); b.put_u8((1 if here else 0) | (2 if n.loose else 0) | (4 if n.red.visible else 0) | (8 if n.blink < 0 else 16 if n.blink > 0 else 0))
		if not here: continue
		var p := n.global_position; b.put_u8(n.stream << 3 | n.lane); b.put_u16(clampi(int(n.s * 2.0), 0, 65535)); b.put_float(p.x); b.put_half(p.y); b.put_float(p.z); var q := n.global_basis.get_rotation_quaternion(); var v := n.linear_velocity
		b.put_half(q.x); b.put_half(q.y); b.put_half(q.z); b.put_half(q.w)
		b.put_half(v.x); b.put_half(v.y); b.put_half(v.z)
	return b.data_array
# Cars can bunch into a single part when players pass each other. Split only
# oversized parts, at complete records, without delaying any car until the next tick.
const MAX_PAYLOAD := 1255
static func packets(data: PackedByteArray) -> Array[PackedByteArray]:
	var result: Array[PackedByteArray] = []
	var start := 0
	var offset := 0
	while data.size() - start > MAX_PAYLOAD:
		var size := 29 if data[offset + 1] & 1 else 2
		if offset + size - start > MAX_PAYLOAD:
			result.append(data.slice(start, offset))
			start = offset
		offset += size
	if not data.is_empty(): result.append(data if start == 0 else data.slice(start))
	return result

func unpack(a: PackedByteArray, late := 0.05) -> void:   # late = age of the news in seconds
	var b := StreamPeerBuffer.new(); b.data_array = a
	while b.get_available_bytes() >= 2:
		var i := b.get_u8()
		if i >= cars.size(): return
		var n := cars[i]; var f := b.get_u8()
		if f & 1 == 0:
			if n.live: n.rest()
			continue
		var way := b.get_u8(); var st := mini(way >> 3, streams.size() - 1); var ln := mini(way & 7, streams[st].lanes - 1); var s := b.get_u16() * 0.5 + 0.25; var p := Vector3(b.get_float(), b.get_half(), b.get_float()); var q := Quaternion(b.get_half(), b.get_half(), b.get_half(), b.get_half()).normalized(); var v := Vector3(b.get_half(), b.get_half(), b.get_half())
		var fresh := not n.live or n.global_position.distance_squared_to(p) > 8100.0   # that far away it is another car under the same number: no dents, no smoke
		if fresh: n.rest(); n.enter(streams[st], st, ln, s); n.global_transform = Transform3D(Basis(q), p); n.reset_physics_interpolation()
		var L := streams[st]; var at := L.find(p, s); n.path = L; n.stream = st; n.lane = ln; n.s = at.x; n.off = at.y; n.v = v.length()   # near misses, speed cameras and horns ask for these
		var turn := (L.frame(at.x).basis.inverse() * Basis(q)).get_rotation_quaternion()   # how it stands in its lane
		n.net = [turn, p + v * late, q, v, f & 2 != 0, f & 4 != 0, 0.0]; n.blink = -1 if f & 8 else 1 if f & 16 else 0
		if not n.net[4]: _along(n, late)
func _along(n: Npc, d: float) -> void:   # it keeps to its lane between two messages, also in a bend and up and down the bridge
	n.s = minf(n.s + n.v * d, n.path.length - 1.0); n.net[6] += d
	if n.net[6] < 0.6: n.off -= ((n.net[0] as Quaternion) * Vector3.FORWARD).x * n.v * d   # changing lanes
	var t := n.path.frame(n.s, n.off); n.net[1] = t.origin; n.net[2] = t.basis.get_rotation_quaternion() * n.net[0]
func _follow(step: float, half: int) -> void:   # one half of the cars at each step, those far from everybody half as often
	for i in range(half, cars.size(), 2):
		var n: Npc = cars[i]; var d := step
		if not n.live or n.net.is_empty(): continue
		if tick / 2 % 8 == i / 2 % 8: n.away = _away(n)
		if n.away:
			if tick / 2 % 2 != i / 2 % 2: continue
			d *= 2.0
		n.net_hold -= d
		if n.net_hold > 0: continue
		var q: Array = n.net; n.red.visible = q[5]
		if q[4] != n.loose: n.loose = q[4]; n._rail(not n.loose)
		if n.loose: q[1] += q[3] * d; n.v = q[3].length(); n.s += n.v * d
		else:
			_along(n, d); var up := absf(q[1].y - n.path.y) > 0.004 or absf(n.global_position.y - n.path.y) > 0.004 or n.global_basis.y.y < 0.9999
			if up != n.hilly: n._hill(up)
		var go: Vector3 = q[3] if n.loose else (q[2] as Quaternion) * Vector3.FORWARD * n.v; var gap: Vector3 = q[1] - n.global_position; var miss := gap.length()
		if miss > 30.0 or miss > 10.0 and _sees(n.global_position) > 150.0: n.global_transform = Transform3D(Basis(q[2]), q[1]); n.reset_physics_interpolation(); gap = Vector3.ZERO
		n.linear_velocity = go + (gap * 7.0).limit_length(14.0)   # after a hole in the line it slides back into place instead of jumping
		var e := ((q[2] as Quaternion) * n.global_basis.get_rotation_quaternion().inverse()).normalized()
		if e.w < 0: e = -e
		n.angular_velocity = Vector3(e.x, e.y, e.z) * 2.0 * 7.0
		_watch(n)

func _passengers(n:Npc):
	for j in 2:
		var guest=Person.make(Person.LOOKS[(n.index+j)%5],false)
		guest.stands=true
		guest.walking=true
		guest.stance=0
		add_child(guest)
		guest.global_transform=n.global_transform*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(n.size.x*.44,.19,.1))
		guest.hide()
		var path=create_tween().bind_node(guest)
		path.tween_interval(.18+.83*j)
		path.tween_callback(guest.show)
		path.tween_property(guest,"global_position",n.to_global(Vector3(n.size.x*.5+.49,.02,.1)),.41)
		path.tween_property(guest,"global_position",n.to_global(Vector3(2.13,.02,.59-1.06*j)),.82)
		path.tween_property(guest,"rotation:y",n.rotation.y+(PI if j else 0),.29)
		path.tween_property(guest,"global_position",n.to_global(Vector3(2.13,.02,6.-12.*j)),4.3)
		path.tween_callback(func(): guest.walking=false)
		path.tween_interval(4.)
		path.tween_callback(guest.queue_free)
