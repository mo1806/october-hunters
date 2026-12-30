class_name Replay extends Node3D
# Remembers where every car was, twenty times a second, and shows the best moments again after the race: the closest pass, the
# biggest hit, the finish. Everything stays on this computer.
signal over
const RATE := 3                 # physics ticks between two memories
const NEAR := 130.0
var race: Race
var frames: Array[PackedFloat32Array] = []   # each: racers x 10, then traffic x 8
var times := PackedFloat32Array()
var marks: Array = []           # {t, i: racer, kind, worth, text}
var beat := 0
var main := 0
func begin(r: Race, i: int) -> void: race = r; main = i
func mark(r: Racer, kind: String, worth: float, text: String) -> void: marks.append({"t": race.clock, "i": race.racers.find(r), "kind": kind, "worth": worth, "text": text})
func tick() -> void:
	beat += 1
	if beat % RATE: return
	if times.size() > 14000: _thin()
	var a := PackedFloat32Array(); var eyes := PackedVector3Array()
	for r in race.racers:
		if r.human and r.local: eyes.append(r.car.global_position)
	if eyes.is_empty(): eyes.append(race.racers[main].car.global_position)
	for r in race.racers:
		var c := r.car; var q := c.global_basis.get_rotation_quaternion(); var p := c.global_position; a.append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, c.speed, c.steer_now, float(c.braking) + 2.0 * float(c.nitro_on) + 4.0 * c.blink])
	for i in race.traffic.cars.size():
		var n: Npc = race.traffic.cars[i]
		if not n.live: continue
		var p := n.global_position
		var nearby := false
		for eye in eyes:
			if p.distance_squared_to(eye) < NEAR * NEAR:
				nearby = true
				break
		if not nearby: continue
		var q := n.global_basis.get_rotation_quaternion(); a.append_array([float(i), p.x, p.y, p.z, q.x, q.y, q.z, q.w])
	frames.append(a); times.append(race.clock)
func _thin() -> void:   # a long road: what is far back and belongs to none of the best moments so far goes
	var keep := []; var last: float = times[-1] - 120.0; var f := []; var ts := times.duplicate(); ts.clear()
	for k in ["pass", "hit", "item", "end"]:
		var m := best(k)
		if m: keep.append(m.t)
	for i in times.size():
		if times[i] > last or keep.any(func(x): return times[i] > x - 4.5 and times[i] < x + 3.0): f.append(frames[i]); ts.append(times[i])
	frames.assign(f); times = ts
# ---------- showing ----------
var cam: Camera3D
var clips: Array = []           # {from, to, mid, i, kind, text}
var at := -1
var t := 0.0
var held := false               # the last picture stands still
var layer: CanvasLayer
var tag: Label
var keys: Label
var note: Label
var back_ := 0.0
func best(kind: String) -> Dictionary:
	var o := {}
	for m in marks: if m.kind == kind and (o.is_empty() or m.worth > o.worth): o = m
	return o
func can() -> bool: return times.size() > 40
func play(font: Font) -> void:
	for k in ["pass", "hit", "item"]:
		var m := best(k)
		if m: clips.append({"from": maxf(times[0], m.t - 3.2), "mid": m.t, "to": minf(times[-1], m.t + 2.2), "i": m.i, "kind": k, "text": m.text})
	clips.sort_custom(func(a, b): return a.mid < b.mid); var fin := best("end")
	if fin: main = fin.i   # two players: whoever arrived first
	var me := race.racers[main]
	var e: float = fin.t if fin else times[-1]; clips.append({"from": maxf(times[0], e - 4.0), "mid": e, "to": minf(times[-1], e + 0.22), "i": main, "kind": "end", "text": "المركز %d" % me.place if fin else "آخر لقطة"})
	get_viewport().disable_3d = false; race.views.visible = false; race.set_process(false); race.set_physics_process(false); race.traffic.set_physics_process(false); race.items.set_physics_process(false); race.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	if Rear.now: Rear.now.wanted = false
	for r in race.racers:
		var c := r.car; c.freeze = true; c.set_physics_process(false); c.collision_layer = 0; c.collision_mask = 0
		if r.brain: r.brain.set_physics_process(false); r.brain.set_process(false)
		if race.voices.has(r): race.voices[r].process_mode = PROCESS_MODE_DISABLED
		for p: Person in [c.pilot, c.mate]: if p: p.headless(false)
	for n: Npc in race.traffic.cars: n.freeze = true; n.set_physics_process(false); n.collision_layer = 0; n.collision_mask = 0; n.process_mode = PROCESS_MODE_INHERIT
	cam = Camera3D.new()
	layer = CanvasLayer.new()
	cam.attributes = lens
	for n in race.world.get_children(): if n is DirectionalLight3D and Weather.is_sun(n): to_sun = n.global_basis.z * float(Weather.kind in [0,5])
	add_child(cam); cam.near = 0.1; cam.far = 5000.0; cam.make_current(); Npc.eyes = PackedVector3Array(); add_child(layer); layer.layer = 4
	for y in [0.0, 0.89]: var b := ColorRect.new(); b.color = Color.BLACK; b.set_anchors_preset(Control.PRESET_FULL_RECT); b.anchor_top = y; b.anchor_bottom = y + 0.11; layer.add_child(b)
	var H := get_viewport().get_visible_rect().size.y; tag = _label(font, H * 0.050, 0.895, HORIZONTAL_ALIGNMENT_RIGHT, Color("ffc315")); keys = _label(font, H * 0.028, 0.915, HORIZONTAL_ALIGNMENT_LEFT, Color(1, 1, 1, 0.75)); note = _label(font, H * 0.034, 0.02, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE); keys.text = "Enter التالي      P صورة      Esc رجوع"
	if Prefs.phone_like(): _buttons(font, H)
	_next()
