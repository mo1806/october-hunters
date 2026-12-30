class_name Rival extends Node
# Computer driver: picks the freest lane, follows it, brakes in time, uses its tools.
var race: Node
var r: Racer
var skill := 0.95
var goal := 0.0                 # wanted offset
var tick := 0
var free := 200.0               # metres of clear road in front
var lead_v := 60.0
var throw_wait := 4.0
var mood := 0.0
var back_t := 0.0
var slide := 0.0                # sideways speed along the road, for a clean end to a lane change
var was_off := 0.0
func _ready() -> void: goal = r.off; was_off = r.off; tick = randi() % 6
func _physics_process(d: float) -> void:
	var c := r.car; tick += 1
	if race.state != "go": c.throttle = 0.0; c.brake = 0.0; c.handbrake = true; return
	slide = lerpf(slide, clampf((r.off - was_off) / d, -12, 12), 0.35); was_off = r.off; c.handbrake = false; var L: Lane = race.lane; var v := maxf(c.speed, 0.0)
	var site: Dictionary = race.pit.ahead(r.s, 330.0) if race.pit and r.time == 0 and not r.cop and (r.car.health < 0.6 or race.pit.inside(r) and absf(r.off) > 8.0) else {}
	pit = site.size() > 0; var way: bool = pit and r.s > site.s - Pit.ends(site) - 12.0 and (absf(r.off - Pit.path(site, r.s)) < 4.6)   # really in it, not beside it
	if way: _queue()
	elif tick % 6 == 0 and not r.fx.has("blind"): _look(v)   # covered glass: holds the last line, sees nothing new
	if back_t > 0:   # nose against something: reverse out of it
		back_t -= d; c.throttle = 0.0; c.brake = 1.0; c.steer = -signf(goal - r.off) * -0.8; c.nitro_on = false; return
	var ahead := maxf(9.0, v * 0.50 + 3.0); var t := L.at(minf(r.s + ahead, L.length - 1), clampf(goal - slide * 0.30, -6.3, 6.3) if not way else Pit.path(site, r.s + ahead)); var l := c.to_local(t); var ang := atan2(l.x, -l.z)
	var want := atan2(2.0 * 2.6 * sin(ang), maxf(Vector2(l.x, l.z).length(), 4.0)); var damp := c.angular_velocity.y * 0.045
	c.steer = clampf((want * 1.15 + damp) / c.max_steer(), -1.0, 1.0)
	var top := 90.0
	for a in [0.0, 15.0, 30.0, 50.0, 75.0, 105.0, 140.0]:
		var k := absf(L.bend(minf(r.s + a, L.length - 60), 30.0))
		if k > 0.0004: top = minf(top, sqrt(c.spec.mu * c.grip * 0.62 * 9.81 / k + 2.0 * 5.0 * maxf(0.0, a - 20.0)) * skill)
	top *= 1.0 - mood * 0.12
	if pit and r.s < site.s + Pit.ends(site) - 30.0: top = minf(top, sqrt(23.0 * 23.0 + 8.0 * maxf(0.0, site.s - Pit.ends(site) + 10.0 - r.s)))   # slow enough before the bend
	if r.fx.has("blind"): top = minf(top, 18.0)
	var gap := maxf(0.5, free - 4.0 - v * 0.10); var close := v - lead_v; var need := close * close / (2.0 * gap) if close > 0 else 0.0
	if v > top + 1.5 or need > 4.0 or (free < 9.0 and close > -1.0): c.throttle = 0.0; c.brake = clampf(maxf((v - top) * 0.18, need / 9.0), 0.15, 1.0) if v > 4 else 0.0
	elif need > 2.4: c.throttle = 0.0; c.brake = 0.0
	else: c.throttle = clampf((top - v) * 0.5, 0.0, 1.0) * (1.0 if v > 8 else 0.9); c.brake = 0.0
	if r.time > 0: c.throttle = 0.0; c.brake = 0.4 if v > 8 else 0.0; c.handbrake = v < 8
	var me: Racer = race.first_human(); var gapm := me.s - r.s if me else 0.0
	race.set_boost(r, clampf(1.0 + gapm * 0.0009, 0.88, 1.16))
	c.nitro_on = c.nitro > (0.05 if c.nitro_on else 0.45) and free > 80 and absf(c.steer) < 0.3 and v > 15 and r.time == 0
	if absf(c.speed) < 1.2 and race.clock > 4 and r.time == 0:
		r.stuck += d
		if r.stuck > 1.6 and fmod(r.stuck, 3.2) < d: back_t = 1.3
		if r.stuck > 5.0: race.reset(r)
	elif c.speed > 4: r.stuck = 0.0
	throw_wait -= d
	if throw_wait < 0 and r.item != "": throw_wait = randf_range(1.2, 3.0); race.items.bot(r)
