extends Node
# The opening film on a slow device: the road is not there when the film ends. It must start again, take no key before the road is there, and end by itself when it is.
func _ready() -> void:
	AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music"); var bad := 0
	var f := Intro.new(); f.share = 0.5; add_child(f); f.begin(FontVariation.new()); var gone := [false]; f.over.connect(func(): gone[0] = true)
	await get_tree().create_timer(1.0).timeout; f.song.seek(27.5); await get_tree().create_timer(4.0).timeout
	print("second round at %.1f, picture %.1f, sound %s" % [f.t, f.pic.stream_position, f.song.playing])
	if gone[0] or f.t > 6.0 or not f.song.playing or not f.pic.is_playing() or f.pic.paused or absf(f.pic.stream_position - f.t) > 0.6: bad += 1
	var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.physical_keycode = KEY_SPACE; e.pressed = true; Input.parse_input_event(e); await get_tree().create_timer(1.0).timeout
	if gone[0]: bad += 1; print("a key ended it before the road was there")
	f.share = 1.0; await get_tree().create_timer(0.5).timeout
	if not gone[0]: bad += 1; print("still there with the road ready")
	print("FILM SLOW bad=", bad); get_tree().quit()
