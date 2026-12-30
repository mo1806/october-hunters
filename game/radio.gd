class_name Radio extends Node
# Plays the songs the player puts in the folder `Music` beside the game. Nothing is downloaded or packed with the game.
static var now: Radio
var player := AudioStreamPlayer.new()
var songs := PackedStringArray()
var at := -1                    # -1: off, the game's own music
var own: AudioStreamPlayer      # the game's music, silent while a song plays
static func folder() -> String:
	var d := OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"): d = ProjectSettings.globalize_path("res://")
	elif OS.get_name() == "macOS" and d.contains(".app/"): d = d.substr(0, d.find(".app/")).get_base_dir()
	return d.path_join("Music")
static func places() -> Array: return [folder(), ProjectSettings.globalize_path("user://Music")]
func _init(music: AudioStreamPlayer) -> void: own = music; now = self
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; add_child(player); player.bus = "Music"; player.volume_db = 2.0; player.finished.connect(func(): step(1, false)); find()
	if Prefs.d.radio != "":
		for i in songs.size(): if songs[i].get_file() == Prefs.d.radio: at = i
	if not OS.has_feature("editor") and not DirAccess.dir_exists_absolute(folder()): DirAccess.make_dir_absolute(folder())
func find() -> void:
	songs.clear()
	for d: String in places():
		if not DirAccess.dir_exists_absolute(d): continue
		var a := Array(DirAccess.get_files_at(d)); a.sort()
		for f: String in a: if f.get_extension().to_lower() in ["mp3", "ogg", "wav"] and not f.begins_with("."): songs.append(d.path_join(f))
# the player's own background song, in the menu and under the race: a file in `Music` with one of these in its name. Never packed with the game
const BACK := ["kerosene", "background", "خلفية"]
var song := false               # the background is the player's song, not the game's own loop
func back() -> void:
	for f in songs:
		var n := f.get_file().to_lower()
		if not BACK.any(func(w): return n.contains(w)): continue
		var s := open(f)
		if not s or s.get_length() < 1.0: continue
		if s is AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
		else: s.loop = true
		own.stream = s; song = true; level(false); return
func level(race: bool) -> void: own.volume_db = (-9.0 if song else -16.0) if race else (-3.0 if song else 0.0)   # a finished record is much louder than the loop, but in a race it should still be heard
static func open(f: String) -> AudioStream:
	match f.get_extension().to_lower():
		"mp3": return AudioStreamMP3.load_from_file(f)
		"ogg": return AudioStreamOggVorbis.load_from_file(f)
		"wav": return AudioStreamWAV.load_from_file(f)
	return null
func title() -> String: return songs[at].get_file().get_basename() if at >= 0 and at < songs.size() else ""
func play() -> void:
	if at < 0 or at >= songs.size(): stop(); return
	var s := open(songs[at])
	if not s: songs.remove_at(at); at = -1 if songs.is_empty() else at % songs.size(); play(); return   # not a song after all
	player.stream = s; player.play(); own.stream_paused = true
func stop() -> void: player.stop(); own.stream_paused = false
func step(n := 1, with_off := true) -> String:   # the next song; after the last one the radio is off
	if songs.is_empty(): find()
	if songs.is_empty(): return "الراديو فاضي. حط أغانيك في فولدر Music جنب اللعبة"
	at += n
	if at >= songs.size(): at = -1 if with_off else 0
	Prefs.d.radio = songs[at].get_file() if at >= 0 else ""; Prefs.save(); play(); return "الراديو: " + title() if at >= 0 else "الراديو مقفول"
