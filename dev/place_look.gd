extends Node
# Pictures of Mall of Arabia, Arkan and Hyper One. Arguments: names of views (all of them without). Env OUT = name before the number, SKY = weather number (1 night), Q = quality.
# [metres along the first stretch, metres left, height, look metres, look left, look height, fov]
const V := {
	"mall_road": [70, 3, 1.7, 250, 150, 6, 66], "mall_gates": [335, 60, 2.2, 342, 160, 6, 74], "mall_air": [120, -40, 120, 460, 230, 0, 66], "mall_east": [640, 100, 3.0, 800, 180, 8, 70], "mall_top": [480, 120, 620, 480, 260, 0, 70], "mall_one": [40, 62, 3.0, 128, 132, 8, 74], "mall_new": [676, 78, 3.0, 677, 150, 8, 70], "mall_tower": [372, 116, 1.8, 384, 146, 7, 66], "mall_cube": [690, 126, 1.8, 676, 150, 8, 72], "mall_disc": [168, 82, 1.8, 137, 124, 8, 78], "mall_mid": [560, 70, 4, 480, 150, 6, 66],
	"arkan_road": [3700, 3, 1.7, 3840, 130, 10, 64], "arkan_front": [3790, 88, 2.4, 3860, 150, 10, 74], "arkan_air": [3640, 0, 70, 3870, 220, 0, 62], "arkan_sign": [3850, 92, 2.4, 3905, 150, 10, 70], "arkan_bars": [3775, 285, 6, 3779, 380, 9, 74], "arkan_gate": [3768, 112, 1.8, 3790, 137, 6, 74], "arkan_tower": [3850, 108, 1.8, 3872, 148, 14, 80], "arkan_top": [3880, 130, 420, 3880, 260, 0, 60],
	"hyper_road": [5660, 3, 1.7, 5790, 180, 9, 60], "hyper_front": [5742, 122, 3.2, 5796, 186, 9, 70], "hyper_air": [5650, 60, 60, 5800, 230, 0, 60], "hyper_side": [5930, 130, 4, 5838, 205, 9, 62], "hyper_near": [5768, 160, 1.8, 5782, 184, 7, 76], "hyper_drum": [5868, 166, 1.8, 5836, 194, 9, 74], "hyper_top": [5800, 180, 300, 5800, 235, 0, 60]}
func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720)); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var w: Node3D = load("res://world/corridor.tscn").instantiate(); w.game = true; add_child(w)
	while (await w.built) < 1.0: pass
	Prefs.d.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 1; Prefs.d.full = false; Prefs.apply(w, get_viewport())
	if OS.has_environment("SKY"): Weather.apply(w, int(OS.get_environment("SKY")))
	var c := Camera3D.new(); add_child(c); c.make_current(); c.far = 5000; var b: float = w.base(); var n := OS.get_cmdline_user_args(); if n.is_empty(): n = PackedStringArray(V.keys())
	for i in 60: await RenderingServer.frame_post_draw
	for k in n:
		var v: Array = V[k]; c.global_position = w.at(b + v[0], v[1], v[2]); c.look_at(w.at(b + v[3], v[4], v[5])); c.fov = v[6]
		for i in 24: await get_tree().process_frame
		await RenderingServer.frame_post_draw; RenderingServer.force_sync(); await RenderingServer.frame_post_draw
		var g := 0.0; var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
		for i in 20: await get_tree().process_frame; g += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 20.0
		get_viewport().get_texture().get_image().save_jpg("user://%s_%s.jpg" % [OS.get_environment("OUT") if OS.has_environment("OUT") else "now", k], 0.92)
		print("%s: card %.1f ms, %d draws, %d k tris" % [k, g, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()
