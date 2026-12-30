extends Node3D
# The club logo on the rear window: sheets of cars in every place, checks of the kit, and the workshop page. Pictures go to $OUT.
# dev/gd.sh 100 LOG res://dev/logo_look.tscn -- [--page] [--boot] [--at 0|1|2] [--size 0..8] [--red] [ids…]
const C := preload("res://visual/custom.gd")
const L := preload("res://visual/logo.gd")
var bad := 0
func ok(b: bool, s: String) -> void: if not b: bad += 1; print("BAD ", s)
func wait(n: int) -> void:
	for i in n: await get_tree().process_frame; if i > n - 4 and not DisplayServer.window_can_draw(): RenderingServer.force_draw(false)
func _ready() -> void:
	Prefs.save_off = true; var arg := Array(OS.get_cmdline_user_args()); var ids := arg.filter(func(a): return Garage.SPECS.has(a))
	if "--page" in arg: await page(ids[0] if ids.size() else "corolla22"); print("DONE bad=%d" % bad); get_tree().quit(); return
	if "--boot" in arg: await boot(ids[0] if ids.size() else "carens"); print("DONE bad=%d" % bad); get_tree().quit(); return
	if ids.is_empty(): ids = Garage.SPECS.keys()
	var at: int = int(arg[arg.find("--at") + 1]) if "--at" in arg else -1; var size: int = int(arg[arg.find("--size") + 1]) if "--size" in arg else 8
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.32, 0.36, 0.42); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = 0.7; add_child(e)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 25, 0); sun.light_energy = 1.4; add_child(sun); var cam := Camera3D.new(); cam.fov = 26; add_child(cam); cam.make_current()
	DisplayServer.window_set_size(Vector2i(480, 300)); await wait(5); var sheet: Image; var k := 0; var no := 0
	for i in ids.size():
		var id: String = ids[i]; var a: Dictionary = C.normalize({"logo": 2 if "--red" in arg or i % 2 else 1, "logo_at": at if at >= 0 else i % 3, "logo_size": size}); var mo := Car.model(id, Garage.PAINTS[i % 6], 0.03); add_child(mo.node); C.dress(mo.node, mo.mats, id, a); var m := mo.node.get_node_or_null("Logo") as MeshInstance3D
		ok(m != null, "no logo on " + id); var c: Vector3 = m.get_aabb().get_center() if m else Vector3(0, 1.2, 1.5)
		if m:
			var most: float = L.spot(id, 0, 8)[1]; var corner: float = L.spot(id, 1, 8)[1]; print("%-10s largest in the middle %.0f cm, in a corner %.0f cm" % [id, most * 100, corner * 100]); ok(most > 0.2 and corner > 0.15, "too small on " + id); ok(mo.mats.count(m.material_override) == 1, "not bent with the car " + id)
			C.dress(mo.node, mo.mats, id, a); ok(mo.mats.filter(func(q): return q.get_meta("kind", "") == "logo").size() == 1, "twice on " + id)
		cam.look_at_from_position(c + Vector3(0.25, 1.05, 3.3), c); await wait(7)
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(480, 300)
		if k == 0: sheet = Image.create(1920, 1200, false, Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(0, 0, 480, 300), Vector2i(k % 4 * 480, k / 4 * 300)); k += 1; mo.node.queue_free()
		if k == 16 or i == ids.size() - 1: sheet.save_jpg(OS.get_environment("OUT") + "/logo_%s%d.jpg" % ["few" if ids.size() < 17 else "", no], 0.9); no += 1; k = 0
	print("DONE bad=%d" % bad); get_tree().quit()
