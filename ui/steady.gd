class_name Steady extends Node
# Keeps the race near 60 pictures a second: when the card falls behind, the 3D picture is drawn a little smaller, and grows back when there is room.
# When that does not help, the processor is the limit: things nobody looks at get cheaper, one step after the other. A phone that cannot hold 60 even so is kept at an even 30.
const STEPS := [1.0, 0.92, 0.84, 0.77, 0.70, 0.63]
var at := 0
var sum := 0.0
var n := 0
var calm := 0.0
var patience := 6.0             # seconds of calm before trying a bigger picture; doubles after a failed try
var before := 0.0               # frame time before the last step down
var stop := false               # smaller pictures did not help: the processor is the limit
var tried := false
var eased := 0                  # steps of relief for the processor, kept until the race ends
var even := false               # held at 30
var long := 0                   # long frames in a row: one is a car being loaded, many are a device far too slow
var slow := 0                   # measurements in a row that were too slow with everything done
func _process(d: float) -> void:
	if not Prefs.d.steady or Prefs.fixed() or get_tree().paused or not DisplayServer.window_is_focused(): sum = 0.0; n = 0; return
	long = long + 1 if d > 0.1 else 0
	if long in [1, 2, 3]: sum = 0.0; n = 0; return
	sum += d; n += 1
	if sum < 0.7: return
	var ms := sum / n * 1000.0; sum = 0.0; n = 0
	if even: _hold(ms); return
	if stop: _ease(ms); return
	if before > 0.0:   # did the last step down help?
		if ms > before * 0.985 and at >= 2: stop = true; _go(0); return
		before = 0.0
	if ms > 17.8:
		calm = 0.0
		if tried: patience = minf(patience * 2.0, 60.0); tried = false
		if at < STEPS.size() - 1: before = ms; _go(at + 1)
		else: _ease(ms)
	else:
		calm += 0.7
		if calm > 3.0: tried = false
		if calm > patience and at > 0: calm = 0.0; tried = true; _go(at - 1)
func _hold(ms: float) -> void:   # at 30: smaller while even that is not reached, bigger again when there is room
	if ms > 36.0:
		calm = 0.0
		if tried: patience = minf(patience * 2.0, 60.0); tried = false
		if at < STEPS.size() - 1: _go(at + 1)
	else:
		calm += 0.7
		if calm > 3.0: tried = false
		if calm > patience and at > 0: calm = 0.0; tried = true; _go(at - 1)
func _go(i: int) -> void:
	at = i; var v := get_viewport(); v.scaling_3d_scale = Prefs.scale * STEPS[at]
func _ease(ms: float) -> void:
	if ms < 18.6: slow = 0; return
	slow += 1
	if slow < 2: return   # one bad moment is not enough
	slow = 0; eased += 1; var r := get_parent() as Race
	if not r: return
	match eased:
		1: Traffic.reach = 0.45; _folk(0.55)                            # far cars think half as often from 100 m on, people on the pavements are drawn from nearer
		2: get_viewport().mesh_lod_threshold *= 1.5; _folk(0.35)
		3: if not r.net: r.traffic.amount(int(r.traffic.cars.size() * 0.72))   # in a room everybody must have the same cars
		4: if Prefs.phone_like() and ms > 20.0: even = true; Engine.max_fps = 30; before = 0.0; calm = 0.0; patience = 6.0; tried = false   # the size stays: a bigger picture has to be earned, see _hold
		_: eased = 4
func _folk(k: float) -> void:
	for n in (get_parent() as Race).world.parts(): if n.has_meta("folk"): n.visibility_range_end = 226.0 * k
func _exit_tree() -> void:
	if get_viewport(): get_viewport().scaling_3d_scale = Prefs.scale
	if not eased: return
	Traffic.reach = 1.0; var w: Node3D = (get_parent() as Race).world
	if not is_instance_valid(w): return
	Prefs.apply(w, get_viewport())   # everything back as the level says, also 60 instead of 30
