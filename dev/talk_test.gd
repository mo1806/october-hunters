extends Node
# The voice itself, without a network: how good it is after packing, what lost and broken packets do, how much time it costs. --mic: listens to the real microphone for three seconds and prints how loud it is.
const Talk := preload("res://net/talk.gd")
var bad := 0
func ok(what: String, yes: bool, more := "") -> void: bad += int(not yes); print("TALK %s %s %s" % ["ok  " if yes else "FAIL", what, more])
func voice(n: int) -> PackedFloat32Array:   # something like a vowel: a low tone with its overtones, swelling
	var x := PackedFloat32Array(); x.resize(n)
	for i in n: var t := float(i) / Talk.RATE; x[i] = (sin(t * TAU * 140) * 0.5 + sin(t * TAU * 700) * 0.25 + sin(t * TAU * 1200) * 0.15 + sin(t * TAU * 2600) * 0.06) * (0.35 + 0.25 * sin(t * TAU * 3))
	return x
func _ready() -> void:
	Talk.tables(); var x := voice(Talk.FRAME * 50); var st := {}; var packs := []; var t := Time.get_ticks_usec()
	for i in 50: packs.append(Talk.squeeze(x.slice(i * Talk.FRAME, (i + 1) * Talk.FRAME), i, st))
	var te := (Time.get_ticks_usec() - t) / 50000.0; t = Time.get_ticks_usec(); var outs := packs.map(func(b): return Talk.spread(b)); var td := (Time.get_ticks_usec() - t) / 50000.0
	var noise := func(skip: int) -> float:
		var s := 0.0; var e := 0.0
		for i in range(2, 50):
			if i == skip: continue
			for q in Talk.FRAME: var a := x[i * Talk.FRAME + q]; s += a * a; e += pow(a - outs[i][q].x, 2)
		return 10.0 * log(s / e) / log(10.0)
	ok("quality", noise.call(-1) > 20.0, "%.1f dB" % noise.call(-1)); ok("size", packs[0].size() == 324)
	ok("alone", Talk.spread(packs[30]) == outs[30], "a packet needs none of the ones before it")
	ok("time", (te + 4 * td) < 12.0, "packing %.2f ms, unpacking %.2f ms, for each 40 ms" % [te, td])
	for b in [PackedByteArray(), PackedByteArray([1, 2, 3]), packs[0].slice(0, 323)]: ok("broken", Talk.spread(b).is_empty())
	var w: PackedByteArray = packs[0].duplicate(); w[1] = 200; ok("wrong step", Talk.spread(w).is_empty())
	for z in 300: w = Crypto.new().generate_random_bytes(324); Talk.spread(w)
	ok("rubbish", true, "300 packets of noise")
	for rate in [48000, 44100, 16000, 8000]:   # the ear at every speed a microphone may have
		var ear := Talk.Ear.new(); var n := 0; var quiet := PackedVector2Array(); quiet.resize(rate); for i in rate: var s := randf_range(-0.001, 0.001); quiet[i] = Vector2(s, s)
		n = ear.hear(quiet, rate).size(); ok("silence at %d" % rate, n == 0, "%d frames" % n)
		var tone := PackedVector2Array(); tone.resize(rate); for i in rate: var s := sin(float(i) / rate * TAU * 300) * 0.1; tone[i] = Vector2(s, s)
		var f := ear.hear(tone, rate); var turns := 0; var all := PackedFloat32Array(); for q in f.slice(2): all.append_array(q)
		for i in range(1, all.size()): turns += int(all[i - 1] < 0 and all[i] >= 0)
		var hz := turns / (float(all.size()) / Talk.RATE); ok("speech at %d" % rate, f.size() >= 24 and f.size() <= 26 and absf(hz - 300) < 6, "%d frames, %.0f Hz" % [f.size(), hz])
	ok("distance", Talk.share(10) == 1.0 and Talk.share(50) > 0.3 and Talk.share(50) < 0.6 and Talk.share(100) == 0.0 and Talk.share(150) == 0.0, "50 m: %.2f" % Talk.share(50))
	if OS.get_cmdline_user_args().has("--mic"):
		print("TALK devices ", AudioServer.get_input_device_list()); ProjectSettings.set_setting("audio/driver/enable_input", true); var e := AudioServer.set_input_device_active(true); if OS.get_cmdline_user_args().has("--other"): AudioServer.input_device = AudioServer.get_input_device_list()[2]; print("TALK now ", AudioServer.input_device)
		var top := 0.0; var n := 0; var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 3000:
			await get_tree().process_frame; var m := AudioServer.get_input_frames_available()
			if m > 0: n += m; for v in AudioServer.get_input_frames(m): top = maxf(top, absf(v.x))
		AudioServer.set_input_device_active(false); ok("microphone", e == OK and n > 0, "start %d, %d frames in 3 s at %d, loudest %.4f" % [e, n, AudioServer.get_input_mix_rate(), top])
	print("TALK bad=", bad); get_tree().quit()
