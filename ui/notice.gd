extends Node
# A plate that slides in from the top, on whatever page is open: today's present is waiting, it is about to be lost, an update is out.
# It never comes in a race, takes no keyboard focus and goes away by itself; a click or a touch does what it says.
var m: Node                        # ui/main.gd
var layer := CanvasLayer.new()
var said := {}                     # each thing once: a present once a day, and once more in the last two hours of that day
var queue := []                    # [words, what a click does]
var plate: Button
var next := 2.5                    # the page is seen first
const STAY := 7.0
func _init(main: Node) -> void: m = main; layer.layer = 90; add_child(layer)
static func left() -> float: return 86400.0 - fposmod(Account.clock + Time.get_ticks_msec() / 1000.0 + 7200.0, 86400.0)   # seconds until the day ends in Cairo
func free_() -> bool: return m.page != null and m.show_car != null and not m.race and not m.film and not m.club.shooting and not m.page_name in ["", "loading_map", "walk", "visits", "service"]
func once(key: String, words: String, f := Callable()) -> void: if not said.has(key): said[key] = true; queue.append([words, f, key])
func look() -> void:   # what is worth saying now
	if Account.gift_ready():
		var day := str(Account.title, Account.today()); var n: String = m._n(Account.gift_size())
		if left() < 7200.0: said["gift" + day] = true; once("late" + day, "هديتك %s كوينز هتروح الساعة 12 • خدها" % n, take)
		else: once("gift" + day, "هديتك النهارده %s كوينز • خدها" % n, take)
	match m.news.state:
		"new": once("new", "فيه تحديث جديد للعبة • نزّله", m.news.press)
		"full": once("full", "فيه نسخة جديدة كاملة • افتح صفحتها", m.news.press)
		"ready": if said.has("new"): once("ready", "التحديث نزل، وهيشتغل لما تقفل اللعبة وتفتحها")
func take() -> void:   # here and now: somebody in a room with friends stays in it
	var n := Account.take_gift()
	if n == 0: return
	if m.page_name == "main": m._menu()
	elif m.page_name == "account": m._account()
	elif is_instance_valid(m.purse): m.purse.text = m._n(Wallet.coins) + " كوينز"
	tell("أخدت %s كوينز. " % m._n(n) + ("بكرة هدية %s" % m._n(Account.GIFTS[Account.step() + 1]) if Account.step() < 6 else "دي آخر هدية ترحيب"))
func tell(words: String) -> void:   # an answer to what was just done: before anything else
	if plate: away(plate)
	queue.push_front([words, Callable(), "tell"]); next = 0.3
func _process(d: float) -> void:
	if not free_():
		if plate: plate.queue_free(); plate = null
		next = 2.5; return
	next -= d
	if next > 0.0 or plate: return
	look(); next = 1.0
	while not queue.is_empty():
		var q: Array = queue.pop_front()
		if (q[2].begins_with("gift") or q[2].begins_with("late")) and not Account.gift_ready(): continue   # taken from the button meanwhile
		show_(q[0], q[1]); return
func show_(words: String, f: Callable) -> void:
	var k: float = m._now_k(); var b := Button.new(); plate = b; b.theme = m._theme(); b.text = words; b.focus_mode = Control.FOCUS_NONE; b.text_direction = Control.TEXT_DIRECTION_RTL
	b.add_theme_font_override("font", m.heavy); b.add_theme_font_size_override("font_size", int(28 * k)); layer.add_child(b)
	for q in [["normal", m.YELLOW], ["hover", m.YELLOW.lightened(0.25)], ["pressed", m.YELLOW.darkened(0.15)]]:
		var s: StyleBoxFlat = m._flat(q[1], 14, 0, m.PALE, 34, 12); s.shadow_color = Color(0, 0, 0, 0.45); s.shadow_size = int(14 * k); b.add_theme_stylebox_override(q[0], s)
	for q in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(q, m.INK)
	b.reset_size(); b.size = Vector2(maxf(b.size.x, 560 * k), 78 * k); b.position = Vector2((get_viewport().get_visible_rect().size.x - b.size.x) / 2.0, -b.size.y * 1.5)
	b.pressed.connect(func():
		m._click(); away(b)
		if f.is_valid(): f.call())
	var p := AudioStreamPlayer.new(); p.stream = Voice.sound("pick"); p.volume_db = -10; b.add_child(p); p.play()
	var t := b.create_tween(); t.tween_property(b, "position:y", 40 * k, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(STAY); t.tween_callback(away.bind(b))
func away(b: Button) -> void:
	if b != plate: return
	plate = null; b.disabled = true; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; next = maxf(next, 0.5)
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal")); b.add_theme_color_override("font_disabled_color", m.INK)
	var t := b.create_tween(); t.tween_property(b, "position:y", -b.size.y * 1.5, 0.25); t.tween_callback(b.queue_free)
