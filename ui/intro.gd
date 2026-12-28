class_name Intro extends CanvasLayer
# The opening film: visual/film/film.ogv (silent) with visual/film/mix.wav (all of its sound), and the name drawn
# over the last shot. It needs nothing of the world and plays while the world is still being built.
# 120 beats a minute, one beat = 0.5 s. The sound leads, the picture follows it.
signal over               # the film is gone
signal calm               # the screen is black for half a second: the time for heavy work
signal wake               # nearly over: let the menu behind draw its first picture under the standing name
const LONG := 29.0        # the last picture stands from here
const BLACK := 23.5
const NAME := 24.0
const CUTS := [4.0, 7.0, 9.0, 11.5, 15.0, 18.0, 20.0, 24.0]
const HITS := [9.08, 13.0, 17.0]   # the egg, the doors, the lightning
var t := 0.0
var ready_ := false       # the game behind is ready
var share := -1.0         # how far it is, below zero: nothing to wait for
var done := false
var told := false
var woke := false
var hurry := false        # somebody pressed a key
var drift := 0.0          # the farthest the picture has been from the sound
var song := AudioStreamPlayer.new()
var back := ColorRect.new()
var pic := VideoStreamPlayer.new()
var copy := BackBufferCopy.new()
var post := ColorRect.new()
var title := preload("res://visual/film/wordmark.gd").new()
var low := Label.new()
var bar := ProgressBar.new()
var lens := ShaderMaterial.new()

func begin(font: Font) -> void:
	layer = 20; process_mode = PROCESS_MODE_ALWAYS; back.color = Color.BLACK
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	for c: Node in [back, pic, copy, post, title, low, bar]: add_child(c)
	for c: Control in [back, post, title]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_STOP
	lens.shader = load("res://visual/film/look.gdshader"); post.material = lens
	pic.expand = true; pic.volume = 0.0; pic.stream = load("res://visual/film/film.ogv")
	title.start(font); low.text = "صيادين أكتوبر"; low.add_theme_font_override("font", font); low.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; low.add_theme_color_override("font_color", Color("fff1d8")); low.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	bar.max_value = 1.0; bar.show_percentage = false; bar.hide()
	var s0 := StyleBoxFlat.new(); s0.bg_color = Color(1, 1, 1, 0.16); s0.set_corner_radius_all(4); var s1 := StyleBoxFlat.new(); s1.bg_color = Color("ffc315"); s1.set_corner_radius_all(4); bar.add_theme_stylebox_override("background", s0); bar.add_theme_stylebox_override("fill", s1)
	song.bus = "Music"; song.stream = load("res://visual/film/mix.wav"); song.volume_db = -2.0; add_child(song)
	_show(); pic.play(); song.play()
func _input(e: InputEvent) -> void:
	if done: return
	get_viewport().set_input_as_handled()   # the menu that is built behind must not hear anything
	if t < 0.4 or hurry or e.is_echo(): return
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton or e is InputEventScreenTouch) and e.is_pressed():
		hurry = not (e is InputEventKey and e.physical_keycode == KEY_F11)
func _process(d: float) -> void:
	if done: return
	t += d
	if song.playing:   # a held frame must not leave the picture behind
		var s := song.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(s - t) > 0.06: t = s
		else: t += (s - t) * 0.1
	_follow()
	if hurry or (woke and told and t >= LONG + 0.3): end(); return
	_show()
	if t > LONG + 0.05 and ready_ and not woke: woke = true; wake.emit()   # its first drawing holds the frame, and now nothing moves
	if t > BLACK + 0.06 and not told: told = true; calm.emit()
func _follow() -> void:
	if t >= LONG: pic.paused = true; return   # never to its very end: the player would take the picture away
	var off := t - pic.stream_position; drift = maxf(drift, absf(off))
	if absf(off) > 0.5: pic.stream_position = t; pic.speed_scale = 1.0
	else: pic.speed_scale = clampf(1.0 + off * 3.0, 0.5, 2.0) if absf(off) > 0.02 else 1.0
func end() -> void:
	if done: return
	done = true; set_process(false)
	if not told: told = true; calm.emit()
	pic.stop()
	for c: CanvasItem in [pic, copy, post, title, low, bar]: c.hide()
	over.emit()
	var tw := create_tween().set_parallel(); tw.tween_property(back, "modulate:a", 0.0, 0.55).set_delay(0.12); tw.tween_property(song, "volume_db", -50.0, 0.5); tw.chain().tween_callback(queue_free)
static func after(x: float, w: float) -> float: return exp(-x / w) if x >= 0.0 else 0.0
func _show() -> void:
	var z := Vector2(get_viewport().get_visible_rect().size); var punch := 0.0; var flash := 0.0; var k := minf(z.x / 1920.0, z.y / 1080.0); var v := t - NAME
	for c in CUTS: punch += 0.55 * after(t - c, 0.09); flash += 0.10 * after(t - c, 0.05)
	for c in HITS: punch += 0.8 * after(t - c, 0.13)
	if v >= 0.0: punch += 0.7 * after(v, 0.2); flash += 0.5 * after(v, 0.11)
	var full := maxf(z.x / 1344.0, z.y / 768.0) * (1.0 + 0.02 * minf(punch, 1.2)); pic.size = Vector2(1344, 768) * full; pic.position = (z - pic.size) * 0.5   # fills any screen
	lens.set_shader_parameter("clock", t); lens.set_shader_parameter("punch", punch); lens.set_shader_parameter("flash", flash); lens.set_shader_parameter("fade", 0.0 if t >= BLACK and v < 0.0 else smoothstep(0.0, 0.9, t)); lens.set_shader_parameter("calm", 0.62 * smoothstep(0.05, 0.9, v)); lens.set_shader_parameter("dot_size", Vector2(full, full) / z)
	title.update_at(v if v >= 0.0 else -1.0); low.visible = v > 0.9; bar.visible = v > 2.4 and not ready_ and share >= 0.0
	if low.visible: low.add_theme_font_size_override("font_size", int(54 * k)); low.add_theme_constant_override("outline_size", int(8 * k)); low.size = Vector2(z.x, 90 * k); low.position = Vector2(0, z.y * 0.5 + 296 * k); low.modulate.a = smoothstep(0.9, 1.6, v)
	if bar.visible: bar.size = Vector2(620, 7) * k; bar.position = Vector2(z.x * 0.5 - 310 * k, z.y * 0.5 + 384 * k); bar.value = share; bar.modulate.a = smoothstep(2.4, 3.0, v)
