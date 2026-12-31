extends "res://dev/meet_net.gd"
# Two race beside the place while a third looks on. Args as meet_net: --as host | guest | late, --port N. host = أحمد, guest = سارة, late = كريم who only watches.
func duel() -> Dictionary: return m.net.duel
func st() -> String: return duel().get("st", "")
func tap(k: Key) -> void: press(k, true); await rest(0.12); press(k, false); await rest(0.05)
func car_s(i: int) -> float: return m.race.yard.strip.where(m.race.racers[i].car.global_position).x
func in_yard(i: int) -> bool: return m.race.yard.holds(m.race.racers[i].car.global_position)
func sync(n: int) -> void: await until(func(): return m.race.racers[0].name == "أحمد" and duel().get("len", 0.0) == [402.0, 201.0][n], 60)
func drive_(early := false) -> void:   # full gas at the green, or before it
	await until(func(): return st() == "run", 20); await until(func(): return duel().t > duel().go - (0.7 if early else -0.15), 15); press(KEY_W, true); await until(func(): return m.race.duel.told, 45); press(KEY_W, false)
func host() -> void:
	Account.title = "test"; Account.token = ""; var n: Net = m.net; m._gather(); n.open(); ok("others came", await until(func(): return n.people.size() >= 3, 70)); m.Gather.set_out(m); ok("in", await until(func(): return meet() and m.race.here() == 3)); var r = m.race; n.talk.shut()
	await until(func(): return n.multiplayer.get_peers().size() == 2); await rest(3.0); var g: int = r.racers[1].peer; var before: Vector3 = r.racers[2].car.global_position; var race_node = m.race
	await tap(KEY_Z); ok("Z opens the page", m.page != null); var names: Array = m.page.find_children("*", "Button", true, false).filter(func(b): return "سارة" in b.text or "كريم" in b.text or b.find_children("*", "Label", true, false).any(func(l): return "سارة" in l.text or "كريم" in l.text)); ok("both friends to choose from (%d)" % names.size(), names.size() == 2); m._resume()
	n.duel_ask(g, 201.0); ok("asked", st() == "ask"); n.race_key(); ok("no call for a race meanwhile", n.call_.is_empty()); ok("she says no", await until(func(): return st() == "", 10)); await rest(0.5)
	n.duel_ask(g, 201.0); await rest(0.6); await tap(KEY_X); ok("taken back with X", st() == ""); await rest(0.5); n.duel_ask(1, 201.0); n.duel_ask(999, 201.0); ok("not oneself, not a stranger", st() == "")
	# the first: she starts too early
	n.duel_ask(g, 201.0); ok("she says yes", await until(func(): return st() == "run", 12)); await rest(0.3); ok("both at the line", absf(car_s(0) + r.me.car.size.z / 2) < 0.4 and absf(car_s(1) + r.racers[1].car.size.z / 2) < 0.6); press(KEY_W, true); await rest(1.0); ok("held before the lamps", absf(r.me.car.speed) < 0.3 and car_s(0) < 0.0); press(KEY_W, false)
	r.press("step"); ok("nobody gets out at the line", r.foot() == null); await drive_(); ok("result", await until(func(): return st() == "end", 30)); print("     ", duel().res); ok("too early has lost", duel().res[g][3] and duel().win == 1); ok("reaction measured", duel().res[1][0] > 0.05 and duel().res[1][0] < 0.6); ok("time of an eighth of a mile", duel().res[1][1] > 5.0 and duel().res[1][1] < 16.0)
	ok("back in the yard", await until(func(): return st() == "" and in_yard(0), 12)); await rest(0.6); ok("both", in_yard(1) and r.me.car.collision_mask == 7); ok("nothing was loaded", m.race == race_node and before.distance_to(r.racers[2].car.global_position) < 0.5)
	# the second: a quarter of a mile, clean
	n.duel_ask(g, 402.0); await drive_(); ok("clean result", await until(func(): return st() == "end", 40)); print("     ", duel().res); var a: Array = duel().res[1]; var b: Array = duel().res[g]; ok("the leaderboards heard of it", m.recs.wait.any(func(q): return q.board == "drag402" and absf(q.val - a[1]) < 0.002) and m.recs.wait.any(func(q): return q.board == "react" and absf(q.val - a[0]) < 0.002) and m.recs.wait.any(func(q): return q.board == "speed")); ok("the faster one has won", not a[3] and not b[3] and duel().win == (1 if a[1] < b[1] else g)); await until(func(): return st() == "", 12); await rest(0.6)   # she has to see that it is over
	# the third: the place changes under them
	n.duel_ask(g, 201.0); ok("runs", await until(func(): return st() == "run", 12)); await rest(1.0); n.meet_to(3, 1); await rest(1.2); ok("another place ends it, all in the yard", st() == "" and range(3).all(in_yard) and r.me.car.collision_mask == 7)
	# the fourth: she leaves in the middle
	n.duel_ask(g, 201.0); await drive_(); ok("who stays has won", await until(func(): return st() == "end" and duel().win == 1, 30)); ok("and is back", await until(func(): return st() == "" and in_yard(0), 12)); await rest(0.5); m._quit_race(); await rest(0.5)
