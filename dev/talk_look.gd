extends Node
# Pictures of everything that belongs to the voices: room, settings, race, pause. OUT=folder; --phone for the phone's look.
var m: Node
var b: PackedByteArray
var who := []
var n_ := 0
var t_ := 0.0
func _process(d: float) -> void:   # those who speak go on speaking while the picture is taken
	if who.is_empty(): return
	t_ += d
	while t_ > 0.04: t_ -= 0.04; n_ += 1; b[0] = n_ & 255; for p in who: m.net.talk.got(p, b)
func _input(e: InputEvent) -> void: if e is InputEventKey: print("KEY ", e.as_text_physical_keycode(), " down ", e.pressed, " echo ", e.echo)
func shot(n: String) -> void:
	for i in 30: await get_tree().process_frame   # not the drawn frame: a window behind others never says it was drawn
	get_viewport().get_texture().get_image().save_webp(OS.get_environment("OUT") + "/%s%s.webp" % ["ph_" if Prefs.phone_like() else "", n], true, 0.85); print("SHOT ", n)
func _ready() -> void:
	preload("res://net/talk.gd").fake = true; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false
	m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true; Prefs.d.name = "حودة"; Prefs.d.rivals = 2; Prefs.d.traffic = 0; Prefs.d.radio = ""
	get_tree().create_timer(20.0).timeout.connect(func(): print("AT 20 s: page ", m.page_name, " car ", m.show_car, " film ", m.film, " frames ", Engine.get_process_frames(), " focus ", DisplayServer.window_is_focused(), " bar ", m.bar.value if is_instance_valid(m.bar) else -1))
	while not m.show_car: await get_tree().process_frame
	m._settings(1); await shot("set"); m._settings(3); await shot("keys"); m.net.open(); m.lobby = true; m.net.code = "K7M2P"; m.net.code_note = "ابعت الكود لأصحابك. شغال من أي مكان، من غير Tailscale"
	var k: Node = m.net.talk; var add := func():
		for q in [[7, "كيمو", true], [8, "الأسطى عبده", true], [9, "زيزو", false]]: m.net.people[q[0]] = {"name": q[1], "car": "evo9", "paint": q[0] - 5, "trim": {}, "ride": 0, "look": "sport", "ok": q[2]}; k.them[q[0]] = {"open": q[2], "hear": 0}
	add.call(); m._lobby(); await shot("room_shut"); k.start()
	b = k.squeeze(k.Ear.new()._lift(PackedFloat32Array(range(640).map(func(i): return sin(i * 0.1) * 0.1))), 1, {})
	who = [7]; await get_tree().create_timer(0.6).timeout
	await shot("room"); who = []; m.net.people = {1: m.net._me()}; m._go("net")
	while not m.race or m.race.state != "go": await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout; add.call()
	who = [7, 8]; await get_tree().create_timer(0.6).timeout
	await shot("race"); m._pause(); await shot("pause"); m._pause_talk(); await shot("pause_talk"); get_tree().quit()
