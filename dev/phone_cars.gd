extends Node
# Phone copy only: car pictures at most 1024 wide and in a format phone chips can read.
var seen := {}
func fix(t: Texture2D, normal: bool) -> Texture2D:
	if t == null or t.resource_path.begins_with("res://assets/tex"): return t
	if seen.has(t): return seen[t]
	var i := t.get_image()
	if i.is_compressed(): i.decompress()
	var m := maxi(i.get_width(), i.get_height())
	if m > 1024: i.resize(maxi(4, i.get_width() * 1024 / m), maxi(4, i.get_height() * 1024 / m), Image.INTERPOLATE_LANCZOS)
	i.generate_mipmaps(normal); i.compress(Image.COMPRESS_ETC2, Image.COMPRESS_SOURCE_NORMAL if normal else Image.COMPRESS_SOURCE_GENERIC)
	seen[t] = ImageTexture.create_from_image(i); return seen[t]
func mat(m: Material) -> void:
	if m == null or seen.has(m): return
	seen[m] = m
	if m is BaseMaterial3D:
		for k in BaseMaterial3D.TEXTURE_MAX:
			var t: Texture2D = m.get_texture(k)
			if t: m.set_texture(k, fix(t, k == BaseMaterial3D.TEXTURE_NORMAL))
	elif m is ShaderMaterial and m.shader:
		for u in m.shader.get_shader_uniform_list():
			var v = m.get_shader_parameter(u.name)
			if v is Texture2D: m.set_shader_parameter(u.name, fix(v, u.name == "nor"))
func _ready() -> void:
	for f in Array(DirAccess.get_files_at("res://assets/cars")).map(func(x): return "res://assets/cars/" + x) + Array(DirAccess.get_files_at("res://assets/light")).map(func(x): return "res://assets/light/" + x):
		if not f.ends_with(".scn"): continue
		seen = {}; var p: String = f; var s: PackedScene = load(p); var n := s.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		for c in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if not c is MeshInstance3D: continue
			mat(c.material_override)
			for k in (c.mesh.get_surface_count() if c.mesh else 0): mat(c.mesh.surface_get_material(k)); mat(c.get_surface_override_material(k))
		var o := PackedScene.new(); o.pack(n); print(f, " textures ", seen.values().filter(func(x): return x is Texture2D).size(), " save ", ResourceSaver.save(o, p, ResourceSaver.FLAG_COMPRESS)); n.free()
	get_tree().quit()
