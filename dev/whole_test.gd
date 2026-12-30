extends Node
# The whole version fetched from inside the game: dev/whole_test.py serves it, breaks the line, and changes a byte.
const U := preload("res://ui/updates.gd")
const Boot := preload("res://ui/boot.gd")
var bad := 0
func ok(w: String, y: bool, more := "") -> void: bad += int(not y); print("WHOLE %s %s %s" % ["ok  " if y else "FAIL", w, more])
func one(kind: String, own: int) -> U:
	Boot.own = own; var u := U.new(); add_child(u); u.from = OS.get_cmdline_user_args()[-1] + kind + "/"; u.asked = false; await u.ask(); return u
func _ready() -> void:
	Prefs.save_off = true; U.play_phone = true; for f in [U.APK, U.CARD]: DirAccess.remove_absolute(f)
	var u := await one("good", 1); ok("an APK that is new enough is left alone", u.state == "", u.state)
	u = await one("good", 0); ok("offered", u.state == "apk", u.words()); ok("0.6 as it was first made goes to the browser", not u._apk_self())
	Boot.own = 0
	for q in [["changed", "apk_bad", false], ["gone", "apk_bad", false], ["breaks", "apk_here", true], ["norange", "apk_here", true]]:
		for f in [U.APK, U.CARD]: DirAccess.remove_absolute(f)
		u = await one(q[0], 0); Boot.own = 0; u.set_meta("t", 1); U.self_ = true; await u._apk_press(); ok(q[0], u.state == q[1] and u._apk_whole() == q[2], "%s | %s | %d bytes" % [u.state, u.words(), u._size(U.APK)])
	u = await one("norange", 0); ok("still here after a restart", u.state == "apk_here", u.state); Boot.own = 1; u.good(); ok("thrown away once installed", not FileAccess.file_exists(U.APK))
	print("WHOLE bad=", bad); get_tree().quit()
