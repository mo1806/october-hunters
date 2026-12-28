extends Node
# Joins the pieces of the two clips into the film. IN = folder with a/ and b/ (their frames, from frames.swift).
# dev/godot_nvk.sh --windowed --resolution 1344x768 --fixed-fps 24 --audio-driver Dummy --write-movie /tmp/film.ogv res://visual/film/join.tscn
const EDL := [["a", 0, 0.958, 73], ["a", 79, 4.0, 72], ["a", 155, 7.0, 48], ["a", 206, 9.0, 60], ["a", 271, 11.5, 84], ["b", 5, 15.0, 72], ["b", 81, 18.0, 48], ["b", 130, 20.0, 84], ["", 0, 23.5, 12], ["b", 236, 24.0, 126]]   # clip, first frame, when, how many
var n := -1
var pic := TextureRect.new()
var L := []
func _ready() -> void:
	add_child(pic); pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_SCALE
	for i in 23: L.append(["a", 0, i / 20.0])
	for q in EDL: for i in q[3]: L.append([q[0], q[1] + i, 1.0])
	print("FRAMES ", L.size(), " ", L.size() / 24.0, " s"); _show()
func _show() -> void:
	n += 1
	if n >= L.size(): get_tree().quit(); return
	var q: Array = L[n]; pic.visible = q[0] != ""
	if q[0] != "": pic.texture = ImageTexture.create_from_image(Image.load_from_file("%s/%s/%05d.jpg" % [OS.get_environment("IN"), q[0], q[1]])); pic.modulate = Color(q[2], q[2], q[2]).clamp()
func _process(_d: float) -> void: _show()
