extends Node
# The very first scene: puts the small updates over the game before anything of the game is loaded, then opens the menu.
# Nothing here may name a class of the game: the classes must come out of the updates, not out of the old pack.
# This file itself only changes with a whole new version.
const DIR := "user://update"
const RUN := "user://running.json"    # there while the game runs; still there at the next start = it died (ui/reports.gd tells us about it)
const DIED := "user://died.json"
const DIED_LOG := "user://died.log"
static var own := 0   # the number of the whole game itself. Once the updates are over it, data/build.json gives theirs
static func read(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return j if j is Dictionary else {}
static func write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
static func clear() -> void:
	for f in DirAccess.get_files_at(DIR): DirAccess.remove_absolute(DIR + "/" + f)
static func packs(s: Dictionary) -> Array: var a: Variant = s.get("packs", []); return a if a is Array else []   # oldest first: [{n, file, size}]
static func watched() -> bool: return not OS.has_feature("editor") or OS.get_cmdline_user_args().has("--crash-test")
static func good_file(q: Variant) -> bool:   # there and not cut short
	if not q is Dictionary: return false
	var f := FileAccess.open(DIR + "/" + str(q.get("file", "")).get_file(), FileAccess.READ); return f != null and f.get_length() > 0 and f.get_length() == int(q.get("size", -1))
static func mark() -> void:   # did the last run end by itself?
	var was := read(RUN)
	if not was.is_empty() and not was.get("away", false):   # away: a phone may close a game nobody is looking at
		was.times = int(read(DIED).get("times", 0)) + 1; write(DIED, was); var logs := Array(DirAccess.get_files_at("user://logs")).filter(func(f): return f != "godot.log"); logs.sort()
		if logs: DirAccess.copy_absolute("user://logs/" + logs[-1], DIED_LOG)   # the newest of the old ones is the log of that run
	write(RUN, {"at": "start", "t": int(Time.get_unix_time_from_system())})
func _ready() -> void:
	if watched(): mark()
	var s := read(DIR + "/state.json"); var mine := read("res://data/build.json"); own = int(mine.get("n", 0))
	if not s.is_empty() and (not OS.has_feature("editor") or OS.get_cmdline_user_args().has("--update-test")):
		var list := packs(s)
		# made for another full version, cut short, or the game died twice with it before the menu came: away with it
		if str(s.get("base")) != str(mine.get("base")) or list.is_empty() or not list.all(good_file) or int(s.get("tries", 0)) >= 2 or int(s.get("n", 0)) <= int(mine.get("n", 0)): clear()   # the last: a download with this update already inside was put over the game
		else:
			s.tries = int(s.get("tries", 0)) + 1; write(DIR + "/state.json", s); var used := ["state.json"]
			for q in list:   # each holds only what changed since the one before it
				used.append(str(q.file).get_file())
				if int(q.n) > int(mine.get("n", 0)) and not ProjectSettings.load_resource_pack(DIR + "/" + used[-1], true): clear(); break
			for f in DirAccess.get_files_at(DIR): if not f in used: DirAccess.remove_absolute(DIR + "/" + f)
	get_tree().change_scene_to_file.call_deferred("res://ui/main.tscn")
