extends SceneTree
const Piece := preload("res://world/corridor.gd")

func _init() -> void:
	call_deferred("run")

func run() -> void:
	Prefs.save_off = true
	DirAccess.make_dir_recursive_absolute("res://world/baked")
	for id in 9:
		var p := Piece.new()
		p.number = id
		p.W = JSON.parse_string(FileAccess.get_file_as_string("res://data/w/p%d.json" % id))
		var mats := p._street_materials()
		p._street_geometry(mats)
		var entries := []
		for n in p.get_children():
			var key: Variant = mats.find_key(n.material_override)
			assert(key != null)
			entries.append([key, n.visibility_range_end, n.get_meta("arrays")])
		var cache := Resource.new()
		cache.set_meta("key", p.street_key())
		var chunks := []
		for i in range(0, entries.size(), 32):
			var bytes := var_to_bytes(entries.slice(i, i + 32))
			chunks.append([bytes.size(), bytes.compress(FileAccess.COMPRESSION_ZSTD)])
		cache.set_meta("chunks", chunks)
		p.free()
		var err := ResourceSaver.save(cache, "res://world/baked/p%d.res" % id)
		if err != OK:
			push_error(error_string(err))
			quit(1)
			return
		print("BAKED ", id, " surfaces=", entries.size())
	quit()
