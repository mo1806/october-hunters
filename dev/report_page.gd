extends Node
# Pictures of the crash page, then of the settings row, in a home of its own: --out FOLDER [--phone] --crash-test
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[a.find("--out") + 1]; preload("res://ui/boot.gd").write("user://died.json", {"at": "page main"})
	var m: Node = load("res://ui/main.tscn").instantiate(); get_tree().root.add_child.call_deferred(m)
	while m.page_name != "report": await get_tree().process_frame
	await shot(out + "_ask.png"); print("focus ", get_viewport().gui_get_focus_owner().text)
	var e := InputEventAction.new(); e.action = "ui_cancel"; e.pressed = true; Input.parse_input_event(e)
	while m.page_name != "main": await get_tree().process_frame
	print("answer ", Prefs.d.reports, " died left ", FileAccess.file_exists("user://died.json")); m._settings(2); await shot(out + "_set.png"); m._fresh(); await shot(out + "_fresh.png"); m._menu(); for i in 60: await get_tree().process_frame
	await shot(out + "_menu.png"); get_tree().quit()
func shot(p: String) -> void:
	for i in 25: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(p)
