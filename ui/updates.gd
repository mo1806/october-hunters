class_name Updates extends Node
# Small updates: a list on GitHub names one small pack for each update, holding only what changed since the update before it.
# The game fetches the ones it does not have; ui/boot.gd lays them over the game, in order, at the next start.
signal changed
const FROM := "https://github.com/mo1806/october-hunters/releases/download/updates/"
const PAGE := "https://github.com/mo1806/october-hunters/releases/latest"
const Boot := preload("res://ui/boot.gd")
const Light := preload("res://ui/light.gd")
var state := ""      # "", "new", "full" (only a whole new version helps), "load", "ready", "bad"; "apk", "apk_load", "apk_here", "apk_bad": the whole version, fetched by the game itself (Android)
var info := {}
var http := HTTPRequest.new()
var asked := false
var todo := []      # the packs still to fetch
var done := 0       # bytes of them that are here
var from := FROM
static func mine() -> Dictionary: return Boot.read("res://data/build.json")
static func label() -> String: var m := mine(); return str(m.name) if m.has("name") else str(m.get("base", "")) + (".%d" % int(m.n) if int(m.get("n", 0)) > 0 else "")   # name: computers get 0.7 as a small update over their 0.6
func _ready() -> void:
	add_child(http); http.use_threads = false;   # with a thread, giving up on a line that has gone silent waits for that line, and the whole game with it
	http.download_chunk_size = 262144; set_process(false)
	for a in OS.get_cmdline_user_args(): if OS.is_debug_build() and a.begins_with("--updates="): from = a.substr(10)
func good() -> void:   # the menu is up: the update that is in works
	var had := Boot.read(CARD)
	if had.has("sha256") and _apk_done(): for f in [APK, CARD]: DirAccess.remove_absolute(f)   # it is installed: its file only takes room
	var s := Boot.read(Boot.DIR + "/state.json")
	Light.fine()
	if int(s.get("tries", 0)) > 0: s.tries = 0; Boot.write(Boot.DIR + "/state.json", s)
static func family() -> String:   # the Mac app is made from the Windows files, the iPhone app from the Android ones
	return {"macOS": "windows", "iOS": "android"}.get(OS.get_name(), OS.get_name().to_lower())
static func newer(a: String, b: String) -> bool:   # is version a newer than b? 0.10 comes after 0.9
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
	if _apk_wanted(): state = "apk_here" if _apk_whole() else "apk"
	elif str(info.get("base")) != str(m.get("base")): state = "full" if newer(str(info.get("base")), str(m.get("base"))) else ""
	elif int(info.get("n", 0)) <= int(m.get("n", 0)): state = ""
	else: state = "ready" if int(got.get("n", 0)) == int(info.n) and str(got.get("base")) == str(info.base) else "new"
	changed.emit()
# ---------- the whole version from inside the game (Android) ----------
# The list says where the newest whole version is ("whole") and which one is at least needed ("need": for what no small update can
# bring, such as the permission for the microphone). The phone itself asks its owner before anything is installed; coins and cars stay.
const HERE := "user://whole"     # apart from the small ones: at every start ui/boot.gd throws out what it does not know there
const APK := HERE + "/october.apk"
const CARD := HERE + "/whole.json"
static var play_phone := false   # tests
func _phone() -> bool: return OS.get_name() == "Android" or play_phone
func _whole() -> Dictionary: var w: Variant = info.get("whole"); return w if w is Dictionary and str(w.get("file", "")).get_extension() == "apk" and int(w.get("size", 0)) > 0 else {}
func _apk_wanted() -> bool:
	var m := mine(); var w := _whole()
	if not _phone() or w.is_empty(): return false
	if str(info.get("base")) != str(m.get("base")): return newer(str(info.get("base")), str(m.get("base")))
	return Boot.own < int(info.get("need", 0)) and int(w.get("n", 0)) >= int(info.need) and int(info.get("n", 0)) <= int(m.get("n", 0))   # the small ones first: they are quick
