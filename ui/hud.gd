class_name Hud extends Control
# Everything drawn over one player's view.
var race: Race
var r: Racer
var small := false
var lines: Array = []           # [text, colour, seconds]
var spots: Array = []           # stains on the glass: [place 0..1, size, colour, seconds]
var font: Font
var shown_n := 0.0
var aim := Vector2.ZERO
var fps_t := 0.0
func _ready() -> void: font = race.world.font; mouse_filter = MOUSE_FILTER_IGNORE; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func say(t: String, c: Color, long := 1.6) -> void:
	lines.push_front([t, c, long, long])
	if lines.size() > 4: lines.pop_back()
func stain(kind: String) -> void:
	for i in 5: spots.append([Vector2(randf_range(0.12, 0.88), randf_range(0.08, 0.75)), randf_range(0.28, 0.62), Color(0.95, 0.72, 0.16) if kind == "egg" else Color(0.62, 0.04, 0.02), 3.4 + randf()])
func _process(d: float) -> void:
	for l in lines: l[2] -= d
	lines = lines.filter(func(l): return l[2] > 0)
	for q in spots: q[3] -= d; q[0].y += d * 0.02
	spots = spots.filter(func(q): return q[3] > 0)
	if race.mate_seat == r: _passenger(d)
	queue_redraw()
func _passenger(d: float) -> void:   # mouse or second pad: free aim
	var mid := size / 2; var pad := 1 if race.cfg.get("mode") == "crew" else 0; var st := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
	if st.length() > 0.15: aim += st * d * 1100
	else: aim = get_local_mouse_position() - mid if Input.get_last_mouse_velocity().length() > 1 or aim == Vector2.ZERO else aim
	aim = aim.clamp(-mid * 0.95, mid * 0.95); var hit := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.5; var back := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if hit or back:
		var cam: Camera3D = race.cams[r]; var v := cam.project_ray_normal(mid + aim)
		if race.net and not r.local: race.net.ask_throw(race.racers.find(r), 1.0 if hit else -1.0, v if hit else Vector3.ZERO); return
		race.items.throw(r, 1.0 if hit else -1.0, v if hit else Vector3.ZERO)
