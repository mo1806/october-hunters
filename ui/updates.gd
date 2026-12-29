class_name Updates extends Node
# Small updates: a list on GitHub says what is newest, the changed files come as one small pack, ui/boot.gd lays it over the game at the next start.
signal changed
const FROM := "https://github.com/mo1806/october-hunters/releases/download/updates/"
const PAGE := "https://github.com/mo1806/october-hunters/releases/latest"
const Boot := preload("res://ui/boot.gd")
const Light := preload("res://ui/light.gd")
var state := ""      # "", "new", "full" (only a whole new version helps), "load", "ready", "bad"
var info := {}
var http := HTTPRequest.new()
var asked := false
var from := FROM
static func mine() -> Dictionary: return Boot.read("res://data/build.json")
static func label() -> String: var m := mine(); return str(m.get("base", "")) + (".%d" % int(m.n) if int(m.get("n", 0)) > 0 else "")
func _ready() -> void:
	add_child(http); http.use_threads = false;   # with a thread, giving up on a line that has gone silent waits for that line, and the whole game with it
	http.download_chunk_size = 262144; set_process(false)
	for a in OS.get_cmdline_user_args(): if OS.is_debug_build() and a.begins_with("--updates="): from = a.substr(10)
func good() -> void:   # the menu is up: the update that is in works
	var s := Boot.read(Boot.DIR + "/state.json")
	Light.fine()
	if int(s.get("tries", 0)) > 0: s.tries = 0; Boot.write(Boot.DIR + "/state.json", s)
func ask() -> void:   # once per start; without a connection nothing is said
	if asked or (OS.has_feature("editor") and from == FROM): return
	asked = true; http.download_file = ""; http.timeout = 12.0
	var here := OS.get_name() in ["Windows", "Android"]   # the others get no small updates: they only hear that there is something newer
	if http.request(from + "update-%s.json" % (OS.get_name().to_lower() if here else "android")) != OK: return
	var r: Array = await http.request_completed; var j: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else null
	if not j is Dictionary: return
	info = j; var m := mine(); var got := Boot.read(Boot.DIR + "/state.json")
	if str(info.get("base")) != str(m.get("base")): state = "full" if newer(str(info.get("base")), str(m.get("base"))) else ""
	elif int(info.get("n", 0)) <= int(m.get("n", 0)): state = ""
	elif not here: state = "full"
	else: state = "ready" if int(got.get("n", 0)) == int(info.n) and str(got.get("base")) == str(info.base) else "new"
	changed.emit()
static func newer(a: String, b: String) -> bool:   # 0.10 comes after 0.9
	var p := a.split("."); var q := b.split(".")
	for i in maxi(p.size(), q.size()):
		var x := int(p[i]) if i < p.size() else 0; var y := int(q[i]) if i < q.size() else 0
		if x != y: return x > y
	return false
func megas() -> String: var b := float(info.get("size", 0)) / 1048576.0; return "%.1f" % b if b < 10.0 else str(roundi(b))
func words() -> String:
	match state:
		"new": return "تحديث جديد • %s ميجا • نزّله" % megas()
		"full": return "نسخة جديدة كاملة %s • افتح صفحتها" % (str(info.get("base")) + (".%d" % int(info.n) if int(info.get("n", 0)) > 0 else ""))
		"load": return "التحديث بينزل… %d%%" % clampi(roundi(100.0 * http.get_downloaded_bytes() / maxf(1.0, float(info.size))), 0, 100)
		"ready": return "التحديث جاهز • اقفل وافتح" if _again() else "التحديث جاهز • اقفل اللعبة وافتحها"
		"bad": return "التحديث ما نزلش • جرّب تاني"
	return ""
func press() -> void:
	match state:
		"new", "bad": _load()
		"full": OS.shell_open(PAGE)
		"ready":
			if _again(): OS.set_restart_on_exit(true)
			get_tree().quit()
func _again() -> bool: return OS.get_name() in ["Windows", "macOS"] and FileAccess.file_exists(OS.get_executable_path().get_basename() + ".pck")
func _load() -> void:
	var name_ := str(info.get("file", "")).get_file(); var n := int(info.get("n", 0)); DirAccess.make_dir_recursive_absolute(Boot.DIR); var part := Boot.DIR + "/new.part"
	state = "load"; set_process(true); changed.emit(); http.timeout = 0.0; http.download_file = part
	var ok := name_.get_extension() == "pck" and http.request(from + name_) == OK
	if ok: ok = await _come()
	http.download_file = ""; set_process(false)
	if ok: ok = FileAccess.get_sha256(part) == str(info.get("sha256", "-"))
	if ok:   # the pack in use stays open until the game ends, so the new one gets a name of its own
		ok = DirAccess.rename_absolute(part, Boot.DIR + "/" + name_) == OK
		if ok: Boot.write(Boot.DIR + "/state.json", {"base": info.base, "n": n, "file": name_, "size": int(info.size), "tries": 0})
	elif FileAccess.file_exists(part): DirAccess.remove_absolute(part)
	state = "ready" if ok else "bad"; changed.emit()
const PATIENCE := 40.0          # seconds without one new byte: the line is dead
func _come() -> bool:   # waits for the file, but not for ever
	var got := []; var hear := func(result: int, answer: int, _h: PackedStringArray, _b: PackedByteArray) -> void: got.append(result == HTTPRequest.RESULT_SUCCESS and answer == 200)
	http.request_completed.connect(hear); var had := -1; var quiet := 0.0
	while got.is_empty() and quiet < PATIENCE:
		await get_tree().process_frame
		var now := http.get_downloaded_bytes(); quiet = quiet + minf(get_process_delta_time(), 0.25) if now == had else 0.0; had = now
	http.request_completed.disconnect(hear)
	if got.is_empty(): http.cancel_request(); return false
	return got[0]
var tick := 0.0
func _process(d: float) -> void:
	tick += d
	if tick > 0.25: tick = 0.0; changed.emit()
