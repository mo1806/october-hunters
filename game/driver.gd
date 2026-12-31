class_name Driver extends Node
# A person: keyboard or gamepad to car. Player 1: arrows or WASD (WASD only on a split screen); player 2: arrows. Pads: first two.
var race: Node
var r: Racer
var alone := true
var pad := 0
var look_back := false
var view: int = Prefs.d.view
var auto_help := 1.0
const K1 := {"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D], "hand": [KEY_SPACE], "nitro": [KEY_SHIFT], "fwd": [KEY_E], "back": [KEY_Q], "reset": [KEY_R], "cam": [KEY_C], "rear": [KEY_X], "horn": [KEY_H], "mirror": [KEY_V], "swap": [KEY_T], "radio": [KEY_N], "sigl": [KEY_1], "sigr": [KEY_3], "flip": [KEY_2], "next": [KEY_G], "airup": [KEY_U], "airdn": [KEY_I], "air": []}
const K2 := {"up": [KEY_UP], "down": [KEY_DOWN], "left": [KEY_LEFT], "right": [KEY_RIGHT], "hand": [KEY_CTRL, KEY_ENTER], "nitro": [KEY_SLASH, KEY_KP_0], "fwd": [KEY_PERIOD, KEY_KP_1], "back": [KEY_COMMA, KEY_KP_2], "reset": [KEY_BACKSPACE], "cam": [KEY_L], "rear": [KEY_M], "horn": [KEY_K], "mirror": [KEY_J], "swap": [KEY_O], "radio": [], "sigl": [KEY_BRACKETLEFT], "sigr": [KEY_BRACKETRIGHT], "flip": [KEY_APOSTROPHE], "next": [KEY_SEMICOLON], "airup": [KEY_EQUAL], "airdn": [KEY_MINUS], "air": []}
const PAD := {"hand": JOY_BUTTON_A, "nitro": JOY_BUTTON_B, "fwd": JOY_BUTTON_RIGHT_SHOULDER, "back": JOY_BUTTON_LEFT_SHOULDER, "reset": JOY_BUTTON_Y, "cam": JOY_BUTTON_X, "rear": JOY_BUTTON_LEFT_STICK, "horn": JOY_BUTTON_RIGHT_STICK, "mirror": JOY_BUTTON_DPAD_UP, "swap": JOY_BUTTON_DPAD_DOWN, "radio": JOY_BUTTON_DPAD_RIGHT, "flip": JOY_BUTTON_DPAD_LEFT, "next": JOY_BUTTON_BACK}
var held := {}
static var lift := false        # the car of the first player has air suspension: phones get a button for it
static var touch := {}          # filled by the on-screen buttons on phones
func on(a: String) -> bool:
	if r.seat == 0 and touch.get(a, 0.0) > 0.1: return true
	for k in (K1 if r.seat == 0 else K2)[a]:
		if Input.is_physical_key_pressed(k): return true
	if alone:
		for k in K2[a]:
			if Input.is_physical_key_pressed(k) and k != KEY_CTRL: return true
	return PAD.has(a) and Input.is_joy_button_pressed(pad, PAD[a])
func once(a: String) -> bool:
	var n := on(a); var o: bool = held.get(a, false); held[a] = n; return n and not o
func _physics_process(_d: float) -> void:
	var c = r.car
	if race.state != "go" or r.time > 0:
		c.throttle = 0.0; c.brake = 0.0; c.steer = 0.0; c.handbrake = race.state != "go"
		if r.time > 0: c.brake = 0.35 if c.speed > 6 else 0.0; c.handbrake = c.speed < 6
		elif on("up") and c.spec.get("kind", "") != "e": c.rpm = lerpf(c.rpm, c.spec.redline * 0.7, 0.05)
		return
	var x := float(on("right")) - float(on("left")); var ax := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
	if absf(ax) > 0.09: x = signf(ax) * pow((absf(ax) - 0.09) / 0.91, 1.6)
	if r.seat == 0 and absf(touch.get("steer", 0.0)) > 0.02: x = touch.steer
	c.steer = x; c.throttle = maxf(float(on("up")), Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT)); c.brake = maxf(float(on("down")), Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT))
	c.handbrake = on("hand"); c.nitro_on = on("nitro") and c.nitro > 0.02
var tick: AudioStreamPlayer      # the relay
var lit_was := 0
func _signals() -> void:   # the same key again switches it off, the other one goes straight over
	for q in [["sigl", 1], ["sigr", 2], ["flip", 3]]:
		if once(q[0]):
			r.car.signal_to(0 if r.car.blink == q[1] else q[1])
			if race.huds.has(r): race.huds[r].did("flip")
	var l: int = r.car.lit()
	if l == lit_was: return
	lit_was = l
	if not tick: tick = AudioStreamPlayer.new(); tick.stream = Voice.sound("click"); tick.volume_db = -15.0; add_child(tick)
	tick.pitch_scale = 0.62 if l else 0.50; tick.play()
func _process(_d: float) -> void:
	look_back = on("rear"); _signals()
	if r.seat == 0: lift = r.car.air > 0.0
	for q in [["airup", 1], ["airdn", -1], ["air", 0]]: if once(q[0]) and r.car.air > 0.0: race.air(r, q[1])   # phones have one button that goes round
	if once("cam"):
		view = (view + 1) % 4
		if alone: Prefs.d.view = view; Prefs.save()
		if race.huds.has(r): race.huds[r].say(Prefs.VIEWS[view], Color.WHITE, 1.0); race.huds[r].did("cam")
	if once("mirror"): Prefs.d.mirror = not Prefs.d.mirror; Prefs.save()
	if once("radio") and Radio.now and race.huds.has(r): race.huds[r].say(Radio.now.step(), Color.WHITE, 2.5)
	if race.state != "go" or r.time > 0: return
	if once("swap"): race.swap(r)
	if once("reset"): race.reset(r)
	if once("fwd"): race.items.throw(r, 1.0)
	if once("back"): race.items.throw(r, -1.0)
	if once("next"): race.next_tool(r)
	if once("horn"): race.horn(r)
