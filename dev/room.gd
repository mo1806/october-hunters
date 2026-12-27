extends Node
# Opens a room like the menu does and says which code it gets, then joins nothing and closes.
func _ready() -> void:
	Prefs.read(); Prefs.save_off = true; var n := Net.new(); n.name = "Net"; add_child(n); n.lost.connect(func(w): print("ROOM lost ", w)); print("ROOM open ", n.open()); var t := 0.0
	while n.up and t < 15: await get_tree().process_frame; t += get_process_delta_time()
	print("ROOM code %s | %s | reads back ok %s" % [n.code, n.code_note, Net.shared(Net.decode(n.code))]); n.stop(); get_tree().quit()