func guest() -> void:
	var n: Net = m.net; await enter(); ok("in", await until(meet, 90)); var r = m.race; r.step(); await rest(0.3); ok("on foot", r.foot() != null)
	ok("asked", await until(func(): return r.duel.asked(), 40)); await rest(0.4); await tap(KEY_X); ok("said no", await until(func(): return st() == "", 5))
	ok("asked again", await until(func(): return r.duel.asked(), 10)); ok("taken back", await until(func(): return st() == "", 5)); ok("third time", await until(func(): return r.duel.asked(), 10)); await rest(0.3); m._pause(); await tap(KEY_Z); m._resume(); await tap(KEY_Z)
	ok("at once in the car at the line", await until(func(): return st() == "run" and r.duel.mine() and r.foot() == null, 5)); await drive_(true); ok("too early", r.duel.react < 0.0); await until(func(): return st() == "", 40)
	for i in 1: ok("asked for the long one", await until(func(): return r.duel.asked(), 20)); await tap(KEY_Z); await drive_(); await until(func(): return st() == "", 40)
	ok("once more", await until(func(): return r.duel.asked(), 20)); await tap(KEY_Z); ok("garage", await until(func(): return r.cfg.meet == 3 and st() == "", 20)); ok("asked in the garage", await until(func(): return r.duel.asked(), 20)); await tap(KEY_Z); await until(func(): return st() == "run" and duel().t > duel().go + 1.0, 20); m._quit_race(); await rest(0.6)
func late() -> void:
	var n: Net = m.net; await rest(2.0); await enter(); ok("in", await until(meet, 90)); var r = m.race; ok("somebody races", await until(func(): return st() == "run", 60)); var p: Vector3 = r.me.car.global_position; ok("I am not in it", not r.duel.mine())
	await rest(1.0); await tap(KEY_Z); ok("looks on from beside them", r.duel.watching and get_viewport().get_camera_3d() == r.duel.cam); var far := [0.0]; await until(func(): far[0] = maxf(far[0], minf(car_s(0), car_s(1))); return st() == "end", 40); ok("saw both drive (%.0f m)" % far[0], far[0] > 150.0); ok("camera went along", r.yard.strip.where(r.duel.cam.global_position).x > 120.0); ok("time of both known here", duel().res.size() == 2)
	ok("own camera again", await until(func(): return not r.duel.watching and get_viewport().get_camera_3d() == r.cams[r.me], 12)); ok("own car never moved", p.distance_to(r.me.car.global_position) < 0.5)
	ok("second", await until(func(): return st() == "run", 30)); r.step(); await rest(1.0); ok("may walk about", r.foot() != null); await until(func(): return st() == "", 60); ok("garage", await until(func(): return r.cfg.meet == 3, 30)); ok("one leaves", await until(func(): return r.here() == 2, 60)); await until(func(): return r.here() == 1, 40); m._quit_race(); await rest(0.5)