func t(s: String, p: Vector2, z: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	if z < 4: return
	draw_string_outline(font, p, s, al, w, z, maxi(3, z / 7), Color(0, 0, 0, 0.55)); draw_string(font, p, s, al, w, z, c)
func _draw() -> void:
	var W := size.x; var H := size.y; var k := H / 1080.0 * (1.5 if small else 1.0); var c := r.car
	for q in spots:
		var z: float = q[1] * H; draw_texture_rect(Items.splat_tex(), Rect2(q[0] * size - Vector2(z, z) / 2, Vector2(z, z)), false, Color(q[2], clampf(q[3], 0, 1) * 0.97))
	# speed dial
	var o := Vector2(W - 190 * k, H - 175 * k); var R := 128 * k; var a0 := deg_to_rad(140); var a1 := deg_to_rad(400); var x := clampf(c.rpm / c.spec.redline, 0, 1)
	draw_circle(o, R + 14 * k, Color(0.02, 0.02, 0.025, 0.55)); draw_arc(o, R, a0, a1, 48, Color(1, 1, 1, 0.16), 11 * k, true); draw_arc(o, R, lerpf(a0, a1, 0.88), a1, 12, Color(0.9, 0.1, 0.05, 0.8), 11 * k, true); draw_arc(o, R, a0, lerpf(a0, a1, x), 48, Color(1, 0.72, 0.2) if x < 0.88 else Color(1, 0.2, 0.1), 11 * k, true)
	draw_arc(o, R - 17 * k, a0, lerpf(a0, a1, clampf(c.nitro, 0, 1)), 40, Color(0.25, 0.7, 1.0) if not c.nitro_on else Color(0.8, 0.95, 1), 7 * k, true)
	t(str(int(absf(c.speed) * 3.6)), o + Vector2(-100 * k, 26 * k), int(78 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 200 * k); t("كم/س", o + Vector2(-60 * k, 58 * k), int(22 * k), Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 120 * k)
	t("R" if c.gear < 0 else str(c.gear), o + Vector2(-30 * k, 104 * k), int(38 * k), Color(1, 0.8, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 60 * k)
	if c.health < 0.97: draw_rect(Rect2(o.x - 80 * k, o.y - R - 32 * k, 160 * k, 7 * k), Color(0, 0, 0, 0.5)); draw_rect(Rect2(o.x - 80 * k, o.y - R - 32 * k, 160 * k * c.health, 7 * k), Color(0.3, 0.9, 0.35) if c.health > 0.55 else Color(1, 0.35, 0.1))
	# place, distance, progress along the road
	t("%d" % r.place, Vector2(46, 128) * k, int(118 * k), Color(1, 0.84, 0.35) if r.place == 1 else Color.WHITE); t("/ %d" % race.racers.size(), Vector2(118, 128) * k, int(42 * k), Color(1, 1, 1, 0.75))
	t("%d نقطة" % r.score, Vector2(50, 178) * k, int(30 * k), Color(1, 1, 1, 0.85)); var mm := int(race.clock) / 60; t("%d:%05.2f" % [mm, fmod(race.clock, 60)], Vector2(W - 250 * k, 66 * k), int(40 * k), Color.WHITE)
	var bar := Rect2(W * 0.28, 40 * k, W * 0.44, 6 * k); draw_rect(bar, Color(1, 1, 1, 0.25))
	for q: Racer in race.racers:
		var f := clampf((q.s - Race.START) / (Race.FINISH - Race.START), 0, 1); draw_circle(bar.position + Vector2(bar.size.x * f, 3 * k), (11 if q == r else 7) * k, Color(1, 0.75, 0.15) if q == r else Color(0.95, 0.3, 0.2) if not q.human else Color(0.3, 0.8, 1))
	t("هايبر وان  %.1f كم" % maxf(0, (Race.FINISH - r.s) / 1000.0), bar.position + Vector2(0, 42 * k), int(24 * k), Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x)
	# tool in hand
	var box := Rect2(46 * k, H - 190 * k, 250 * k, 118 * k); draw_style_box(_panel(), box)
	if r.item != "": t(Items.ALL[r.item].title + ("  ×%d" % r.left if r.left > 1 else ""), box.position + Vector2(0, 56 * k), int(42 * k), Color(1, 0.85, 0.4), HORIZONTAL_ALIGNMENT_CENTER, box.size.x); t("E قدام    Q ورا" if r.seat == 0 else ". قدام    , ورا", box.position + Vector2(0, 96 * k), int(22 * k), Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	else: t("مفيش أداة", box.position + Vector2(0, 56 * k), int(30 * k), Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER, box.size.x); t("خد صندوق أو 5 غرز", box.position + Vector2(0, 94 * k), int(22 * k), Color(1, 1, 1, 0.45), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	if r.combo > 1: t("غرز ×%d" % r.combo, Vector2(0, 178 * k), int(54 * k), Color(1, 0.8, 0.25, clampf(r.combo_t, 0.2, 1)), HORIZONTAL_ALIGNMENT_CENTER, W)
	var y := H * 0.30
	for l in lines: t(l[0], Vector2(0, y), int(44 * k), Color(l[1], clampf(l[2] * 3, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, W); y += 56 * k
	# who is close behind
	var near: Racer; var ng := 60.0
	for q: Racer in race.racers:
		var g := r.s - q.s
		if q != r and g > 2 and g < ng: near = q; ng = g
	if near: t("▼ %s  %d م" % [near.name, ng], Vector2(W / 2 + clampf((r.off - near.off) * 70 * k, -W * 0.25, W * 0.25) - 150 * k, H - 40 * k), int(26 * k), Color(1, 0.5, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 300 * k)
	for e in r.fx: t({"flat": "الكاوتش نايم", "oil": "زيت", "wet": "ميه", "blind": ""}.get(e, ""), Vector2(0, H * 0.80), int(34 * k), Color(1, 0.4, 0.25), HORIZONTAL_ALIGNMENT_CENTER, W)
	if race.state == "count":
		var n := ceili(race.count); t(str(n) if n <= 3 else "استعد", Vector2(0, H * 0.55), int((230 if n <= 3 else 120) * k), Color(1, 0.8, 0.25), HORIZONTAL_ALIGNMENT_CENTER, W)
	elif race.state == "wait": t("مستنيين الباقي...", Vector2(0, H * 0.5), int(60 * k), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, W)
	elif race.clock < 1.2: t("يلا!", Vector2(0, H * 0.55), int(230 * k), Color(0.4, 1, 0.45, 1.2 - race.clock), HORIZONTAL_ALIGNMENT_CENTER, W)
	if c.speed > 5 and c.global_basis.z.dot(race.lane.dir(r.s)) > 0.4: t("ارجع! الاتجاه غلط", Vector2(0, H * 0.45), int(70 * k), Color(1, 0.25, 0.15), HORIZONTAL_ALIGNMENT_CENTER, W)
	if race.mate_seat == r:
		var m := size / 2 + aim; draw_arc(m, 20 * k, 0, TAU, 24, Color(1, 1, 1, 0.9), 3 * k, true); draw_circle(m, 3.5 * k, Color(1, 0.3, 0.2))
	if race.cfg.get("fps", false): t("%d fps" % Engine.get_frames_per_second(), Vector2(50 * k, H - 24 * k), int(22 * k), Color(0.7, 1, 0.7))
static var sb: StyleBoxFlat
static func _panel() -> StyleBoxFlat:
	if not sb: sb = StyleBoxFlat.new(); sb.bg_color = Color(0.02, 0.02, 0.025, 0.55); sb.set_corner_radius_all(14)
	return sb
