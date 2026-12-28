class_name Fare extends Node3D
# The microbus: pick people up at the stops, take them where they want to go in time. Hits cost money, clean passes bring tips.
const GAP := 430.0              # metres between stops
const SEATS := 14
const ZONE := 11.0              # half the length of the painted bay
var race: Race
var r: Racer
var stops: Array = []           # {s, name, wait: [{to, who}], people: [Person], node, done}
var riders: Array = []          # {to, left, pay, calm}
var money := 0
var tips := 0
var lost := 0                   # what the hits and the delays took
var carried := 0
var missed := 0
var at := 0                     # the next stop
var park := 0.0                 # seconds standing in the bay
var tick := 0.0
var rng := RandomNumberGenerator.new()
var open := false
static func list(world: Node3D) -> Array:   # the stops along the road, named after what stands beside them
	var a := []; var names := Places.names(); var s := Race.START + 260.0; var used := {}
	while s < Race.FINISH - 220.0:
		var best := ""; var bd := 170.0
		for q in names:
			var g: float = absf(q[0] - s) + (40.0 if q[1] > 0 else 0.0)
			if g < bd and not used.has(q[2]): bd = g; best = q[2]
		if best == "": best = "الكيلو %d" % int(s / 1000.0 + 1)
		used[best] = true; a.append({"s": s, "name": best, "wait": [], "people": [], "done": false}); s += GAP
	a.append({"s": Race.FINISH, "name": "هايبر وان", "wait": [], "people": [], "done": false}); return a
func begin(race_: Race, r_: Racer) -> void:
	race = race_; r = r_; rng.seed = race.cfg.get("seed", 1) + 5; stops = list(race.world)
	for i in stops.size() - 1:
		var look := rng.randi() % 5
		for k in rng.randi_range(1, 4): stops[i].wait.append({"to": mini(stops.size() - 1, i + rng.randi_range(2, 5)), "who": Person.LOOKS[(look + k) % 5]})
		_bay(stops[i])
	r.car.crashed.connect(_hit); race.traffic.passed.connect(_passed); _call_people()
func _bay(q: Dictionary) -> void:   # yellow marks on the asphalt, a sign with the name
	var n := Node3D.new(); add_child(n); n.global_transform = race.lane.frame(q.s, 0.0); n.position.y = 0.0; q.node = n; var yellow := Build.flat(Color(0.75, 0.46, 0.02), 0.8); var X := 5.55   # to the right is +x
	for b in [[Vector3(X - 1.75, 0.115, 0), Vector2(0.14, ZONE * 2)], [Vector3(X + 1.85, 0.115, 0), Vector2(0.14, ZONE * 2)], [Vector3(X, 0.115, ZONE), Vector2(3.7, 0.14)], [Vector3(X, 0.115, -ZONE), Vector2(3.7, 0.14)]]:
		var p := PlaneMesh.new(); p.size = b[1]; var m := MeshInstance3D.new(); m.mesh = p; m.material_override = yellow; m.position = b[0]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 260.0; n.add_child(m)
	var l := Label3D.new(); l.text = "ميكروباص"; l.font = race.world.font; l.font_size = 128; l.pixel_size = 0.0068; l.rotation = Vector3(-PI / 2, 0, 0); l.position = Vector3(X, 0.125, 2.0); l.modulate = Color(0.85, 0.55, 0.04); l.shaded = true; l.outline_size = 0; l.visibility_range_end = 140.0; n.add_child(l)
	var pole := CylinderMesh.new(); pole.top_radius = 0.045; pole.bottom_radius = 0.045; pole.height = 3.3; var pm := MeshInstance3D.new(); pm.mesh = pole; pm.material_override = Build.flat(Color(0.35, 0.36, 0.38), 0.4); pm.position = Vector3(8.95, 1.65, -ZONE + 1.0); pm.visibility_range_end = 300.0; n.add_child(pm)
	var bx := BoxMesh.new(); bx.size = Vector3(2.5, 0.95, 0.07); var bm := MeshInstance3D.new(); bm.mesh = bx; bm.material_override = Build.flat(Color(0.012, 0.06, 0.26), 0.45); bm.position = Vector3(8.95, 3.2, -ZONE + 1.0); bm.visibility_range_end = 420.0; n.add_child(bm)
	for t in [["موقف", 80, 0.21, Color(1, 0.78, 0.2)], [q.name, 64, -0.18, Color.WHITE]]:
		var s := Label3D.new(); s.text = t[0]; s.font = race.world.font; s.font_size = t[1]; s.pixel_size = 0.0052 if (t[0] as String).length() < 16 else 0.004; s.position = Vector3(8.95, 3.2 + t[2], -ZONE + 1.045); s.modulate = t[3]; s.outline_size = 0; s.visibility_range_end = 220.0; n.add_child(s)
