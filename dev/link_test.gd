extends Node
# The way over the server without a race: wrong code, and a straight way that dies while playing. Args: --server ws://...
func _ready() -> void:
	var bad := Link.start(self, false, 0, "ZZZZZ"); var why: String = await bad.failed; print("LINK wrong code: ", why, " ", "ok" if why == "none" else "FAIL"); bad.queue_free()
	var a := MultiplayerAPI.create_default_interface(); var host := ENetMultiplayerPeer.new(); host.create_server(27140, 4); a.multiplayer_peer = host
	var h := Link.start(self, true, 27140); var code: String = await h.room; var g := Link.start(self, false, 0, code); var p: int = await g.door
	var cl := ENetMultiplayerPeer.new(); cl.create_client("127.0.0.1", p); var got := [0, 0]; var t0 := Time.get_ticks_msec(); var tm := [0.0]
	var run := func(sec: float) -> void:   # the guest sends 60 a second, the host sends each one back
		var end := Time.get_ticks_msec() + sec * 1000; got[0] = 0; got[1] = 0; tm[0] = 0.0
		while Time.get_ticks_msec() < end:
			await get_tree().process_frame; host.poll(); cl.poll()
			while host.get_available_packet_count() > 0: var w := host.get_packet_peer(); var b := host.get_packet(); host.set_target_peer(w); host.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE; host.put_packet(b)
			while cl.get_available_packet_count() > 0: got[1] += 1; tm[0] += (Time.get_ticks_usec() - cl.get_packet().decode_u64(0)) / 1000.0
			if cl.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: var b := PackedByteArray(); b.resize(120); b.encode_u64(0, Time.get_ticks_usec()); cl.set_target_peer(1); cl.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE; cl.put_packet(b); got[0] += 1
	Engine.max_fps = 60; await run.call(4.0); print("LINK way '%s' sent %d back %d, there and back %.1f ms" % [h.way(), got[0], got[1], tm[0] / maxf(1, got[1])])
	Link.cut = true; await run.call(5.0); print("LINK straight way cut: way '%s' sent %d back %d  %s" % [h.way(), got[0], got[1], "ok" if got[1] > got[0] * 0.35 and cl.get_connection_status() == 2 else "FAIL"])
	await run.call(3.0); print("LINK through the server: sent %d back %d, there and back %.1f ms %s" % [got[0], got[1], tm[0] / maxf(1, got[1]), "ok" if got[1] > got[0] * 0.95 else "FAIL"])
	Link.cut = false; await run.call(6.0); print("LINK straight again: '%s' %s" % [h.way(), "ok" if h.way() == "مباشر" else "FAIL"]); get_tree().quit()
