class_name Radar extends Node3D
# Speed cameras. Faster than the limit past one: a flash, less nitro and a fine, unless a truck or bus hides the car.
var AT: Array[float] = []        # about one every 1.4 km of the race
const LIMIT := 120.0
var race: Race
var was := {}
var lamps: Array[OmniLight3D] = []
func _ready() -> void:
	var grey := Build.flat(Color(0.42, 0.44, 0.46), 0.5); var dark := Build.flat(Color(0.03, 0.03, 0.035), 0.25)
	var n_ := maxi(1, roundi((race.FINISH - race.START) / 1400.0)); for i in n_: AT.append(race.START + 845.0 + i * (race.FINISH - race.START - 1735.0) / maxf(1.0, n_ - 1))
	for i in AT.size(): AT[i] = Pit.clear(AT[i], 260.0)   # the same places in every kind of race
	for s in AT:
		var t: Transform3D = race.lane.frame(s, -9.1); var n := Node3D.new(); add_child(n); n.global_transform = t; Build.box(n, Vector3(0.16, 4.4, 0.16), Vector3(0, 2.2, 0), grey); Build.box(n, Vector3(0.62, 0.50, 0.80), Vector3(0, 4.5, 0), grey); Build.box(n, Vector3(0.22, 0.22, 0.04), Vector3(0.12, 4.52, 0.42), dark); Build.box(n, Vector3(0.14, 0.14, 0.04), Vector3(-0.17, 4.52, 0.42), dark)
		var l := OmniLight3D.new(); l.light_energy = 0.0; l.visible = false; l.omni_range = 26; l.position = Vector3(0.8, 4.4, 1.2); n.add_child(l); lamps.append(l)
		var b: Transform3D = race.lane.frame(s - 260.0, -9.1); var p := Node3D.new(); add_child(p); p.global_transform = b; Build.box(p, Vector3(0.10, 3.2, 0.10), Vector3(0, 1.6, 0), grey); Build.box(p, Vector3(1.5, 1.5, 0.05), Vector3(0, 3.6, 0), Build.flat(Color(0.012, 0.05, 0.30), 0.5))
		var w := Label3D.new(); w.text = "رادار\n120"; w.font = race.world.font; w.font_size = 96; w.pixel_size = 0.0055; w.outline_size = 0; w.position = Vector3(0, 3.6, 0.035); p.add_child(w)
func _physics_process(_d: float) -> void:
	for l in lamps:
		if l.visible: l.light_energy = maxf(0.0, l.light_energy - 1.6); l.visible = l.light_energy > 0.0   # a dark lamp still costs the card
	if race.state != "go": return
	for r: Racer in race.racers:
		var o: float = was.get(r, r.s); was[r] = r.s
		if r.time > 0 or r.cop: continue
		for i in AT.size():
			if o < AT[i] and r.s >= AT[i] and r.s - o < 12.0 and r.car.linear_velocity.length() * 3.6 > LIMIT + 5.0: _caught(r, i)
func hidden(r: Racer) -> bool:   # something tall right beside, on the camera's side, or close behind it
	for n in race.traffic.cars:
		if n.live and n.size.y > 2.2 and n.stream == 0 and absf(n.s - r.s) < n.size.z * 0.5 + 4.0 and n.global_position.distance_squared_to(r.car.global_position) < 400.0:
			var o: float = race.lane.find(n.global_position, n.s).y
			if o < r.off and r.off - o < 7.5: return true
	return false
func _caught(r: Racer, i: int) -> void:
	if hidden(r):
		if r.human and r.local: race.say(r, "النقل غطّى عليك من الرادار", Color(0.5, 1, 0.6))
		return
	lamps[i].light_energy = 14.0; lamps[i].visible = true
	if not r.local: return
	r.car.nitro = maxf(0.0, r.car.nitro - 0.35); r.fines += 1
	if r.human: race.say(r, "الرادار صوّرك  %d كم/س" % int(r.car.linear_velocity.length() * 3.6), Color(1, 0.4, 0.3), 2.2); race.snd("beep", r)
	if race.huds.has(r): race.huds[r].flash = 1.0
