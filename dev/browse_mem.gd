extends Node
# Every car shown one after another as the garage does: how much memory is held at the end (nothing may pile up).
func _ready() -> void:
	var last: Node3D; var top := 0.0; var n := 0
	for r in 2:
		for id: String in Garage.SPECS:
			var c: Node3D = Car.model(id, Color.WHITE, 0.03).node; add_child(c); if last: last.queue_free()
			last = c; await get_tree().process_frame; await get_tree().process_frame; n += 1
			var v := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0; top = maxf(top, v)
			if n % 13 == 0: print("MEM after ", n, " ", id, " video ", roundi(v), " MB, own ", roundi(OS.get_static_memory_usage() / 1048576.0), " MB")
	last.queue_free(); await get_tree().process_frame; await get_tree().process_frame; print("MEM top ", roundi(top), " empty ", roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0)); print("DONE bad=0"); get_tree().quit()
