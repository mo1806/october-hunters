extends Sprite3D
# The microphone over somebody's head: large over the car where friends meet, small over it in a race.
# White: open. Green and beating: speaking. Grey with a red stroke: closed. Nothing at all when the game has no voices.
var net: Node
var r: Racer
var race: Node
var big := false
var is_now := -1
var beat := 0.0
static var signs := []
static func make(race_: Node, net_: Node, r_: Racer) -> Sprite3D:
	var s: Sprite3D = load("res://game/mic_tag.gd").new(); s.race = race_; s.net = net_; s.r = r_; s.big = race_.cfg.has("meet"); return s
static func state(n: Node, peer: int) -> int:   # 0 no voices, 1 closed, 2 open, 3 speaking. Whoever sits in this car counts
	var t: Node = n.get("talk") if n and n.on else null
	if not t: return 0
	var best := 1
	for p in n.people:
		if p != peer and n.people[p].ride != peer: continue
		var o: bool = t.open if p == n.id else t.them.get(p, {}).get("open", false); best = maxi(best, 3 if o and t.speaking(p) else 2 if o else 1)
	return best
static func sign_(k: int) -> Texture2D:   # 1 closed, 2 open, 3 speaking; drawn once, dot by dot
	if signs.is_empty():
		signs = [null]
		for q in [[Color("40444c"), Color("c9ccd2"), true], [Color("20242c"), Color.WHITE, false], [Color("17a34a"), Color.WHITE, false]]:
			var N := 96; var im := Image.create(N, N, true, Image.FORMAT_RGBA8)
			for y in N:
				for x in N:
					var p := Vector2(x - 47.5, y - 47.5) / 48.0; var c := Color(q[0], smoothstep(0.98, 0.94, p.length())); var a := p - Vector2(0, clampf(p.y, -0.36, -0.02))   # the head, a rounded bar
					var d := a.length() - 0.17; var o := p - Vector2(0, -0.02); if o.y > 0.0: d = minf(d, absf(o.length() - 0.33) - 0.045)
					d = minf(d, maxf(absf(p.x) - 0.045, absf(p.y - 0.42) - 0.12)); d = minf(d, maxf(absf(p.x) - 0.2, absf(p.y - 0.54) - 0.045)); c = c.lerp(Color(q[1], c.a), smoothstep(0.02, -0.02, d))
					if q[2]: c = c.lerp(Color(1, 0.22, 0.16, c.a), smoothstep(0.02, -0.02, maxf(absf(p.x - p.y) * 0.7071 - 0.065, p.length() - 0.72)))
					im.set_pixel(x, y, c)
			im.generate_mipmaps(); signs.append(ImageTexture.create_from_image(im))
	return signs[k]
func _ready() -> void:
	top_level = true; billboard = BaseMaterial3D.BILLBOARD_ENABLED; shaded = false; pixel_size = (0.62 if big else 0.42) / 96.0; visibility_range_end = 140.0; texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; visible = false
func _process(d: float) -> void:
	var s: int = state(net, r.peer) if not r.gone else 0; var on: bool = s > 0 and not (big and race.shooting) and (big or not r.local)
	if on and r.local and not race.walkers.has(r) and (race.cams[r].within() or big and race.duel.mine()): on = false   # not in front of our own eyes
	if visible != on: visible = on
	if not on: return
	if s != is_now: is_now = s; texture = sign_(s)
	beat = beat + d * 7.0 if s == 3 else 0.0; 
	var w: Node3D = race.walkers.get(r) if big else null; var o: Node3D = w if w else r.car
	var p := o.get_global_transform_interpolated().origin; var eye := get_viewport().get_camera_3d(); var k := clampf(eye.global_position.distance_to(p) / (9.0 if big else 14.0), 0.3, 1.0) if eye else 1.0   # close by it does not fill the picture
	scale = Vector3.ONE * k * (1.0 + 0.13 * absf(sin(beat))); global_position = p + Vector3.UP * (((2.20 if not r.local else 1.92) if w else r.car.size.y + (0.85 if not r.local else 0.3)) + 0.33 * k if big else r.car.size.y + 0.76 + 0.24 * k)
