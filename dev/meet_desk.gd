extends Node
# A bench that keeps the built town open and runs small jobs from $OUT/job.gd (func run(d) -> void) each time that file changes.
var w: Node3D
var c: Camera3D
var out := OS.get_environment("OUT")
func _ready() -> void:
	Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; Prefs.d.quality = 1
	w = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w); DisplayServer.window_set_size(Vector2i(1280, 720))
	while not w.pieces.has(2) or w.hold: await get_tree().process_frame
	for i in 5: await get_tree().process_frame
	Prefs.apply(w, get_viewport()); w.showcase = true; Weather.apply(w, 0); c = Camera3D.new(); c.far = 6000; add_child(c); c.make_current(); print("BUILT")
	var had := -1
	while true:
		var f := out + "/job.gd"; var m := FileAccess.get_modified_time(f) if FileAccess.file_exists(f) else -1
		if m != had and m > 0:
			had = m; var g := GDScript.new(); g.source_code = FileAccess.get_file_as_string(f)
			if g.reload() == OK: var o = g.new(); await o.run(self)
			print("JOBDONE")
		for i in 10: await get_tree().process_frame
func fresh(p: String) -> GDScript: var g := GDScript.new(); g.source_code = FileAccess.get_file_as_string(p); g.reload(); return g
func shot(f: String, n := 8) -> void:
	for i in n: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(out + "/" + f + ".jpg", 0.88)