func _call_people() -> void:   # only the next two stops have living people
	for i in range(at, mini(at + 2, stops.size() - 1)):
		var q: Dictionary = stops[i]
		if q.people.size() or q.done: continue
		for k in q.wait.size():
			var p := Person.make(q.wait[k].who, false); p.stands = true; p.hails = k == 0; p.clock = k * 1.7; p.position = Vector3(8.95 + (k % 2) * 0.35, 0.10, 1.5 - k * 0.95); p.rotation.y = -PI / 2 + 0.35 * (k % 3 - 1) + 0.5; q.node.add_child(p); q.people.append(p)
func left_to(i: int) -> float: return stops[i].s - r.s
func aboard() -> int: return riders.size()
func next_name() -> String: return stops[at].name if at < stops.size() else ""
func getting_off(i: int) -> int: return riders.filter(func(q): return q.to == i).size()
func hurry() -> float:   # the shortest time anybody has left
	var b := 999.0
	for q in riders: b = minf(b, q.left)
	return b
func _physics_process(d: float) -> void:
	if race.state != "go" or r.time > 0: return
	for q in riders:
		var was: float = q.left; q.left -= d
		if was > 0 and q.left <= 0: q.calm *= 0.5; race.say(r, "راكب اتأخر: نص الأجرة", Color(1, 0.45, 0.3))
	if at >= stops.size() - 1: return
	var s: Dictionary = stops[at]; var g: float = s.s - r.s
	if g < -ZONE - 14.0: _gone(); return
	var inside := absf(g) < ZONE + 1.0 and r.off < -3.3 and absf(r.car.speed) < 1.0
	if not inside: park = 0.0; return
	park += d; r.stuck = 0.0
	if park < 0.5: return
	if not open: open = true; race.snd("door", null, r.car.global_position); tick = 0.0
	tick -= d
	if tick > 0: return
	tick = 0.42
	for q in riders:
		if q.to <= at: _off(q); return
	if s.wait.size() and riders.size() < SEATS: _on(s); return
	s.done = true; race.say(r, "كله ركب. اطلع يا أسطى!" if riders.size() else "مفيش ركاب. كمّل", Color(0.6, 1, 0.7)); race.snd("door", null, r.car.global_position); _leave()
func _on(s: Dictionary) -> void:
	var w: Dictionary = s.wait.pop_back(); var p: Person = s.people.pop_back() if s.people.size() else null
	if p: var e := p.create_tween(); var door := p.get_parent_node_3d().to_local(r.car.to_global(Vector3(r.car.size.x * 0.5 + 0.25, 0, 0))); door.y = 0.1; e.tween_property(p, "position", door, 0.38); e.tween_callback(p.queue_free)
	var far: float = stops[w.to].s - s.s; riders.append({"to": w.to, "left": far / 17.0 + 9.0 * (w.to - at - 1) + 8.0, "pay": int(8 + far * 0.022), "calm": 1.0}); carried += 1
	race.say(r, "رايح %s" % stops[w.to].name, Color.WHITE, 1.4); race.snd("beep", null, Vector3.INF, 0.25)
func _off(q: Dictionary) -> void:
	riders.erase(q); var p := maxi(1, int(q.pay * q.calm)); money += p; lost += q.pay - p; race.say(r, "+%d أجرة" % p, Color(1, 0.8, 0.25), 1.3); race.snd("near", r, Vector3.INF, 0.5)
func _leave() -> void: open = false; park = 0.0; at += 1; _call_people()
func _gone() -> void:   # drove past
	var s: Dictionary = stops[at]; var angry := 0
	for q in riders.duplicate():
		if q.to == at: q.to = at + 1; q.calm *= 0.5; angry += 1
	if s.wait.size(): missed += s.wait.size()
	if angry or s.wait.size(): race.say(r, "%d ركاب فاتتهم محطتهم" % angry if angry > 1 else "راكب فاتته محطته" if angry else "عدّيت موقف %s" % s.name, Color(1, 0.45, 0.3))
	for p in s.people: p.create_tween().tween_callback(p.queue_free).set_delay(6.0)
	s.people = []; _leave()
func _hit(strength: float, _a: Vector3, _o: Object, _dv: Vector3) -> void:
	if strength < 2.2 or riders.is_empty(): return
	for q in riders: q.calm = maxf(0.2, q.calm - clampf(strength * 0.03, 0.06, 0.3))
	race.say(r, "الركاب بيزعقوا! الأجرة قلّت", Color(1, 0.45, 0.3))
func _passed(car: Car, _n: Npc, gap: float, _fast: float) -> void:
	if car != r.car or gap > 1.15 or riders.is_empty() or race.state != "go" or r.time > 0: return
	tips += 1 + mini(4, r.combo / 3)
func arrive() -> void:   # the end of the line: everybody still inside pays
	for q in riders.duplicate(): _off(q)
	at = stops.size()
func total() -> int: return money + tips
