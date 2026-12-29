extends Node
# When the game died the last time: tells the player, and with their leave sends us what is needed to mend it.
# No name, no account, no address: the kind of device, the graphics settings, where the game was and the end of its log.
const Boot := preload("res://ui/boot.gd")
const FINE := [1, 8, 10, 11, 15, 16]   # Android's own word for how it ended: closed by the game, the player, an installation
var code := ""                         # what our server called the report
var now := {}
var secs := 0.0
signal sent
func _init() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; name = "Reports"
func _ready() -> void:
	set_process(Boot.watched()); now = Boot.read(Boot.RUN) if Boot.watched() else {}
func _exit_tree() -> void: if Boot.watched(): DirAccess.remove_absolute(Boot.RUN)   # a proper end
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED: now.away = true; _keep()
	elif what == NOTIFICATION_APPLICATION_RESUMED: now.away = false; _keep()
func _keep() -> void: if Boot.watched() and is_inside_tree(): Boot.write(Boot.RUN, now)
func step(at: String) -> void:   # where the game is: also a line in the log
	if not Boot.watched() or str(now.get("at", "")) == at: return
	now.at = at; _look(); print("STEP %s %s" % [at, JSON.stringify(now)])
func _look() -> void:
	var m := OS.get_memory_info(); now.up = Time.get_ticks_msec() / 1000; now.free_mb = int(m.get("available", 0)) / 1048576; now.fps = int(Engine.get_frames_per_second()); _keep()
func _process(d: float) -> void:
	secs += d
	if secs > 15.0: secs = 0.0; _look()
static func died() -> bool: return Boot.watched() and FileAccess.file_exists(Boot.DIED)
static func forget() -> void: for f in [Boot.DIED, Boot.DIED_LOG]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
static func android() -> Dictionary:   # Android 11 and later remember why a game ended, also when the phone had no memory left
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"): return {}
	var c: Variant = Engine.get_singleton("AndroidRuntime").getApplicationContext(); var v: Variant = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if c == null or v == null or int(v.SDK_INT) < 30: return {}
	var am: Variant = c.getSystemService("activity"); if am == null: return {}
	var l: Variant = am.getHistoricalProcessExitReasons(c.getPackageName(), 0, 1); if l == null or int(l.size()) == 0: return {}
	var it: Variant = l.iterator(); if it == null: return {}   # not l.get(0): that is a word of the engine itself
	var e: Variant = it.next(); if e == null: return {}
	return {"reason": int(e.getReason()), "status": int(e.getStatus()), "used_mb": int(e.getRss()) / 1024, "about": str(e.getDescription()).left(200)}
static func scrub(s: String) -> String:   # names of people and addresses do not leave the computer
	s = RegEx.create_from_string("(?i)([a-z]:[\\\\/]+users[\\\\/]+|/users/|/home/)[^\\\\/\"'\\n]+").sub(s, "$1*", true)
	s = RegEx.create_from_string("\\b\\d{1,3}(\\.\\d{1,3}){3}\\b").sub(s, "ip", true)
	for q in [Prefs.d.name, Account.title]: if str(q).length() > 1: s = s.replace(str(q), "*")
	return "\n".join(Array(s.split("\n")).filter(func(l): return not l.begins_with("RESULTS")))
static func report() -> Dictionary:
	var m := OS.get_memory_info(); var b := Boot.read("res://data/build.json"); var text := scrub(FileAccess.get_file_as_string(Boot.DIED_LOG)) if FileAccess.file_exists(Boot.DIED_LOG) else ""; var set_ := {}
	for k in ["quality", "edge", "drawing", "traffic", "rivals", "up", "dmode", "sharp", "res", "gi", "frames", "full", "vsync", "handling", "car", "stage", "sky"]: if Prefs.d.has(k): set_[k] = Prefs.d[k]
	var o := {"ver": "%s.%d" % [b.get("base", ""), int(b.get("n", 0))], "os": "%s %s" % [OS.get_name(), OS.get_version()], "device": scrub(OS.get_model_name()), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(), "ram_mb": int(m.get("physical", 0)) / 1048576,
		"gpu": RenderingServer.get_video_adapter_name(), "driver": RenderingServer.get_video_adapter_api_version(), "drawing": RenderingServer.get_current_rendering_method(), "died": Boot.read(Boot.DIED), "ended": android(), "set": set_}
	var top := 1500; var end := 11000
	while true:   # the start names the graphics card, the end what went wrong
		o.log = text if text.length() <= top + end else text.left(top) + "\n...\n" + text.right(end)
		if JSON.stringify(o).to_utf8_buffer().size() < 19000 or end < 500: return o
		end -= 1000
	return o
func send() -> bool:
	var o := report()
	if int(o.ended.get("reason", 0)) in FINE: forget(); return false
	var h := HTTPRequest.new(); h.timeout = 15.0; h.use_threads = true; add_child(h)
	if h.request(preload("res://net/link.gd").server().replace("wss://", "https://").replace("ws://", "http://") + "/report", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(o)) != OK: h.queue_free(); return false
	var r: Array = await h.request_completed; h.queue_free()
	if r[0] != OK or r[1] != 200: return false   # no internet: it waits for the next start
	var j: Variant = JSON.parse_string(r[3].get_string_from_utf8()); code = str(j.get("code", "")) if j is Dictionary else ""; forget(); sent.emit(); return true
