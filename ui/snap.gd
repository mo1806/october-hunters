# Keeps what is on the screen as a picture in the player's own Pictures folder. Gives the name of the file, or nothing.
static func keep(v: Viewport) -> String:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if OS.get_environment("OH_CHECK") == "1": dir = OS.get_environment("OUT")
	if not DirAccess.dir_exists_absolute(dir): DirAccess.make_dir_recursive_absolute(dir)
	var file := "October-%s-%d.png" % [Time.get_datetime_string_from_system().replace(":", "-"), Time.get_ticks_msec()]
	return file if v.get_texture().get_image().save_png(dir.path_join(file)) == OK else ""
