extends Node
# Bursts through the room server: many packets at once for three guests must all arrive. The server throws away a message over 8192 bytes. Args: --server ws://...
func _ready() -> void:
	Link.only = "relay"; var host := ENetMultiplayerPeer.new(); host.create_server(27150, 8); var h := Link.start(self, true, 27150); var code: String = await h.room
	var cl := []; var got := [0, 0, 0]; var sent := 0
	for i in 3:
		var g := Link.start(self, false, 0, code); var c := ENetMultiplayerPeer.new(); c.create_client("127.0.0.1", await g.door); cl.append(c)
	Engine.max_fps = 60; var ids := []; host.peer_connected.connect(func(id): ids.append(id)); var t := Time.get_ticks_msec()
	while ids.size() < 3 and Time.get_ticks_msec() - t < 15000:
		await get_tree().process_frame; host.poll()
		for c in cl: c.poll()
	print("RELAY guests in: ", ids.size()); var b := PackedByteArray(); b.resize(1100); t = Time.get_ticks_msec(); var n := 0
	while Time.get_ticks_msec() - t < 9000:
		await get_tree().process_frame; n += 1
		if n % 15 == 0 and Time.get_ticks_msec() - t < 6000:
			for id in ids:
				for k in 5: host.set_target_peer(id); host.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE; host.put_packet(b)
			sent += 5
		host.poll()
		for i in 3:
			cl[i].poll()
			while cl[i].get_available_packet_count() > 0: cl[i].get_packet(); got[i] += 1
	print("RELAY sent to each %d, arrived %s %s" % [sent, got, "ok" if got.min() >= sent * 0.98 and sent > 50 else "FAIL"]); get_tree().quit()
