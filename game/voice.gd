class_name Voice extends Node3D
# The sounds of one car: engine by revs and load, tyres, wind, nitro. Samples are made by tools/make_sounds.py.
var car: Car
var mine := true                # the listener sits in this one
var eng: Array[AudioStreamPlayer3D] = []
var skid := AudioStreamPlayer3D.new()
var wind := AudioStreamPlayer3D.new()
var gas := AudioStreamPlayer3D.new()
var load_ := 0.0
var mixer                       # the engine and exhaust from the workshop (visual/motor.gd)
const LOOPS := ["eng_four_low", "eng_four_high", "eng_six_low", "eng_six_high", "eng_turbo_low", "eng_turbo_high", "eng_ev_low", "eng_ev_high", "skid", "wind", "nitro", "city", "music", "siren", "rain"]
static func sound(n: String) -> AudioStream:
	var f := "res://assets/sound/%s.wav" % n
	if not ResourceLoader.exists(f): return null
	var a: AudioStreamWAV = load(f)
	if n in LOOPS and a.loop_mode == AudioStreamWAV.LOOP_DISABLED: a.loop_mode = AudioStreamWAV.LOOP_FORWARD; a.loop_begin = 0; a.loop_end = int(a.get_length() * a.mix_rate)
	return a
func _ready() -> void:
	var k: String = car.spec.get("sound", "four")
	for n in ["_low", "_high"]:
		var p := AudioStreamPlayer3D.new(); p.stream = sound("eng_" + k + n); eng.append(p)
	for p in eng + [skid, wind, gas]: add_child(p); p.unit_size = 9.0 if mine else 5.0; p.max_distance = 220; p.volume_db = -60; p.attenuation_filter_cutoff_hz = 12000; p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED if mine else AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP; p.bus = "Cars"
	skid.stream = sound("skid"); wind.stream = sound("wind"); gas.stream = sound("nitro")
	for p in eng + [skid, wind, gas]:
		if p.stream: p.play(randf() * 0.5)
	car.shifted.connect(func(): load_ *= 0.2)
	if mine and car.has_meta("custom"):
		mixer = preload("res://visual/motor.gd").new(); mixer.connect_to(self, eng, car.get_meta("custom"), car.spec); car.shifted.connect(func(): mixer.release(car.rpm / car.spec.redline))
		for p in eng: p.play()
static func whirr(eng: Array, x: float, gas_: float) -> void:   # an electric motor: silent when it stands, a rising whistle under load
	var g := smoothstep(0.0, 0.06, x) * (0.22 + 0.50 * gas_) * (0.5 + 0.5 * x)
	eng[0].volume_db = linear_to_db(maxf(0.0008, g)); eng[0].pitch_scale = 0.35 + 2.0 * x; eng[1].volume_db = linear_to_db(maxf(0.0008, g * x * 0.55)); eng[1].pitch_scale = 0.35 + 1.5 * x
func db(x: float) -> float: return linear_to_db(clampf(x, 0.0008, 2.0))
func _process(d: float) -> void:
	var x: float = car.rpm / car.spec.redline; load_ = lerpf(load_, car.throttle if not car.remote else 0.8, 1.0 - exp(-d * 10.0)); var g := (0.50 + 0.50 * load_) * (0.45 + 0.55 * x) * (0.75 if mine else 0.7); var m := smoothstep(0.35, 0.68, x)
	eng[0].volume_db = db(g * sqrt(1.0 - m)); eng[1].volume_db = db(g * sqrt(m)); eng[0].pitch_scale = clampf(car.rpm / 2200.0, 0.35, 3.5); eng[1].pitch_scale = clampf(car.rpm / 5200.0, 0.3, 2.0)
	if car.spec.get("kind", "") == "e": whirr(eng, x, load_)
	elif mixer: mixer.process(eng, car.rpm, car.spec.redline, load_, d)
	skid.volume_db = db(car.skid * 0.5); skid.pitch_scale = lerpf(0.85, 1.15, clampf(absf(car.speed) / 50, 0, 1)); wind.volume_db = db(pow(clampf(absf(car.speed) / 65.0, 0, 1), 1.8) * 0.55 if mine else 0.0); gas.volume_db = db(0.4 if car.nitro_on else 0.0)
