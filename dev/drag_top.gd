extends Node
# From straight above: what lies round each place where friends meet, with a grid of 50 m. OUT=folder
var m: Node
var out := OS.get_environment("OUT")
func rest(n := 12) -> void: for i in n: await get_tree().process_frame
func _ready() -> void:
	load("res://net/talk.gd").fake = true; Prefs.read(); Prefs.save_off = true; Prefs.d.full = false; m = load("res://ui/main.tscn").instantiate(); add_child(m); Wallet.loaded = true; DisplayServer.window_set_size(Vector2i(1600, 700))
	while not m.show_car: await get_tree().process_frame
	Prefs.d.quality = 1; Prefs.d.meet_at = 0; Prefs.d.meet_sky = 0; var n: Net = m.net; m._gather(); n.open(); m.Gather.set_out(m)
	while not m.race or not m.race.glass: await get_tree().process_frame
	var r = m.race; r.set_process(false); r.views.hide(); m.ui.hide(); var c := Camera3D.new(); r.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.far = 900; c.environment = Environment.new()
	for k in [0, 1, 2]:
		r.move(k, 0); await rest(10); var g: Transform3D = r.yard.global_transform
		for x in range(-12, 13):
			for z in range(-3, 4):
				var l := Label3D.new(); l.text = "%d,%d" % [x * 50, z * 50]; l.font_size = 64; l.pixel_size = 0.12; l.no_depth_test = true; l.modulate = Color.RED; l.outline_modulate = Color.WHITE; r.yard.add_child(l); l.position = Vector3(x * 50, 40, z * 50); l.rotation.x = -PI / 2
		for q in [["a", -250.0], ["b", 250.0]]:
			c.size = 230; c.global_transform = g * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(q[1], 300, 0)); c.make_current(); await rest(30); RenderingServer.force_draw(false); get_viewport().get_texture().get_image().save_jpg("%s/top_%d%s.jpg" % [out, k, q[0]], 0.9)
	print("ALLDONE"); OS.kill(OS.get_process_id())