func leave() -> void: at = clips.size(); over.emit()
func _buttons(f: Font, H: float) -> void:   # the same three for a finger
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", int(H * 0.02)); layer.add_child(h); h.position = Vector2(H * 0.05, H * 0.79); keys.hide()
	for q in [["رجوع", leave], ["صورة", photo], ["اللي بعدها", func(): if not held: _next()]]:
		var b := Button.new(); b.text = q[0]; b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(H * 0.20, H * 0.09); b.add_theme_font_override("font", f); b.add_theme_font_size_override("font_size", int(H * 0.038)); h.add_child(b); b.pressed.connect(q[1])
		var s := StyleBoxFlat.new(); s.bg_color = Color(0.04, 0.05, 0.08, 0.75); s.set_corner_radius_all(int(H * 0.012)); s.border_color = Color(1, 1, 1, 0.4); s.set_border_width_all(2); b.add_theme_stylebox_override("normal", s)
func _label(f: Font, z: float, y: float, al: int, c: Color) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", int(z)); l.add_theme_color_override("font_color", c); l.horizontal_alignment = al as HorizontalAlignment; l.anchor_left = 0.03; l.anchor_right = 0.97; l.anchor_top = y; l.anchor_bottom = y + 0.09; layer.add_child(l); return l
func _next() -> void:
	at += 1
	if at >= clips.size(): over.emit(); return
	t = clips[at].from; held = false; tag.text = clips[at].text; note.text = ""
func _frame(q: float) -> Array:   # [index, share of the way to the next]
	var i := clampi(times.bsearch(q) - 1, 0, times.size() - 2); return [i, clampf((q - times[i]) / maxf(0.0001, times[i + 1] - times[i]), 0, 1)]
static func _mix(a: PackedFloat32Array, i: int, b: PackedFloat32Array, j: int, k: float) -> Transform3D:
	return Transform3D(Basis(Quaternion(a[i + 3], a[i + 4], a[i + 5], a[i + 6]).normalized().slerp(Quaternion(b[j + 3], b[j + 4], b[j + 5], b[j + 6]).normalized(), k)), Vector3(a[i], a[i + 1], a[i + 2]).lerp(Vector3(b[j], b[j + 1], b[j + 2]), k))
func _process(d: float) -> void:
	if at < 0 or at >= clips.size(): return
	var c: Dictionary = clips[at]
	if not held:
		var slow := 0.28 if absf(t - c.mid - 0.05) < 0.42 else 1.0; t += minf(d, 0.05) * slow
		if t >= c.to:
			t = c.to
			if c.kind == "end": held = true; keys.text = "P احفظ الصورة      Esc رجوع"
			else: _next(); return
	_put(d if not held else 0.0); _shoot(c, d)
func _put(d: float) -> void:
	var f := _frame(t); var a := frames[f[0]]; var b := frames[f[0] + 1]; var k: float = f[1]; var n := race.racers.size()
	for i in n:
		var c := race.racers[i].car; c.global_transform = _mix(a, i * 10, b, i * 10, k); c.speed = lerpf(a[i * 10 + 7], b[i * 10 + 7], k); c.steer_now = lerpf(a[i * 10 + 8], b[i * 10 + 8], k); var fl := int(a[i * 10 + 9]); c.braking = fl & 1; c.nitro_on = fl & 2; c.signal_to(fl >> 2); c.blinkers(d)
		for w in c.wheels: w.spin = c.speed / w.r; w.press = 0.0
		(c.get_meta("red") as Node3D).visible = c.braking; Fx.run(c.get_meta("fx").fire, c.nitro_on); c._show(d)
	var there := {}
	for j in range(n * 10, b.size(), 8): there[int(b[j])] = j
	var seen := {}
	for j in range(n * 10, a.size(), 8):
		var i := int(a[j]); var o := j + 1
		if i >= race.traffic.cars.size(): continue   # the player asked for fewer cars since then
		var q: Transform3D = _mix(a, o, b, there[i] + 1, k) if there.has(i) else _mix(a, o, a, o, 0.0); var npc: Npc = race.traffic.cars[i]; npc.visible = true; npc.global_transform = q; seen[i] = true
	for i in race.traffic.cars.size(): if not seen.has(i): race.traffic.cars[i].visible = false
