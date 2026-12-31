extends RefCounted
# The wheels of the workshop: rims (visual/rims.gd) with a tyre round them, the coloured edge and the coloured calipers. Works on a car that was dressed before, too.
const Rims := preload("res://visual/rims.gd")
const Tyres := preload("res://visual/tyres.gd")
const Brakes := preload("res://visual/brakes.gd")
const FINE := 15.0                               # farther than this the light rim is enough
static var rubbers := {}
func fit(n: Node3D, a: Dictionary, colors: Array, width: float) -> void:
	var style: int = a.spokes; var best: bool = Prefs.d.quality > 0
	var face := Build.flat(Rims.TINT.get(style, Color("afb6bf")) if a.rim == 0 else Color(colors[a.rim]).lightened(0.06) if a.rim == 1 else Color(colors[a.rim]), 0.27, 0.62)
	if a.rim == 1: face = Build.flat(Color(0.003, 0.003, 0.0035), 0.05, 0.0); face.clearcoat_enabled = true; face.clearcoat_roughness = 0.03   # piano black
	var polish := Build.flat(Color("c9ccd2"), 0.20, 0.90); var edge := Build.flat(Color(colors[a.ring]), 0.25, 0.47) if a.ring else (polish if Rims.LIP.has(style) else face)
	var mats := {"face": face, "lip": edge, "polish": polish, "dark": Build.flat(Color(0.020, 0.020, 0.023), 0.42, 0.3), "mark": Build.flat(Color(0.86, 0.87, 0.89), 0.35, 0.2)}
	for i in 4:
		var w := n.get_node_or_null(["FL", "FR", "RL", "RR"][i]) as MeshInstance3D
		if not w: continue
		for k in ["WheelKit", "WheelFar", "WheelTyre"]: if w.has_node(k): w.get_node(k).free()
		if not w.has_meta("stock_layers"): w.set_meta("stock_layers", w.layers)
		w.layers = w.get_meta("stock_layers")
		var s := Brakes.shape(n, w, i); var r: float = s[0]; var side := signf(w.position.x); var turn := Basis(Vector3.UP, 0.0 if side > 0 else PI); var paint: Variant = Color(colors[a.caliper]) if a.caliper else null
		_brakes(n, w, i, s, style, paint)
		if style:
			w.layers = 0   # the wheel of the model stays as the pivot for steering and springs
			var e := clampf(s[4], 0.735, 0.80); var x1 := minf(s[3], width - absf(w.position.x) + 0.012); var x0 := maxf(s[2], x1 - r * 0.80); var lip := x1 - 0.005
			_node(w, "WheelKit", Rims.make(style, best, side < 0), mats, Transform3D(turn.scaled(Vector3.ONE * r * e), Vector3(side * lip, 0, 0)), 0.0, FINE if best else Car.NEAR)
			if best: _node(w, "WheelFar", Rims.make(style, false, side < 0), mats, Transform3D(turn.scaled(Vector3.ONE * r * e), Vector3(side * lip, 0, 0)), FINE, Car.NEAR)
			var key := "%.3f %.3f %.3f %.3f %d %s" % [r, e, x0, x1, side, best]
			if not rubbers.has(key): var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Tyres.tyre(r, r * e, x0, x1, lip, side, 64 if best else 28)); m.surface_set_material(0, Tyres.rubber()); rubbers[key] = m
			_node(w, "WheelTyre", rubbers[key], {}, Transform3D.IDENTITY, 0.0, Car.NEAR)
		elif a.ring:   # only a coloured edge on the car's own rim
			var b = Rims.new(); var z: float = s[4]; b.lathe("lip", [[-0.012, z * 1.004], [0.004, z * 1.002], [0.007, z * 0.985], [0.003, z * 0.962], [-0.012, z * 0.955]], 56 if best else 28)
			_node(w, "WheelKit", b._mesh(), mats, Transform3D(turn.scaled(Vector3.ONE * r), Vector3(side * s[1], 0, 0)), 0.0, Car.NEAR)
func _node(w: Node3D, called: String, mesh: Mesh, mats: Dictionary, at: Transform3D, from: float, to: float) -> void:
	var m := Build.add(w, mesh, null); m.name = called; m.transform = at; m.visibility_range_begin = from; m.visibility_range_end = to; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for k in mesh.get_surface_count(): var s := (mesh as ArrayMesh).surface_get_name(k); if mats.has(s): m.set_surface_override_material(k, mats[s])
# new rims always have our disc and caliper behind them; the car's own come back with its own rims
func _brakes(n: Node3D, w: MeshInstance3D, i: int, s: Array, style: int, paint: Variant) -> void:
	var id := n.scene_file_path.get_file().get_basename(); var c := w.get_node_or_null("Carrier") as Node3D; var stock: MeshInstance3D = c.get_node_or_null("Stock") if c else null
	if style:
		var r: float = s[0] * clampf(s[4], 0.735, 0.80); Brakes.put(w, i, r * (0.80 if i < 2 else 0.74), minf(s[3], s[1]) - r * 0.50, true, paint if paint != null else Brakes.SPORT.get(id, Color("ac2118")))
		w.set_meta("lent", true)
	elif w.has_meta("lent"):
		w.remove_meta("lent"); if w.has_node("Rotor"): w.get_node("Rotor").free()
		c = w.get_node("Carrier"); c.get_node("Pad").free()
		if c.get_child_count() == 0: c.free()
	if stock: stock.visible = style == 0; stock.material_override = Brakes.paint(paint) if paint != null else null
	if style == 0:
		if w.get_index() >= 0 and i == 3: Brakes.fit(n, id)
		for k in ([0, 1, 2, 3] if i == 3 else []):
			var p := n.get_node_or_null(NodePath(["FL", "FR", "RL", "RR"][k] + "/Carrier/Pad")) as MeshInstance3D
			if p and paint != null: p.set_surface_override_material(0, Brakes.paint(paint))
