extends Node
# The leaderboards: what the server knows, and our own records on their way to it. A record made without the internet waits in a file.
# A board: key -> [[name, value, car]...], the best first. Always loaded by its path.
signal changed
const CACHE := "user://boards.json"
const WAIT := "user://records_wait.json"
const LOW := ["react", "drag201", "drag402"]     # less is better; so it is for every race:N
static var boards := {}
static var wait: Array = []                      # {rid, who, board, val, car}
var acc: Node
var busy := false
var asked := -1e9
static func low(b: String) -> bool: return LOW.has(b) or b.begins_with("race:")
static func _file(p: String) -> Variant: return JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
static func _write(p: String, v: Variant) -> void:
	if Account.quiet(): return
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(v)); f.close()
static func clean(d: Variant) -> Dictionary:     # only what can be shown
	var o := {}
	if d is Dictionary:
		for k in d:
			if d[k] is Array: o[str(k)] = d[k].filter(func(q): return q is Array and q.size() == 3 and q[0] is String and (q[1] is float or q[1] is int) and q[2] is String)
	return o
func _init(a: Node) -> void:
	acc = a; process_mode = Node.PROCESS_MODE_ALWAYS; boards = clean(_file("res://data/boards.json")); boards.merge(clean(_file(CACHE)), true)
	var w: Variant = _file(WAIT); wait = w.filter(func(q): return q is Dictionary and q.has_all(["rid", "who", "board", "val", "car"])) if w is Array else []
static func shown(b: String) -> Array:           # with our own that the server has not heard of yet
	var a: Array = boards.get(b, []).duplicate()
	for q in wait: if q.board == b: a.append([q.who, q.val, q.car])
	a.sort_custom(func(x, y): return x[1] < y[1] if low(b) else x[1] > y[1])
	if b != "react":                             # everybody once; reactions are listed one by one
		var had := {}; var o := []
		for q in a: if not had.has(q[0]): had[q[0]] = true; o.append(q)
		a = o
	return a.slice(0, 10)
func add(b: String, v: float, car: String) -> void:
	if Account.title == "" or not is_finite(v): return
	wait.append({"rid": "%08x%08x" % [randi(), randi()], "who": Account.title, "board": b, "val": snappedf(v, 0.001), "car": car}); wait = wait.slice(-200); _write(WAIT, wait); changed.emit(); send.call_deferred()
func send() -> void:
	if busy: return
	var mine := wait.filter(func(q): return q.who == Account.title).slice(0, 20)
	if mine.is_empty() or Account.token == "": return
	busy = true; var r: Array = await acc._ask(HTTPClient.METHOD_POST, "/record", {"list": mine.map(func(q): return {"rid": q.rid, "board": q.board, "val": q.val, "car": q.car})}); busy = false
	if r[0] != 200: return                       # no internet, or a server that does not know boards yet: next time
	var gone := mine.map(func(q): return q.rid); wait = wait.filter(func(q): return not gone.has(q.rid)); _write(WAIT, wait); _take(r[1])
	if wait.any(func(q): return q.who == Account.title): send()
func ask() -> void:                              # whenever the menu opens, but not more than once in half a minute
	if busy or Time.get_ticks_msec() - asked < 30000.0: return
	asked = Time.get_ticks_msec(); await send()
	if busy: return
	busy = true; var r: Array = await acc._ask(HTTPClient.METHOD_GET, "/boards"); busy = false
	if r[0] == 200: _take(r[1])
func _take(j: Dictionary) -> void:
	if not j.get("boards") is Dictionary: return
	boards = clean(j.boards); _write(CACHE, boards); changed.emit()
