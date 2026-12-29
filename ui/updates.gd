class_name Updates extends Node
# Small updates: a list on GitHub names one small pack for each update, holding only what changed since the update before it.
# The game fetches the ones it does not have; ui/boot.gd lays them over the game, in order, at the next start.
signal changed
const FROM := "https://github.com/mo1806/october-hunters/releases/download/updates/"
const PAGE := "https://github.com/mo1806/october-hunters/releases/latest"
const Boot := preload("res://ui/boot.gd")
const Light := preload("res://ui/light.gd")
var state := ""      # "", "new", "full" (only a whole new version helps), "load", "ready", "bad"
var info := {}
var http := HTTPRequest.new()
var asked := false
var todo := []      # the packs still to fetch
var done := 0       # bytes of them that are here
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
static func family() -> String:   # the Mac app is made from the Windows files, the iPhone app from the Android ones
	return {"macOS": "windows", "iOS": "android"}.get(OS.get_name(), OS.get_name().to_lower())
static func whole_new(a: String, b: String) -> bool:   # is version a newer than b? 0.10 comes after 0.9
	var x := a.split("."); var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0; var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false
func _missing() -> void:
	todo = []; done = 0
	for q in Boot.packs(info): if int(q.get("n", 0)) > Boot.own and not Boot.good_file(q): todo.append(q)
func ask() -> void:   # once per start; without a connection nothing is said
	if asked or (OS.has_feature("editor") and from == FROM): return
	asked = true; http.download_file = ""; http.timeout = 12.0
	if http.request(from + "update-%s.json" % family()) != OK: return
	var r: Array = await http.request_completed; var j: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else null
	if not j is Dictionary: return
	info = j; _missing(); var m := mine(); var got := Boot.read(Boot.DIR + "/state.json")
	if str(info.get("base")) != str(m.get("base")): state = "full" if whole_new(str(info.get("base")), str(m.get("base"))) else ""
	elif int(info.get("n", 0)) <= int(m.get("n", 0)): state = ""
	else: state = "ready" if int(got.get("n", 0)) == int(info.n) and str(got.get("base")) == str(info.base) else "new"
	changed.emit()
func megas() -> String: var b: float = todo.reduce(func(x, q): return x + float(q.get("size", 0)), 0.0) / 1048576.0; return "%.1f" % maxf(b, 0.1) if b < 10.0 else str(roundi(b))
func words() -> String:
	match state:
		"new": return "تحديث جديد • %s ميجا • نزّله" % megas()
		"full": return "نسخة جديدة كاملة %s • افتح صفحتها" % str(info.get("base"))
		"load": return "التحديث بينزل… %d%%" % clampi(roundi(100.0 * (done + http.get_downloaded_bytes()) / maxf(1.0, float(all_))), 0, 100)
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
var all_ := 1
func _load() -> void:
	DirAccess.make_dir_recursive_absolute(Boot.DIR); var part := Boot.DIR + "/new.part"; _missing(); all_ = 0
	for q in todo: all_ += int(q.get("size", 0))
	state = "load"; set_process(true); changed.emit(); http.timeout = 0.0; var ok := not Boot.packs(info).is_empty()
	for q in todo:
		var name_ := str(q.get("file", "")).get_file(); http.download_file = part
		ok = name_.get_extension() == "pck" and http.request(from + name_) == OK
		if ok: ok = await _come()
		http.download_file = ""
		if ok: ok = FileAccess.get_sha256(part) == str(q.get("sha256", "-"))
		if ok: ok = DirAccess.rename_absolute(part, Boot.DIR + "/" + name_) == OK   # every pack has a name of its own; the ones in use are not touched
		elif FileAccess.file_exists(part): DirAccess.remove_absolute(part)
		if not ok: break   # what did come stays for the next press
		done += int(q.size)
	set_process(false); var list := Boot.packs(info).filter(func(q): return int(q.n) > Boot.own)   # all of them, also those that were here before
	if ok: Boot.write(Boot.DIR + "/state.json", {"base": info.base, "n": int(info.n), "packs": list, "tries": 0})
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
