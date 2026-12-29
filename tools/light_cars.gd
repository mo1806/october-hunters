extends SceneTree
# A whole light file for every traffic car, assets/light/<car>.scn: the light pieces (tools/far_fix.gd, body_fix.gd) with the car's own materials and pictures of at most 512.
# On the lightest levels game/npc.gd opens only this one, so the full car is never in memory. Run again after a traffic car or its light pieces changed. Args after --: names, or none for all.
var MAX := 512
var seen := {}
func small(t: Texture2D, normal: bool) -> Texture2D:
	if t.resource_path.begins_with("res://assets/") and not t.resource_path.contains("::"): return t   # a file of its own, shared by many
	if seen.has(t): return seen[t]
	var i := t.get_image().duplicate() as Image; var m := maxi(i.get_width(), i.get_height())
	if m <= MAX: seen[t] = t; return t
	if i.is_compressed(): i.decompress()
	i.resize(maxi(4, i.get_width() * MAX / m), maxi(4, i.get_height() * MAX / m), Image.INTERPOLATE_LANCZOS); i.generate_mipmaps(normal)
	i.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if normal else Image.COMPRESS_SOURCE_GENERIC); seen[t] = ImageTexture.create_from_image(i); return seen[t]
func mat(m: Material) -> Material:
	if not m is ShaderMaterial or seen.has(m): return seen.get(m, m)
	var o: ShaderMaterial = m.duplicate()
	for k in m.get_meta_list(): o.set_meta(k, m.get_meta(k))
	for u in m.shader.get_shader_uniform_list():
		var v: Variant = m.get_shader_parameter(u.name)
		if v is Texture2D: o.set_shader_parameter(u.name, small(v, u.name == "nor"))
	seen[m] = o; return o
func _init() -> void:
	var G := load("res://vehicles/garage.gd"); var ids := Array(OS.get_cmdline_user_args()); if ids.is_empty(): ids = G.TRAFFIC.keys()
	for id: String in ids: make(id, false); if HEAVY.has(id): make(id, true)
	quit()
const HEAVY := ["carens", "corolla22", "cerato"]   # pictures of 2048 and 4096: the medium level gets them at 1024 in <car>_mid.scn, with all its triangles
func make(id: String, mid: bool) -> void:
		MAX = 1024 if mid else 512; seen = {}; var n: Node3D = (load("res://assets/cars/%s.scn" % id) as PackedScene).instantiate()
		if id in ["cerato", "carens"]: load("res://visual/kia.gd").body(n, id)
		for m in n.get_children():
			if not m is MeshInstance3D: continue
			var own: Mesh = m.mesh; var p := "res://assets/light/%s_%s.res" % [id, m.name.to_lower()]; var o: ArrayMesh = (load(p) if ResourceLoader.exists(p) and not mid else own).duplicate()
			for i in o.get_surface_count(): o.surface_set_material(i, mat(o.surface_get_material(i) if o.surface_get_material(i) else own.surface_get_material(i)))
			for k in own.get_meta_list(): o.set_meta(k, own.get_meta(k))
			m.mesh = o; m.owner = n
			for i in m.get_surface_override_material_count(): if m.get_surface_override_material(i): m.set_surface_override_material(i, mat(m.get_surface_override_material(i)))
		n.scene_file_path = ""; var s := PackedScene.new(); var bad := s.pack(n); var to := "res://assets/light/%s%s.scn" % [id, "_mid" if mid else ""]
		print("LIGHTCAR ", id, " ", bad, " ", ResourceSaver.save(s, to, ResourceSaver.FLAG_COMPRESS), " %.2f MB" % (FileAccess.open(to, FileAccess.READ).get_length() / 1e6)); n.free()