func _shoot(c: Dictionary, d: float) -> void:
	var r: Racer = race.racers[c.i]; var x := r.car.global_transform; var p := x.origin + Vector3.UP * 0.7; var L := race.lane; var s := L.find(x.origin).x; back_ += d; var look := p
	if held:   # the win picture: low, in front, a little to the side
		var z := r.car.size.z; var way := -1.0 if L.find(x.origin).y < 0.0 else 1.0; cam.global_position = x * Vector3(way * (3.3 + 0.25 * sin(back_ * 0.4)), 0.95, -z * 0.5 - 3.2); cam.fov = 46; look = x * Vector3(-way * 0.35, 0.62, 0)
	elif c.kind == "end": cam.global_position = L.at(race.FINISH + 11.0 if absf(s - race.FINISH) < 200 else s + 11.0, 1.6) + Vector3.UP * 0.9; cam.fov = clampf(1100.0 / maxf(12.0, cam.global_position.distance_to(p)), 18.0, 58.0)
	elif t < c.mid - 1.3:   # beside the car, turning around it
		var a: float = (t - c.from) * 0.55 + 0.5; cam.global_position = p + x.basis.orthonormalized() * (Vector3(sin(a), 0.10, -cos(a)) * 6.0); cam.fov = 52
	else:   # from the side of the road where it happened
		var m := _frame(c.mid); var f := frames[m[0]]; var o := Vector3(f[c.i * 10], 0, f[c.i * 10 + 2]); var ss := L.find(o).x; cam.global_position = L.at(ss + 9.0, 7.3 if L.find(o).y < 0 else -7.3) + Vector3.UP * 1.15; cam.fov = clampf(700.0 / maxf(10.0, cam.global_position.distance_to(p)), 20.0, 62.0)
	var at_ := L.find(cam.global_position, s)
	if absf(at_.y) > 7.4: cam.global_position = L.at(at_.x, signf(at_.y) * 7.4) + Vector3.UP * (cam.global_position.y - L.at(at_.x).y)   # stays inside the barriers
	if cam.global_position.distance_to(look) > 0.2: cam.look_at(look)
	var o := cam.global_position; var into := maxf(0.0, (-cam.global_basis.z).dot(to_sun)); lens.exposure_multiplier = lerpf(1.0, 0.42, smoothstep(0.0, 0.8, into))   # looking into the sun the road would burn out
	for i in race.racers.size():
		var c2 := race.racers[i].car
		if i != c.i: c2.visible = not race.racers[i].gone and _clear(o, look, c2.global_position, c2.size, p)
	for n: Npc in race.traffic.cars: if n.visible: n.visible = _clear(o, look, n.global_position, n.size, p)
func _clear(o: Vector3, look: Vector3, q: Vector3, z: Vector3, p: Vector3) -> bool:   # nothing between the eye and the star of the shot
	var m := q + Vector3.UP * z.y * 0.5
	if m.distance_to(o) < z.z * 0.5 + 1.2: return false
	var near := Geometry3D.get_closest_point_to_segment(m, o, look); return near.distance_to(m) > z.x * 0.5 + 0.3 or near.distance_to(p) < 4.0
var lens := CameraAttributesPractical.new()
var to_sun := Vector3.UP
func _unhandled_input(e: InputEvent) -> void:
	if not is_processing() or at < 0 or not e.is_pressed() or e.is_echo(): return
	if e.is_action("ui_cancel"): get_viewport().set_input_as_handled(); leave()
	elif e.is_action("ui_accept"): 
		get_viewport().set_input_as_handled()
		if held: photo()
		else: _next()
	elif e is InputEventKey and e.physical_keycode == KEY_P or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_X: photo()
func tools(on: bool) -> void:
	for n in layer.get_children(): if n is HBoxContainer: n.visible = on
static var to := ""              # the checks save elsewhere
static func folder() -> String: return to if to != "" else OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("October Hunters")
func photo() -> String:   # the picture without the keys, with the name of the game
	var was := [keys.visible, note.visible, held]; keys.visible = false; note.visible = false; tools(false); held = true; var name_ := _label(tag.get_theme_font("font"), get_viewport().get_visible_rect().size.y * 0.045, 0.012, HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE); name_.text = "OCTOBER HUNTERS"; var r := race.racers[main]; var old := tag.text
	if clips[at].kind == "end" and r.time > 0 and r.time < 9000: tag.text = "%s   المركز %d   %d:%05.2f" % [r.name, r.place, int(r.time) / 60, fmod(r.time, 60)]
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); DirAccess.make_dir_recursive_absolute(folder()); var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", " "); var f := folder().path_join("October Hunters %s.png" % stamp); var bad := im.save_png(f) if im else FAILED
	name_.queue_free(); tag.text = old; keys.visible = was[0]; tools(true); note.visible = was[1]; held = was[2]; note.text = "الصورة اتحفظت في فولدر الصور: October Hunters" if bad == OK else "الصورة متحفظتش"; return f if bad == OK else ""
