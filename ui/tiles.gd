extends Control
# The moving picture of a menu tile and the plate under it, drawn behind the words of its button.
# A picture is one sheet of 4 x 4 small frames filmed in the game (dev/tile_film.tscn + dev/tile_sheet.py). Phones get a quarter-size sheet and move one tile at a time.
const DIR := "res://assets/ui/menu/"
const RATE := 10.0
static var kept := {}             # sheets of the open menu; emptied when a race starts
static var turn_from := 0         # when the page was opened
var sheet: Texture2D; var path := ""; var plate := 104.0; var round_ := 10.0; var place := 0; var many := 1; var phone := false; var frame := 0; var lit := false; var glyph := ""; var ink := Color.WHITE; var swing := 0.0
static func file(n: String, small: bool) -> String: return DIR + n + ("_s" if small else "") + ".webp"
# One request and one matching get per file, even when a page closes mid-load.
static var pending := {} # path -> retain the result for the menu
static func request(key: String) -> void:
	if kept.has(key): return
	if pending.has(key):
		pending[key] = true
	elif ResourceLoader.exists(key) and ResourceLoader.load_threaded_request(key) == OK:
		pending[key] = true

static func collect() -> void:
	for key in pending.keys():
		var status := ResourceLoader.load_threaded_get_status(key)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var result := ResourceLoader.load_threaded_get(key)
			if pending[key] and result: kept[key] = result
		pending.erase(key)

static func release() -> void:
	kept.clear()
	for key in pending: pending[key] = false

func setup(n: String, small: bool) -> void:
	phone = small; path = file(n, small); show_behind_parent = true; mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if kept.has(path): sheet = kept[path]
	else: request(path)
static func warm(small: bool) -> void:
	for n in ["arcade", "real", "split", "crew", "career", "meet", "chase", "fare", "hunt"]: request(file(n, small))
func light(on: bool) -> void: lit = on; queue_redraw()
func _process(d: float) -> void:
	if glyph != "":   # the small signs only move while they are chosen
		if lit: swing += d; queue_redraw()
		elif swing != 0.0: swing = 0.0; queue_redraw()
		return
	if not sheet:
		if kept.has(path):
			sheet = kept[path]
			queue_redraw()
		elif not pending.has(path): set_process(false)
		return
	var t := (Time.get_ticks_msec() - turn_from) / 1000.0
	if phone and int(t / 3.2) % many != place: return
	var f := int(t * RATE) % 16
	if f != frame: frame = f; queue_redraw()
func _round(r: Rect2, top: float, low: float) -> PackedVector2Array:   # a plate with its own corners above and below
	var p := PackedVector2Array(); var c := [[r.position + Vector2(top, top), top, PI], [Vector2(r.end.x - top, r.position.y + top), top, -PI / 2], [r.end - Vector2(low, low), low, 0.0], [Vector2(r.position.x + low, r.end.y - low), low, PI / 2]]
	for q in c:
		if q[1] <= 0.0: p.append(q[0]); continue
		for i in 5: p.append(q[0] + Vector2.from_angle(q[2] + PI / 2 * i / 4.0) * q[1])
	return p
func _draw() -> void:
	if glyph != "": _sign_(); return
	var top := Rect2(0, 0, size.x, size.y - plate); var pts := _round(top, round_, 0.0)
	if sheet:
		var cell := sheet.get_size() / 4.0; var want := top.size.x / top.size.y; var cut := Vector2(cell.x, cell.x / want) if want > cell.x / cell.y else Vector2(cell.y * want, cell.y)
		cut -= Vector2(2, 2); var from := Vector2(frame % 4, frame / 4) * cell + (cell - cut) / 2.0; var uv := PackedVector2Array()
		for p in pts: uv.append((from + p / top.size * cut) / sheet.get_size())
		draw_colored_polygon(pts, Color.WHITE if lit or phone else Color(0.80, 0.82, 0.86), uv, sheet)
	else: draw_colored_polygon(pts, Color("1b2c40"))
	draw_colored_polygon(_round(Rect2(0, size.y - plate, size.x, plate), 0.0, round_), Color("ffc315") if lit else Color("0f43a6"))
func _sign_() -> void:   # settings, account, intro, way out
	var u := size.y * 0.19; var c := Vector2(size.x / 2.0, size.y * 0.33); var w := maxf(2.0, u * 0.24); var k := Color("121418") if lit else ink
	match glyph:
		"set":
			draw_arc(c, u * 0.62, 0, TAU, 32, k, w * 1.3, true)
			for i in 8: var v := Vector2.from_angle(TAU * i / 8.0 + swing * 1.2); draw_line(c + v * u * 0.66, c + v * u * 1.08, k, w * 1.5, true)
		"me":
			var up := sin(swing * 5.0) * u * 0.08; draw_circle(c + Vector2(0, -u * 0.45 + up), u * 0.46, k, true, -1.0, true); draw_colored_polygon(_round(Rect2(c + Vector2(-u * 0.85, u * 0.22), Vector2(u * 1.7, u * 0.8)), u * 0.6, u * 0.05), k)
		"film":
			draw_colored_polygon(_round(Rect2(c + Vector2(-u, -u * 0.15), Vector2(u * 2, u * 1.15)), 0.0, u * 0.18), k); var o := c + Vector2(-u, -u * 0.42); var v := Vector2.from_angle(-0.12 - absf(sin(swing * 4.0 + 0.9)) * 0.42)
			for i in 3: draw_line(o + v * u * (0.05 + i * 0.7), o + v * u * (0.52 + i * 0.7), k, w * 1.7, true)   # the striped arm of a clapper board
		"out":
			draw_polyline(PackedVector2Array([c + Vector2(u * 0.1, -u), c + Vector2(u * 0.95, -u), c + Vector2(u * 0.95, u), c + Vector2(u * 0.1, u)]), k, w, true); var x := -absf(sin(swing * 4.0)) * u * 0.25; var tip := c + Vector2(-u + x, 0); draw_line(tip, c + Vector2(u * 0.4 + x, 0), k, w, true); draw_polyline(PackedVector2Array([tip + Vector2(u * 0.42, -u * 0.42), tip, tip + Vector2(u * 0.42, u * 0.42)]), k, w, true)
