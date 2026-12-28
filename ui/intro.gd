class_name Intro extends Node3D
# Twenty seconds before the first menu: dawn on the corridor, weaving, an egg, and the name. Everything is driven by the clock, no physics.
signal over
const LONG := 20.0
const CUTS := [0.0, 4.8, 8.4, 10.2, 12.0, 13.2, 14.4, 15.6]
const CAST := [["corolla22", 0], ["aveo", 1], ["x5m", 2], ["swift", 3], ["cerato", 5], ["hiace", 1], ["bus", 1], ["nexia", 5], ["dump", 1], ["e36", 0]]
var main: Node
var world: Node3D
var cam: Camera3D
var t := 0.0
var cars := {}                  # id -> {node, wheels, was, turn}
var sun: DirectionalLight3D
var kept := []
var song := AudioStreamPlayer.new()
var fx := {}
var egg := MeshInstance3D.new()
var egg_from := Vector3.ZERO
var mate: Person
var cabin: Cabin
var veil := ColorRect.new()
var bars: Array[ColorRect] = []
var place: Label
var title: Control
var hud := Control.new()
var done := false
func begin(m: Node) -> void:
	main = m; world = m.world; cam = m.cam; m.ui.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 2: var b := ColorRect.new(); b.color = Color.BLACK; b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE); hud.add_child(b); bars.append(b)
	veil.color = Color.BLACK; veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.add_child(veil); var k: float = m._k()
	place = m._text(hud, "محور ٢٦ يوليو\nالسادسة صباحًا", 34, Color.WHITE); hud.add_child(place) if not place.get_parent() else null; fix(place, 1.0, 1.0, -770, -260, 700, 120); place.modulate.a = 0
	title = VBoxContainer.new(); hud.add_child(title); fix(title, 0.5, 0.5, -750, -270, 1500, 480); m._logo(title, 190, true); m._text(title, "صيادين أكتوبر", 46, Color.WHITE, true); title.visible = false
	var skip: Label = m._text(hud, "أي زرار يعدّي", 22, Color(1, 1, 1, 0.55)); fix(skip, 0.0, 1.0, 50, -80, 400, 50); skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; skip.layout_direction = Control.LAYOUT_DIRECTION_LTR
	for q in CAST:
		var n: Node3D = Car.model(q[0], Garage.PAINTS[q[1]], 0.08).node; world.add_child(n); n.visible = false; var w := []
		for c in n.get_children():
			if not c.name in [&"Body", &"Far", &"Shade", &"Under", &"Plate0", &"Plate1"]: w.append(c)
		cars[q[0]] = {"node": n, "wheels": w, "off": 0.0, "lean": 0.0}
		if Garage.SPECS.has(q[0]): var who := Car.people(n, q[0], "" if q[0] == "cerato" else ["hoodie", "sport"][CAST.find(q) % 2], "sport" if q[0] in ["swift", "e36"] else ""); if q[0] == "swift": mate = who[1]
	cabin = Cabin.new(); cars.cerato.node.add_child(cabin); cabin.build(cars.cerato.node, "cerato")
	egg.mesh = Items.mesh_of("egg"); egg.material_override = Items.mat_of("egg"); egg.scale = Vector3.ONE * 1.5; world.add_child(egg); egg.visible = false
	for n in world.get_children():
		if n is DirectionalLight3D and n.layers != 1 << 19: sun = n; kept = [n.light_color, n.light_energy]; break
	song.stream = Voice.sound("intro"); song.bus = "Music"; add_child(song); song.play()
	cam.make_current(); cam.near = 0.05
func fix(c: Control, ax: float, ay: float, x: float, y: float, w: float, h: float) -> void:   # design pixels from an anchor
	var k: float = main._k(); c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = x * k; c.offset_top = y * k; c.offset_right = (x + w) * k; c.offset_bottom = (y + h) * k
func _input(e: InputEvent) -> void:
	if t < 0.4 or done: return
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton or e is InputEventScreenTouch) and e.is_pressed() and not e.is_echo(): get_viewport().set_input_as_handled(); end()
func end() -> void:
	if done: return
	done = true; set_process(false); cam.near = 0.05; hud.queue_free(); egg.queue_free()
	for c in cars.values(): c.node.queue_free()
	if sun: sun.light_color = kept[0]; sun.light_energy = kept[1]
	over.emit(); queue_free()
