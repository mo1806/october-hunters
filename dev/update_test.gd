extends Node
# Small updates and crash reports, step by step, over an exported pack (dev/update_test.sh starts it many times). What to do comes after --do.
const Updates_ := preload("res://ui/updates.gd")
const Reports := preload("res://ui/reports.gd")
const Boot := preload("res://ui/boot.gd")
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var what: String = a[a.find("--do") + 1]; Prefs.save_off = true
	var u := Updates_.new(); add_child(u); print("UPD is ", Updates_.label(), " files ", Array(DirAccess.get_files_at(Boot.DIR)), " first in ", "تجربة واحد" in FileAccess.get_file_as_string("res://data/trial.json"), " second in ", preload("res://ui/notice.gd").STAY > 7.2)
	if what in ["get", "look"]:
		await u.ask(); print("UPD state ", u.state, " | ", u.words(), " | to fetch ", u.todo.map(func(q): return q.n))
		if what == "get" and u.state in ["new", "bad"]: await u._load(); print("UPD after ", u.state)
	if what == "good": u.good(); print("UPD tries ", Boot.read(Boot.DIR + "/state.json").get("tries"))
	if what == "hang":
		var r := Reports.new(); add_child(r); r.step("race solo 3 evo9 cars 4"); print("opened C:\\Users\\Some Body\\x and /Users/somebody/y from 192.168.1.20"); print("READY"); return
	if what == "died": print("UPD died ", Reports.died(), " ", Boot.read(Boot.DIED))
	if what == "send":
		var r := Reports.new(); add_child(r); print("UPD log clean ", not "omebody" in Reports.report().log and not "Some Body" in Reports.report().log and not "192.168" in Reports.report().log and "STEP race solo" in Reports.report().log); print("UPD sent ", await r.send(), " code ", r.code, " still there ", Reports.died())
	if what == "names": for p in [["0.10", "0.9"], ["0.6", "0.6"], ["0.5", "0.6"], ["1.0", "0.9"]]: print("UPD newer ", p, " ", Updates_.whole_new(p[0], p[1]))
	get_tree().quit()
