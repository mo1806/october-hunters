class_name Cop extends Rival
# A police car: chases the nearest one who is still running, gets beside, pushes, and stands in front.
var prey: Racer
static var roofs := {}           # data/roofs.json, measured with dev/roofs: the size also counts aerials and wings
static func dress(c: Car) -> void:   # blue band, the word on both sides, and the lights
	if roofs.is_empty(): roofs = JSON.parse_string(FileAccess.get_file_as_string("res://data/roofs.json"))
	var z := c.size; var top: float = roofs.get(c.id, z.y); var bar := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(z.x * 0.58, 0.11, 0.26); bar.mesh = b; bar.material_override = Build.shader("res://shaders/siren.gdshader", {}); bar.position = Vector3(0, top + 0.05, 0.10); c.add_child(bar); bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1.0, 1.0]:
		var l := Label3D.new(); l.text = "شرطة"; l.font = load("res://assets/fonts/Cairo.ttf"); l.font_size = 96; l.pixel_size = 0.0036; l.modulate = Color.WHITE; l.outline_modulate = Color(0.01, 0.05, 0.25); l.outline_size = 26; l.shaded = true; l.double_sided = false; l.position = Vector3(s * (z.x * 0.5 - 0.02), z.y * 0.53, 0.0); l.rotation.y = PI * 0.5 * s; l.name = "Word"; c.add_child(l)
	var p := AudioStreamPlayer3D.new(); p.stream = Voice.sound("siren"); p.unit_size = 14; p.max_distance = 320; p.volume_db = -5; p.name = "Siren"; c.add_child(p); p.play(randf() * 3.0)
func ignore(o: Racer) -> bool: return o == prey
func _look(v: float) -> void:
	prey = null; var bd := 1e9
	for o: Racer in race.racers:
		if o.cop or o.time > 0: continue
		var g := absf(o.s - r.s) * (0.75 if o.human else 1.0)
		if g < bd: bd = g; prey = o
	super(v)
	if not prey: return
	var gap := prey.s - r.s
	if absf(gap) < 7.0: goal = clampf(prey.off + (1.3 if r.off > prey.off else -1.3), -6.4, 6.4)                      # beside: lean on it
	elif gap > 0 and gap < 55.0 and free > gap - 3.0: goal = clampf(prey.off + (1.6 if r.off > prey.off else -1.6) * float(gap < 16.0), -6.4, 6.4)
	elif gap < 0 and gap > -45.0: goal = clampf(prey.off, -6.4, 6.4)             # in front: stand in its way
func _physics_process(d: float) -> void:
	super(d)
	if race.state != "go" or not prey: return
	var gap := prey.s - r.s; var c := r.car; c.health = maxf(c.health, 0.55); race.set_boost(r, (clampf(1.02 + gap * 0.0035, 0.8, 1.45) if not race.hunt else race.hunt.push(gap) if gap > 0.0 else 0.85) * [0.93, 1.0, 1.06][race.cfg.get("level", 1)])
	if gap > 40.0: c.nitro = minf(1.0, c.nitro + d * 0.05)
	if gap < -5.0 and gap > -45.0 and c.speed > maxf(prey.car.speed * 0.7, 2.0): c.throttle = 0.0; c.brake = 0.55; c.nitro_on = false
	if absf(gap) < 7.0 and prey.car.speed < 4.0 and c.speed > 3.0: c.throttle = 0.0; c.brake = 0.8
