extends SceneTree
# Save every original texel, including mip levels. Run with -- --write to regenerate.
const FILE := "res://world/surface_noise.res"
func _init() -> void:
	call_deferred("run")

func run() -> void:
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.012
	f.fractal_octaves = 5
	var source := NoiseTexture2D.new()
	source.noise = f
	source.seamless = true
	source.width = 1024
	source.height = 1024
	source.generate_mipmaps = true
	await source.changed
	var original := source.get_image()
	if OS.get_cmdline_user_args().has("--write"):
		var err := ResourceSaver.save(ImageTexture.create_from_image(original), FILE, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error(error_string(err))
			quit(1)
			return
	var saved := ResourceLoader.load(FILE, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if not saved:
		quit(1)
		return
	var baked := saved.get_image()
	var exact := original.get_format() == baked.get_format() and original.get_size() == baked.get_size() and original.get_mipmap_count() == baked.get_mipmap_count() and original.get_data() == baked.get_data()
	print("NOISE bytes=", original.get_data_size(), " mipmaps=", original.get_mipmap_count(), " exact=", exact)
	quit(int(not exact))