func page(id: String) -> void:
	var OUT := OS.get_environment("OUT"); var m: Node = load("res://ui/main.tscn").instantiate(); Wallet.loaded = true; add_child(m)
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.apply(m.world, get_viewport()); DisplayServer.window_set_size(Vector2i(1280, 720)); await wait(40)
	Wallet.owned = Garage.SPECS.keys(); Wallet.coins = 90000; Prefs.d.car = id; Prefs.d.trims = {}; Prefs.d.parts = {}; m._mods(id, m._menu); m.club.open_workshop(id, false, func(): m._mods(id, m._menu)); var w: Node
	for q in m.page.get_children(): if q.get_script() == preload("res://visual/workshop.gd"): w = q
	w.switch(8); await wait(20); ok(w.pointers.size() == 3, "rows"); w.pointers[0].to(1); await wait(6); ok(w.draft.logo == 1 and w.draft.logo_size == 5, "first size %s" % w.draft.logo_size)
	w.angle = w.target; await wait(20); get_viewport().get_texture().get_image().save_jpg(OUT + "/page_mid.jpg", 0.9)
	for q in [[1, "left"], [2, "right"]]: w.pointers[0].to(2); w.pointers[1].to(q[0]); w.pointers[2].to(8); await wait(20); get_viewport().get_texture().get_image().save_jpg(OUT + "/page_%s.jpg" % q[1], 0.9)
	var had := Wallet.coins; var due: int = w.cost(); ok(due == 650, "price %d" % due); w.preset(0); ok(w.draft.logo == 2 and w.draft.logo_at == 2, "a package took the logo off"); w.stock(); w.change(2, "logo"); await wait(4); w.change(2, "logo_at"); w.change(3, "logo_size"); w.confirm(); w.confirm(); await wait(5)
	print("LOGO costs ", due); ok(Wallet.coins == had - due, "bill"); var kept: Dictionary = Prefs.trim(id).kit; ok(kept == {"logo": 2, "logo_at": 2, "logo_size": 3}, "kept %s" % kept); ok(m.show_car.has_node("Logo"), "gone after leaving")
	ok(C.price(C.normalize({"logo": 1}), Wallet.parts(id), id, false) == 0, "the other colour is asked for again"); ok(C.price(C.normalize({"logo": 2}), [], id, true) == 650, "career price")
	var sent: Dictionary = Garage.trim(JSON.parse_string(JSON.stringify(Prefs.trim(id)))); ok(sent.kit.hash() == kept.hash(), "lost on the way")
	var c := Car.make(id, Color.WHITE); add_child(c); c.suit(sent); ok(c.body.has_node("Logo") and c.mats.any(func(q): return q.get_meta("kind", "") == "logo"), "not on the car in a race")
func boot(id: String) -> void:   # a tailgate takes the logo up with it; and a hard blow from behind
	var OUT := OS.get_environment("OUT"); var m: Node = load("res://ui/main.tscn").instantiate(); Wallet.loaded = true; add_child(m)
	while not m.show_car: await get_tree().process_frame
	Prefs.d.full = false; Prefs.apply(m.world, get_viewport()); DisplayServer.window_set_size(Vector2i(1280, 720)); Wallet.owned = Garage.SPECS.keys(); Prefs.d.trims = {id: {"kit": {"logo": 2, "logo_size": 8}}}
	await m.club.home(); m.club.service(id); await wait(10); var k: Node3D = m.show_car.get_node("Service"); ok(m.show_car.find_child("Logo", true, false) != null, "no logo in the workshop"); k.move(3, true); k.view(Vector3(0.6, 2.0, 5.6), Vector3(0, 1.1, 1.5), 36); await get_tree().create_timer(0.8).timeout; await wait(12)
	ok(m.show_car.find_child("Logo", true, false).get_parent() == k.hinges[2], "left behind by the tailgate"); get_viewport().get_texture().get_image().save_jpg(OUT + "/boot.jpg", 0.9)
	var c := Car.make(id, Color.WHITE); c.freeze = true; add_child(c); c.suit(Prefs.trim(id)); c.dents.append([Vector3(0.2, 1.2, 1.7), 0.8, Vector3(0, -0.1, -0.3), 0.6]); c._send_dents(); ok((c.body.get_node("Logo").material_override.get_shader_parameter("dent_at") as PackedVector4Array)[0].w > 0.7, "stays straight on a bent car")