static var self_ := false         # tests
func _apk_self() -> bool: return self_ or Boot.own > 0 or str(mine().get("base")) != "0.6"   # the first 0.6 was made without the right to install: there the browser has to fetch it, once
func _size(f: String) -> int: var a := FileAccess.open(f, FileAccess.READ); return a.get_length() if a else 0
func _apk_whole() -> bool: return _size(APK) == int(_whole().size) and Boot.read(CARD).get("sha256") == str(_whole().get("sha256", "-"))
func _apk_press() -> void:
	if not _apk_self(): OS.shell_open(str(_whole().url)); return
	if state == "apk_here": _apk_open(); return
	var w := _whole(); DirAccess.make_dir_recursive_absolute(HERE); var had := Boot.read(CARD)
	if had.get("of") != w.get("sha256"): DirAccess.remove_absolute(APK); Boot.write(CARD, {"of": w.sha256})   # a part of another version is of no use
	var left := int(w.size) - _size(APK); var d := DirAccess.open(HERE)
	if d and d.get_space_left() > 0 and d.get_space_left() < left * 2 + 100000000: state = "apk_room"; changed.emit(); return   # the phone needs as much again to install it
	state = "apk_load"; all_ = int(w.size); set_process(true); http.timeout = 0.0; var url := str(w.url) if from == FROM else from + str(w.file)
	for go in 6:   # a phone changes its network, or the line breaks: go on from where it stopped
		done = _size(APK)
		if done >= all_: break
		http.download_file = APK; http.keep_partial_download = true; http.append_to_download_file = done > 0   # a server that begins at the start again (200) makes the engine do the same
		if http.request(url, ["Range: bytes=%d-" % done] if done > 0 else []) != OK: break
		var got := []; var hear := func(result: int, answer: int, _h: PackedStringArray, _b: PackedByteArray) -> void: got.assign([result, answer])
		http.request_completed.connect(hear, CONNECT_ONE_SHOT); var last := -1; var quiet := 0.0
		while got.is_empty() and quiet < PATIENCE:
			await get_tree().process_frame
			var now := http.get_downloaded_bytes(); quiet = quiet + minf(get_process_delta_time(), 0.25) if now == last else 0.0; last = now
		if http.request_completed.is_connected(hear): http.request_completed.disconnect(hear)
		if got.is_empty(): http.cancel_request()
		if got.size() and int(got[1]) >= 400: DirAccess.remove_absolute(APK); break   # what came is a page that says no
		if _size(APK) < all_: await get_tree().create_timer(1.5).timeout
	set_process(false); http.download_file = ""; http.keep_partial_download = false; http.append_to_download_file = false; var good_ := _size(APK) == all_
	if good_ and FileAccess.get_sha256(APK) != str(w.sha256): good_ = false; DirAccess.remove_absolute(APK)
	if good_: Boot.write(CARD, {"of": w.sha256, "sha256": w.sha256, "n": int(w.get("n", 0)), "base": str(info.base)})
	state = "apk_here" if good_ else "apk_bad"; changed.emit()
	if good_: _apk_open()
func _apk_done() -> bool: var h := Boot.read(CARD); var b := str(mine().get("base")); return newer(b, str(h.get("base", "0"))) or b == str(h.get("base")) and int(h.get("n", 1 << 30)) <= Boot.own
func _apk_open() -> void:   # Android shows its own question: install this update?
	if play_phone: print("UPD opens ", APK); return
	OS.shell_open(ProjectSettings.globalize_path(APK))
func megas() -> String: var b: float = todo.reduce(func(x, q): return x + float(q.get("size", 0)), 0.0) / 1048576.0; return "%.1f" % maxf(b, 0.1) if b < 10.0 else str(roundi(b))
func words() -> String:
	match state:
		"new": return "تحديث جديد • %s ميجا • نزّله" % megas()
		"full": return "نسخة جديدة كاملة %s • افتح صفحتها" % str(info.get("base"))
		"load": return "التحديث بينزل… %d%%" % clampi(roundi(100.0 * (done + http.get_downloaded_bytes()) / maxf(1.0, float(all_))), 0, 100)
		"ready": return "التحديث جاهز • اقفل وافتح" if _again() else "التحديث جاهز • اقفل اللعبة وافتحها"
		"bad": return "التحديث ما نزلش • جرّب تاني"
		"apk": return "نسخة كاملة %s • %d ميجا • نزّلها" % [str(info.get("base")) + (".%d" % int(_whole().n) if int(_whole().get("n", 0)) > 0 else ""), int(_whole().size) / 1048576]
		"apk_load": return "النسخة بتنزل… %d%% • خليك في اللعبة" % clampi(int(100.0 * (done + http.get_downloaded_bytes()) / maxf(1.0, float(all_))), 0, 100)
		"apk_here": return "النسخة نزلت • دوس سطّبها"
		"apk_bad": return "النت قطع • دوس يكمّل من مكانه"
		"apk_room": return "محتاجة مكان فاضي %.1f جيجا • فضّي وجرّب" % ((2.0 * (int(_whole().size) - _size(APK)) + 1e8) / 1e9)
	return ""
func press() -> void:
	match state:
		"new", "bad": _load()
		"full": OS.shell_open(PAGE)
		"apk", "apk_here", "apk_bad", "apk_room": _apk_press()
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