var pit := false                # on the way to be mended
func _queue() -> void:   # in the station only the cars on the same way count
	free = 200.0; lead_v = 60.0; goal = race.lane.lane_off(0)
	for o: Racer in race.racers:
		if o != r and o.s > r.s and absf(o.off - r.off - (o.s - r.s) * slide / maxf(6.0, r.car.speed)) < 2.6 and o.s - r.s - 4.6 < free: free = maxf(0.3, o.s - r.s - 4.6); lead_v = maxf(0.0, o.car.speed)
	for n in race.traffic.cars:
		if n.live and (n.loose or n.stream == 0) and n.global_position.distance_to(r.car.global_position) < free + 6.0:
			var l: Vector3 = r.car.to_local(n.global_position)
			if l.z < 0 and absf(l.x) < 2.0 and -l.z - 5.0 < free: free = maxf(0.3, -l.z - 5.0); lead_v = n.v
func ignore(_o: Racer) -> bool: return false
func _look(v: float) -> void:
	var tr: Traffic = race.traffic; var best := -1e9; var pick := goal; var far := 60.0 + v * 3.2; var obs := []
	var lane: Lane = race.lane
	var forward := lane.dir(r.s)
	var origin := r.car.global_position
	for n in tr.cars:
		if not n.live: continue
		if n.loose or n.stream == 0:
			var to := n.global_position - origin; var a := to.dot(forward)
			if a > -9.0 and a < far: obs.append([a - n.size.z * 0.5 - 2.2, race.lane.find(n.global_position, r.s + a).y if n.loose else n.off, 0.0 if n.loose else n.v, n.size.x, race.lane.lane_off(n.lane) if not n.loose else 99.0])
	for o: Racer in race.racers:
		if o != r and not o.gone and not ignore(o) and o.s > r.s - 7 and o.s < r.s + far: obs.append([o.s - r.s - 4.6, o.off, maxf(0, o.car.speed), 1.9, 99.0])
	for h in race.items.slicks:
		var a: float = h.s - r.s
		if a > 0 and a < 60 and h.by != r and randf() < skill * 0.8: obs.append([a, h.off, v * 0.5, h.r * 1.4, 99.0])
	mood = clampf(mood + randf_range(-0.12, 0.12), 0.0, 1.0)
	for i in 4:
		var off: float = race.lane.lane_off(i); var clear := far; var lv := 70.0; var beside := false
		for o in obs:
			if absf(o[1] - off) < (o[3] + r.car.size.x) * 0.5 + 0.35 or absf(o[4] - off) < 1.0:
				if o[0] < 1.5: beside = absf(goal - off) > 1.0 and o[0] > -8.5
				elif o[0] < clear: clear = o[0]; lv = o[2]
		var t := clear / maxf(1.0, v - lv) if v > lv else 9.0; var sc := minf(t, 9.0) * 10.0 + minf(clear, 200.0) * 0.16 - absf(off - r.off) * 1.6 - (400.0 if beside else 0.0)
		if absf(off - goal) < 0.5: sc += 6.0
		if r.item == "" and race.items.near_box(r.s, off): sc += 14.0
		if pit: sc -= 140.0 * i
		if sc > best: best = sc; pick = off
	goal = pick; free = far; lead_v = 70.0
	for o in obs:   # what will really be in front of the bumper by the time we get there
		if o[0] < -1.0 or o[0] >= free: continue
		var t: float = o[0] / maxf(2.0, v - o[2]); var side := r.off + (goal - r.off) * minf(1.0, t / 1.1 + 0.12)
		if absf(o[1] - side) < (o[3] + r.car.size.x) * 0.5 + 0.30: free = maxf(0.3, o[0]); lead_v = o[2]
