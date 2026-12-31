extends SceneTree
# Compare all cached road arrays, visibility ranges and material keys to a fresh sweep.
const Piece := preload("res://world/corridor.gd")

func _init() -> void:
	call_deferred("run")

func run() -> void:
	Prefs.save_off = true
	Prefs.d.quality = 1
	var bad := 0
	for id in 9:
		var p := Piece.new()
		p.number = id
		p.W = JSON.parse_string(FileAccess.get_file_as_string("res://data/w/p%d.json" % id))
		p.rng.seed = 40
		var cache: Resource = load("res://world/baked/p%d.res" % id)
		if not cache or cache.get_meta("key", -1) != p.street_key():
			bad += 1
			p.free()
			continue
		var expected := []
		var mats := p._street_materials()
		var t := Time.get_ticks_usec()
		p._street_geometry(mats)
		var generated := Time.get_ticks_usec() - t
		for n in p.get_children():
			expected.append(hash([mats.find_key(n.material_override), n.visibility_range_end, n.get_meta("arrays")]))
			n.free()
		var actual := []
		for chunk: Array in cache.get_meta("chunks"):
			var bytes: PackedByteArray = chunk[1].decompress(chunk[0], FileAccess.COMPRESSION_ZSTD)
			for entry: Array in bytes_to_var(bytes): actual.append(hash(entry))
		if actual != expected: bad += 1
		cache = null
		t = Time.get_ticks_usec()
		p._streets()
		var cached := Time.get_ticks_usec() - t
		for n in p.get_children(): n.free()
		p._town()
		for n in p.get_children(): n.free()
		p._parked()
		var copies := 0
		for n in p.get_children(): copies += n.multimesh.instance_count
		print("SECTION ",id," generated_us=",generated," cached_us=",cached," batches=",p.get_child_count()," copies=",copies," rng=",p.rng.state)
		p.free()
	print("STREET CHECKS bad=",bad)
	quit(int(bad > 0))
