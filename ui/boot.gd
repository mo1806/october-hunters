extends Node
# The very first scene: puts the small update over the game before anything of the game is loaded, then opens the menu.
# Nothing here may name a class of the game: the classes must come out of the update, not out of the old pack.
const DIR := "user://update"
static func read(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return j if j is Dictionary else {}
static func write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
static func clear() -> void:
	for f in DirAccess.get_files_at(DIR): DirAccess.remove_absolute(DIR + "/" + f)
func _ready() -> void:
	var s := read(DIR + "/state.json"); var mine := read("res://data/build.json")
	if not s.is_empty() and (not OS.has_feature("editor") or OS.get_cmdline_user_args().has("--update-test")):
		var p: String = DIR + "/" + str(s.get("file", "")).get_file(); var f := FileAccess.open(p, FileAccess.READ); var size := f.get_length() if f else 0; f = null
		# made for another full version, cut short, or the game died twice with it before the menu came: away with it
		if str(s.get("base")) != str(mine.get("base")) or size == 0 or size != int(s.get("size", -1)) or int(s.get("tries", 0)) >= 2 or int(s.get("n", 0)) <= int(mine.get("n", 0)): clear()   # the last: a download with this update already inside was put over the game
		else:
			s.tries = int(s.get("tries", 0)) + 1; write(DIR + "/state.json", s)
			if not ProjectSettings.load_resource_pack(p, true): clear()
			for q in DirAccess.get_files_at(DIR): if q != "state.json" and q != p.get_file(): DirAccess.remove_absolute(DIR + "/" + q)   # what came before it
	get_tree().change_scene_to_file.call_deferred("res://ui/main.tscn")
