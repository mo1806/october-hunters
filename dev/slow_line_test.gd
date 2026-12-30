extends Node
# The host's line is slower than what the game sends: how old is what the friends see? Args: --server ws://(slow line to the test server), --old = as it was before.
const RUN := 24000
func _ready() -> void:
	Link.only = "relay"; if OS.get_cmdline_user_args().has("--old"): Link.easy = false
	var host := ENetMultiplayerPeer.new(); var door := 27160 + int(Link.easy); host.create_server(door, 8); var h := Link.start(self, true, door); var code: String = await h.room; var cl := []
	for i in 2: var g := Link.start(self, false, 0, code); var c := ENetMultiplayerPeer.new(); c.create_client("127.0.0.1", await g.door); cl.append(c)
	Engine.max_fps = 60; var ids := []; host.peer_connected.connect(func(id): ids.append(id)); host.peer_disconnected.connect(func(id): print("SLOW thrown out ", id)); var t := Time.get_ticks_msec()
	while ids.size() < 2 and Time.get_ticks_msec() - t < 15000:
		await get_tree().process_frame; host.poll(); for c in cl: c.poll()
	t = Time.get_ticks_msec(); var n := 0; var ages := []; var sure := 0; var sure_got := 0; var b := PackedByteArray(); b.resize(1000)
	while Time.get_ticks_msec() - t < RUN:
		await get_tree().process_frame; n += 1; var now := Time.get_ticks_msec() - t; b.encode_u32(0, now)
		if now < RUN - 4000:
			for id in ids:
				host.set_target_peer(id)
				if n % 2 == 0: host.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE; b.encode_u8(4, 0); host.put_packet(b)
				if n % 60 == 0: host.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE; host.put_packet(PackedByteArray([0, 0, 0, 0, 1])); sure += 1
		host.poll()
		for c in cl:
			c.poll()
			while c.get_available_packet_count() > 0:
				var q: PackedByteArray = c.get_packet()
				if q[4] == 1: sure_got += 1
				elif now > RUN / 2 and now < RUN - 4000: ages.append(now - q.decode_u32(0))
	ages.sort(); var mid: int = ages[ages.size() / 2] if ages else -1
	print("SLOW guests %d, age of cars: middle %d ms, worst %d ms, came %d, certain ones %d of %d, left out %d of %d" % [ids.size(), mid, ages[-1] if ages else -1, ages.size(), sure_got, sure, h.stats.left_out, h.stats.left_out + h.stats.relay]); get_tree().quit()
