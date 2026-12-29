extends RefCounted
# Which way of drawing suits this computer. Not in boot.gd: what stands there only comes with a whole new version, never with a small update.
const Boot := preload("res://ui/boot.gd")
static func on() -> bool: return RenderingServer.get_current_rendering_method() == "mobile"
static func fine() -> void: if on() and FileAccess.file_exists(TRY): DirAccess.remove_absolute(TRY)   # the menu came up with it
const TRY := "user://drawing.json"
static func weak_card() -> bool:   # part of the processor, or an old small card
	if OS.has_feature("editor") and OS.get_cmdline_user_args().has("--light-test"): return true   # tried on a computer with a real card
	var n := RenderingServer.get_video_adapter_name().to_upper()
	if n.begins_with("APPLE"): return false   # the newer Macs: one chip, but a strong one
	return RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU or RegEx.create_from_string("U?HD GRAPHICS|IRIS|MX\\s?\\d|\\bGT\\s?\\d|GEFORCE 9\\d\\dM?\\b").search(n) != null
# a computer without a real card draws the way phones do: the game starts itself again with that way of drawing. True = it is closing
static func again(tree: SceneTree) -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile") or OS.has_feature("editor") and not OS.get_cmdline_user_args().has("--light-test"): return false
	var c := ConfigFile.new(); c.load("user://settings3.cfg"); var want := int(c.get_value("s", "drawing", 0)); var t := Boot.read(TRY)   # 0 by itself, 1 light, 2 full
	var is_light := RenderingServer.get_current_rendering_method() == "mobile"
	if is_light or want == 2 or want == 0 and not weak_card(): return false
	if OS.get_cmdline_args().has("--rendering-method") or int(t.get("tries", 0)) >= 2: return false   # chosen by hand, or it did not come up that way twice: leave it
	Boot.write(TRY, {"tries": int(t.get("tries", 0)) + 1}); var a := Array(OS.get_cmdline_args()); var u := Array(OS.get_cmdline_user_args())
	var keep := ["--rendering-method", "mobile", "--rendering-driver", RenderingServer.get_current_rendering_driver_name()]   # the engine does not repeat what it was told itself
	var pack := OS.get_executable_path().get_base_dir().path_join("../OctoberHunters.pck"); if OS.get_executable_path().get_base_dir().ends_with("plain") and FileAccess.file_exists(pack): keep += ["--main-pack", pack]   # Plain-Start.bat
	var s := Boot.read(Boot.DIR + "/state.json")   # this start was not a failed one of the update: boot.gd counts the next again
	if int(s.get("tries", 0)) > 0: s.tries = int(s.tries) - 1; Boot.write(Boot.DIR + "/state.json", s)
	OS.set_restart_on_exit(true, PackedStringArray(keep + a + (["--"] + u if u else []))); tree.quit(); return true
