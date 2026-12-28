extends Node
# Draws every advert of world/ads.gd into assets/ads: NAME_w.png for billboards (1024 x 480) and NAME_t.png for light boxes and columns (384 x 672).
class Art extends Control:
	var q: Array; var font: Font
	func _draw() -> void:
		var W := size.x; var H := size.y; var tall := H > W; var a := Color(q[4]); var b := Color(q[5]); var ink := Color(q[6])
		draw_polygon([Vector2.ZERO, Vector2(W, 0), Vector2(W, H), Vector2(0, H)], [a.lightened(0.10), a, a.darkened(0.22), a.darkened(0.08)])
		var c := Vector2(W * 0.5, H * 0.35) if tall else Vector2(W * 0.21, H * 0.5); var R := W * 0.40 if tall else H * 0.40
		if tall: draw_colored_polygon([Vector2(0, H * 0.10), Vector2(W, H * 0.02), Vector2(W, H * 0.50), Vector2(0, H * 0.60)], Color(b, 0.92))
		else: draw_colored_polygon([Vector2(0, 0), Vector2(W * 0.46, 0), Vector2(W * 0.36, H), Vector2(0, H)], Color(b, 0.92))
		draw_circle(c, R, Color(a, 0.95), true, -1, true); draw_arc(c, R * 0.93, 0, TAU, 96, Color(1, 1, 1, 0.75), R * 0.025, true)
		draw_set_transform(c, 0, Vector2.ONE * R / 100.0); call("_" + q[7], a, b); draw_set_transform(Vector2.ZERO)
		if tall: _say(q[1], Vector2(W * 0.05, H * 0.725), W * 0.9, 84, ink); _say(q[2], Vector2(W * 0.05, H * 0.855), W * 0.9, 48, ink); _say(q[3], Vector2(W * 0.05, H * 0.94), W * 0.9, 38, Color(ink, 0.9))
		else: _say(q[1], Vector2(W * 0.47, H * 0.40), W * 0.50, 140, ink); _say(q[2], Vector2(W * 0.47, H * 0.69), W * 0.50, 80, ink); _say(q[3], Vector2(W * 0.45, H * 0.89), W * 0.52, 58, Color(ink, 0.9))
	func _say(s: String, p: Vector2, w: float, z: int, col: Color) -> void:
		var l := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var k := int(z * minf(1.0, w / l)); draw_string(font, p, s, HORIZONTAL_ALIGNMENT_CENTER, w, k, col)
	func rr(r: Rect2, c: Color, rad := 8.0) -> void: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(int(rad)); s.anti_aliasing_size = 0.6; draw_style_box(s, r)
	const W_ := Color(0.97, 0.97, 0.96); const K := Color(0.08, 0.08, 0.10)
	func _phone(a: Color, b: Color) -> void:
		rr(Rect2(-31, -66, 62, 132), K, 12); rr(Rect2(-27, -61, 54, 122), W_, 9); rr(Rect2(-27, -61, 54, 40), b if b.get_luminance() < 0.75 else a, 9)
		for i in 4: rr(Rect2(-20 + i * 11, -28 - i * 7, 8, 7 + i * 7), W_, 2)
		for i in 3: rr(Rect2(-20, -10 + i * 20, 40 - i * 8, 10), Color(a, 0.75), 4)
	func _can(a: Color, b: Color) -> void:
		draw_colored_polygon([Vector2(-26, -66), Vector2(26, -66), Vector2(34, -54), Vector2(34, 54), Vector2(26, 66), Vector2(-26, 66), Vector2(-34, 54), Vector2(-34, -54)], Color(0.80, 0.82, 0.85))
		draw_rect(Rect2(-34, -50, 68, 100), a.lightened(0.05)); draw_colored_polygon([Vector2(-34, 10), Vector2(34, -26), Vector2(34, 14), Vector2(-34, 50)], b); draw_rect(Rect2(-28, -50, 7, 100), Color(1, 1, 1, 0.35))
		for q_ in [Vector2(10, -8), Vector2(-12, 30), Vector2(16, 34), Vector2(-4, -34)]: draw_circle(q_, 3.4, Color(1, 1, 1, 0.8), true, -1, true)
	func _bag(a: Color, b: Color) -> void:
		draw_colored_polygon([Vector2(-42, -62), Vector2(42, -62), Vector2(36, 0), Vector2(44, 64), Vector2(-44, 64), Vector2(-36, 0)], b); draw_rect(Rect2(-42, -66, 84, 9), W_); draw_rect(Rect2(-44, 58, 88, 9), W_)
		for i in 5: draw_set_transform_matrix(get_transform_()); draw_colored_polygon(_oval(Vector2(-22 + i * 11, 26 - absf(i - 2) * -5), 16, 11, i * 0.5), Color(0.98, 0.80, 0.30).darkened(i * 0.05))
		rr(Rect2(-28, -40, 56, 26), a, 6)
	func get_transform_() -> Transform2D: var tall := size.y > size.x; var c := Vector2(size.x * 0.5, size.y * 0.35) if tall else Vector2(size.x * 0.21, size.y * 0.5); return Transform2D(0, Vector2.ONE * (size.x * 0.40 if tall else size.y * 0.40) / 100.0, 0, c)
	func _oval(o: Vector2, x: float, y: float, turn := 0.0, from := 0.0, to := TAU) -> PackedVector2Array:
		var r := PackedVector2Array()
		for i in 33: r.append(o + Vector2(cos(lerpf(from, to, i / 32.0)) * x, sin(lerpf(from, to, i / 32.0)) * y).rotated(turn))
		return r
	func _bread(_a: Color, _b: Color) -> void:
		draw_colored_polygon(_oval(Vector2(0, 6), 66, 38), Color(0.70, 0.40, 0.14)); draw_colored_polygon(_oval(Vector2(0, 0), 62, 33), Color(0.90, 0.62, 0.26))
		for i in 5: draw_arc(Vector2(-42 + i * 21, 26), 34, -PI * 0.72, -PI * 0.36, 16, Color(0.66, 0.36, 0.12), 5, true)
	func _milk(a: Color, b: Color) -> void:
		draw_colored_polygon([Vector2(-32, -34), Vector2(0, -62), Vector2(32, -34)], Color(0.86, 0.88, 0.9)); draw_rect(Rect2(-14, -72, 28, 14), W_); draw_rect(Rect2(-32, -34, 64, 100), W_); draw_rect(Rect2(-32, 4, 64, 34), b if b.get_luminance() < 0.75 else a)
		draw_colored_polygon(_oval(Vector2(0, -12), 12, 9), a); draw_colored_polygon(_oval(Vector2(0, 52), 20, 5), Color(0.8, 0.84, 0.9))
	func _cup(_a: Color, _b: Color) -> void:
		draw_arc(Vector2(40, 8), 20, -PI * 0.5, PI * 0.5, 24, W_, 9, true); draw_colored_polygon([Vector2(-44, -22), Vector2(44, -22), Vector2(32, 48), Vector2(-32, 48)], W_); draw_colored_polygon(_oval(Vector2(0, -22), 44, 10), Color(0.36, 0.18, 0.08)); rr(Rect2(-56, 50, 112, 9), W_, 5)
		for i in 3: draw_polyline([Vector2(-20 + i * 20, -40), Vector2(-14 + i * 20, -50), Vector2(-24 + i * 20, -60), Vector2(-18 + i * 20, -72)], Color(1, 1, 1, 0.85), 4.5, true)
	func _burger(_a: Color, _b: Color) -> void:
		draw_colored_polygon(_oval(Vector2(0, -8), 60, 46, 0, PI, TAU), Color(0.90, 0.58, 0.22)); rr(Rect2(-64, -8, 128, 12), Color(0.35, 0.68, 0.20), 6); rr(Rect2(-60, 3, 120, 10), Color(0.86, 0.14, 0.10), 5); draw_colored_polygon([Vector2(-60, 12), Vector2(60, 12), Vector2(38, 24), Vector2(14, 14), Vector2(-12, 26), Vector2(-34, 14)], Color(1, 0.80, 0.16)); rr(Rect2(-60, 17, 120, 17), Color(0.34, 0.17, 0.08), 8); rr(Rect2(-58, 34, 116, 22), Color(0.88, 0.56, 0.22), 11)
		for q_ in [Vector2(-28, -32), Vector2(-6, -42), Vector2(18, -36), Vector2(34, -24), Vector2(-42, -20), Vector2(4, -26)]: draw_colored_polygon(_oval(q_, 4.5, 2.6, 0.5), Color(1, 0.94, 0.78))
	func _bowl(_a: Color, _b: Color) -> void:
		draw_colored_polygon(_oval(Vector2(0, -8), 58, 34, 0, PI, TAU), Color(0.92, 0.72, 0.36)); draw_colored_polygon(_oval(Vector2(0, -26), 34, 16), Color(0.78, 0.12, 0.05))
		for i in 12: draw_arc(Vector2(-34 + (i * 29) % 70, -24 + (i * 13) % 16), 7, i, i + 3.4, 10, Color(0.42, 0.20, 0.06), 3.4, true)
		draw_colored_polygon(_oval(Vector2(0, -8), 64, 62, 0, 0, PI), W_); rr(Rect2(-24, 48, 48, 9), W_, 3)
	func _box(a: Color, b: Color) -> void:
		var o := Color(0.80, 0.60, 0.36); draw_colored_polygon([Vector2(0, -56), Vector2(58, -28), Vector2(0, 0), Vector2(-58, -28)], o.lightened(0.2)); draw_colored_polygon([Vector2(-58, -28), Vector2(0, 0), Vector2(0, 62), Vector2(-58, 34)], o); draw_colored_polygon([Vector2(58, -28), Vector2(0, 0), Vector2(0, 62), Vector2(58, 34)], o.darkened(0.2))
		draw_colored_polygon([Vector2(-36, -38.5), Vector2(-22, -45.5), Vector2(36, -17.5), Vector2(22, -10.5)], b if b.get_luminance() < 0.8 else a); draw_colored_polygon([Vector2(22, -10.5), Vector2(36, -17.5), Vector2(36, 2), Vector2(22, 9)], (b if b.get_luminance() < 0.8 else a).darkened(0.2))
	func _card(a: Color, b: Color) -> void:
		rr(Rect2(-52, -44, 104, 66), b.darkened(0.15), 9); rr(Rect2(-62, -26, 112, 72), W_, 9); draw_rect(Rect2(-62, -10, 112, 14), K); rr(Rect2(-52, 14, 20, 15), Color(0.90, 0.72, 0.26), 3); rr(Rect2(-24, 16, 60, 6), Color(a if a.get_luminance() < 0.7 else b, 0.8), 3); rr(Rect2(-24, 28, 40, 6), Color(0.6, 0.6, 0.64), 3)
	func _house(a: Color, b: Color) -> void:
		rr(Rect2(-58, -20, 60, 76), W_, 2); rr(Rect2(-4, -52, 58, 108), Color(0.90, 0.88, 0.83), 2); draw_rect(Rect2(-64, -27, 70, 8), b); draw_rect(Rect2(-8, -60, 68, 9), b)
		for y in 4:
			for x in 2: rr(Rect2(6 + x * 23, -42 + y * 24, 15, 14), a.lightened(0.15), 1)
		for y in 2:
			for x in 2: rr(Rect2(-50 + x * 24, -8 + y * 26, 16, 15), a.lightened(0.15), 1)
		draw_circle(Vector2(-58, 44), 14, Color(0.20, 0.50, 0.22), true, -1, true); draw_circle(Vector2(60, 44), 14, Color(0.20, 0.50, 0.22), true, -1, true); draw_rect(Rect2(-76, 55, 152, 5), Color(0.20, 0.50, 0.22))
	func _car(a: Color, b: Color) -> void:
		var c := W_ if a.get_luminance() < 0.6 else b
		draw_colored_polygon([Vector2(-70, 22), Vector2(-68, 2), Vector2(-46, -6), Vector2(-26, -32), Vector2(22, -32), Vector2(44, -6), Vector2(68, 0), Vector2(72, 22)], c); draw_colored_polygon([Vector2(-36, -6), Vector2(-22, -26), Vector2(-3, -26), Vector2(-3, -6)], K); draw_colored_polygon([Vector2(3, -26), Vector2(19, -26), Vector2(34, -6), Vector2(3, -6)], K)
		rr(Rect2(60, 3, 11, 7), Color(1, 0.86, 0.45), 2); rr(Rect2(-70, 4, 8, 7), Color(0.9, 0.1, 0.08), 2)
		for x in [-42.0, 42.0]: draw_circle(Vector2(x, 24), 17, K, true, -1, true); draw_circle(Vector2(x, 24), 9.5, Color(0.75, 0.77, 0.80), true, -1, true)
	func _oil(a: Color, b: Color) -> void:
		draw_colored_polygon([Vector2(-38, 62), Vector2(-38, -30), Vector2(-14, -48), Vector2(38, -48), Vector2(38, 62)], b); rr(Rect2(8, -66, 24, 20), K, 3); draw_colored_polygon([Vector2(-26, -26), Vector2(-10, -38), Vector2(-2, -38), Vector2(-2, -12), Vector2(-26, -12)], a); rr(Rect2(-28, 0, 56, 44), W_, 4)
		draw_circle(Vector2(0, 26), 10, Color(0.88, 0.58, 0.10), true, -1, true); draw_colored_polygon([Vector2(-9.4, 22), Vector2(9.4, 22), Vector2(0, 6)], Color(0.88, 0.58, 0.10))
func _ready() -> void:
	var font: Font = load("res://assets/fonts/Cairo.ttf"); var bold := FontVariation.new(); bold.base_font = font; bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	for s in [["_w", Vector2i(1024, 480)], ["_t", Vector2i(384, 672)]]:
		var v := SubViewport.new(); v.size = s[1]; v.msaa_2d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var a := Art.new(); a.size = s[1]; a.font = bold; v.add_child(a)
		for q in Ads.ALL:
			a.q = q; a.queue_redraw(); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("res://assets/ads/%s%s.png" % [q[0], s[0]])
	print("ADS %d" % Ads.ALL.size()); get_tree().quit()
