class_name Steady extends Node
# Keeps the race near 60 pictures a second: when the card falls behind, the 3D picture is drawn a little smaller, and grows back when there is room.
const STEPS := [1.0, 0.92, 0.84, 0.77, 0.70, 0.63]
var at := 0
var sum := 0.0
var n := 0
var calm := 0.0
var patience := 6.0             # seconds of calm before trying a bigger picture; doubles after a failed try
var before := 0.0               # frame time before the last step down
var stop := false               # smaller pictures did not help: the processor is the limit
var tried := false
func _process(d: float) -> void:
	if not Prefs.d.steady or Prefs.fixed() or stop or get_tree().paused or not DisplayServer.window_is_focused() or d > 0.1: sum = 0.0; n = 0; return
	sum += d; n += 1
	if sum < 0.7: return
	var ms := sum / n * 1000.0; sum = 0.0; n = 0
	if before > 0.0:   # did the last step down help?
		if ms > before * 0.985 and at >= 2: stop = true; _go(0); return
		before = 0.0
	if ms > 17.8:
		calm = 0.0
		if tried: patience = minf(patience * 2.0, 60.0); tried = false
		if at < STEPS.size() - 1: before = ms; _go(at + 1)
	else:
		calm += 0.7
		if calm > 3.0: tried = false
		if calm > patience and at > 0: calm = 0.0; tried = true; _go(at - 1)
func _go(i: int) -> void:
	at = i; var v := get_viewport(); v.scaling_3d_scale = Prefs.scale * STEPS[at]
func _exit_tree() -> void: if get_viewport(): get_viewport().scaling_3d_scale = Prefs.scale
