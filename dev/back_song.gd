extends Node
# A song of the player's own as the background: found by its name, loops, louder in the menu than in a race; without one the game's loop stays. Headless, needs a HOME of its own.
var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void: bad += int(not v); print("ok   " if v else "FAIL ", n, " ", "" if v else x)
func _ready() -> void:
	Prefs.save_off = true; var d := ProjectSettings.globalize_path("user://Music"); DirAccess.make_dir_recursive_absolute(d); var f := d.path_join("My Kerosene (test).wav"); DirAccess.remove_absolute(f)
	var a := AudioStreamPlayer.new(); a.stream = Voice.sound("music"); var own := a.stream; var r := Radio.new(a); add_child(r); add_child(a); r.back(); ok("no song: the game's own", a.stream == own and not r.song); r.level(true); ok("its old level", a.volume_db == -16.0)
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; var b := PackedByteArray(); b.resize(22050 * 4); w.data = b; w.save_to_wav(f); r.queue_free(); await get_tree().process_frame
	var m: Node = load("res://ui/main.tscn").instantiate(); add_child(m)
	while not m.music.is_inside_tree(): await get_tree().process_frame   # the menu is built over several frames
	r = Radio.now
	ok("the song is the background", r.song and m.music.stream is AudioStreamWAV and absf(m.music.stream.get_length() - 2.0) < 0.05 and m.music.stream != own); ok("it repeats", m.music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and m.music.stream.loop_end == 44100, m.music.stream.loop_end); ok("menu level", m.music.volume_db == -3.0, m.music.volume_db); r.level(true); ok("race level", m.music.volume_db == -9.0)
	DirAccess.remove_absolute(f); print("BACK bad=", bad); get_tree().quit()