func car(id: String, s: float, off: float, v: float, d: float) -> Node3D:   # puts a car on the road, leaning and steering as its place changes
	var c: Dictionary = cars[id]; var n: Node3D = c.node; var side := clampf((off - c.off) / maxf(d, 0.004), -9.0, 9.0) if n.visible else 0.0; c.off = off; c.lean = lerpf(c.lean, side, 1.0 - exp(-d * 9.0))
	var f: Transform3D = world.lane_frame(s + world.base(), off); f.origin.y = 0.10; n.visible = true; n.global_transform = f * Transform3D(Basis(Vector3.UP, -atan2(c.lean, maxf(v, 8.0)) * 1.2), Vector3.ZERO)
	for w: Node3D in c.wheels: w.rotate_object_local(Vector3.RIGHT, -v / 0.32 * d)
	return n
func hide_all() -> void:
	for c in cars.values(): c.node.visible = false; c.lean = 0.0
func at(s: float, off: float, h: float) -> Vector3: var p: Vector3 = world.lane_frame(s + world.base(), off).origin; p.y = h + 0.1; return p
func look(from: Vector3, to: Vector3, fov: float, shake := 0.0) -> void:
	cam.fov = fov; cam.global_position = from + Vector3(sin(t * 31.0), sin(t * 37.0 + 1.0), 0) * shake; cam.look_at(to)
var shot := -1
func _process(d: float) -> void:
	t += d
	if t >= LONG: end(); return
	var h: float = hud.size.y; for i in 2: bars[i].size = Vector2(hud.size.x, h * 0.105); bars[i].position = Vector2(0, 0 if i == 0 else h * 0.895)
	var n := 0
	for i in CUTS.size():
		if t >= CUTS[i]: n = i
	if n != shot: shot = n; hide_all()
	var u: float = t - CUTS[n]
	veil.color.a = maxf(1.0 - t / 1.8, 0.0) if n == 0 else maxf(0.0, 0.5 - u * 6.0)
	place.modulate.a = smoothstep(1.2, 2.0, t) * smoothstep(4.7, 4.2, t)
	if sun: var w := clampf(t / 9.0, 0, 1); sun.light_color = Color(1.0, 0.62, 0.36).lerp(kept[0], w); sun.light_energy = lerpf(2.2, kept[1], w)
	match n:
		0:
			for q in [["hiace", 0.0, -1.85, 17.0], ["corolla22", -24.0, 1.85, 24.0], ["bus", 38.0, 5.4, 14.0], ["nexia", 60.0, -5.4, 19.0], ["aveo", 20.0, 1.85, 20.0], ["dump", 95.0, 5.4, 13.0], ["x5m", 78.0, -1.85, 22.0]]: car(q[0], 1330.0 + q[1] + q[3] * u, q[2], q[3], d)
			look(at(1262.0 + u * 13.0, -9.0 + u * 1.6, 24.0 - 17.0 * smoothstep(0.0, 5.0, u)), at(1370.0 + u * 14.0, 0.0, 5.0 - u * 0.5), 46.0)
		1:
			var s := 1690.0 + 31.0 * u; var off := lerpf(-1.85, 1.85, smoothstep(0.55, 1.25, u)) - 3.7 * smoothstep(1.95, 2.65, u)
			car("hiace", 1716.0 + 15.0 * u, -1.85, 15.0, d); car("nexia", 1742.0 + 14.0 * u, 1.95, 14.0, d); car("bus", 1722.0 + 12.0 * u, 5.5, 12.0, d); car("aveo", 1790.0 + 13.0 * u, -5.5, 13.0, d); car("corolla22", s, off, 31.0, d)
			look(at(s - 6.4, off * 0.55 - 0.4, 1.05), at(s + 9.0, off * 0.8, 0.85), 58.0, 0.012)
		2, 3:
			var a := t - CUTS[2]; var s := 2140.0 + 25.0 * a; car("swift", s + 7.8, 1.85, 25.0, d); car("e36", s - 1.2 + a * 0.4, 1.85, 25.0, d); car("nexia", s + 46.0 - a * 6.0, -1.85, 19.0, d)
			if not fx.has("arm") and a > 0.55: fx.arm = true; mate.give(Items.mesh_of("egg"), Items.mat_of("egg")); mate.throw(mate.global_basis.inverse() * cars.swift.node.global_basis.z)
			var go := 0.55 + Person.RELEASE; var glass: Vector3 = cars.e36.node.global_transform * Vector3(0.10, 1.06, -0.78)
			if a > go and not fx.has("hit"):
				if not fx.has("fly"): fx.fly = cars.swift.node.to_local(mate.hand()); egg.visible = true; play("throw")
				var k := clampf((a - go) / (1.88 - go), 0, 1); var from: Vector3 = cars.swift.node.to_global(fx.fly); egg.global_position = from.lerp(glass, k) + Vector3.UP * 1.1 * k * (1.0 - k) * 4.0 * 0.5; egg.rotate_x(d * 11)
				if k >= 1.0:
					fx.hit = true; egg.visible = false; play("splat"); var e: Node3D = cars.e36.node; var nm: Vector3 = (e.global_basis * Vector3(0, 0.62, -0.78)).normalized()
					Fx.splash(self, glass, Color(0.95, 0.65, 0.05), 0.05); stain(e, glass + nm * 0.03, nm)
			if n == 2: look(at(s + 2.2, 7.0, 1.5), at(s + 3.2, 1.9, 0.95), 52.0, 0.01)
			else: look(at(s + 2.6, 1.0, 1.35), glass - Vector3.UP * 0.1, 44.0, 0.018)
		4:
			var s := 2700.0 + 38.0 * u; car("x5m", s, -1.85, 38.0, d); car("aveo", s + 12.0 - u * 9.0, 1.85, 30.0, d); look(at(s - 3.4, -3.55, 0.42), at(s + 2.6, -2.2, 0.62), 62.0, 0.02)
		5:
			for q in [["corolla22", 26.0, 1.9, 40.0], ["cerato", 38.0, -1.9, 41.0], ["e36", 48.0, 1.7, 44.0]]: car(q[0], 3150.0 - q[1] + q[3] * u, q[2], q[3], d)
			look(at(3150.0, 0.15, 0.32), at(3120.0, 0.0, 1.0), 66.0, 0.03 * smoothstep(0.35, 0.6, u))
		6:
			var s := 3560.0 + 30.0 * u; var off := lerpf(1.85, -1.85, smoothstep(0.1, 0.8, u)); var c := car("cerato", s, off, 30.0, d); car("bus", 3584.0 + 11.0 * u, 1.9, 11.0, d); car("hiace", 3622.0 + 12.0 * u, 1.9, 12.0, d)
			cabin.turn(-(cars.cerato.lean) * 0.22); var seat := Car.seat_of(c, "cerato"); cam.fov = 58; cam.global_transform = c.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(-seat.x + 0.06, seat.y + 0.60, seat.z + 0.02))
		7:
			var slow := 1.0 - 0.75 * smoothstep(0.0, 1.2, u); fx.run = fx.get("run", 0.0) + d * 24.0 * slow; var s: float = 4100.0 + fx.run
			for q in [["corolla22", 0.0, -1.7], ["aveo", -2.2, 1.7], ["x5m", -6.5, 0.0], ["swift", -8.5, 4.6], ["e36", -9.5, -4.6]]: car(q[0], s + q[1], q[2], 24.0 * slow, d)
			look(at(s + 8.6 + u * 0.25, -0.9 + u * 0.12, 0.62), at(s, 0.0, 0.95), 44.0); veil.color.a = 0.62 * smoothstep(0.0, 0.5, u) + 0.38 * smoothstep(3.6, 4.3, u)
			title.visible = true; title.pivot_offset = title.size * 0.5; title.scale = Vector2.ONE * (1.0 + 0.5 * exp(-u * 9.0) + u * 0.006); title.modulate.a = minf(u * 8.0, 1.0) * smoothstep(4.35, 3.9, u)
func play(n: String) -> void: var a := AudioStreamPlayer.new(); a.stream = Voice.sound(n); add_child(a); a.play()
func stain(o: Node3D, p: Vector3, n: Vector3) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 0.75; m.mesh = q; var s := StandardMaterial3D.new(); s.albedo_texture = Items.splat_tex(); s.albedo_color = Color(0.95, 0.70, 0.10); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.alpha_scissor_threshold = 0.35; s.roughness = 0.12; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = s
	o.add_child(m); m.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p)
