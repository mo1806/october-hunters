extends Node3D
# What really stands around the player's car, seen in its paint and glass: two cameras take turns, one photographs the street
# while the picture of the other is shown, then the new one fades in. Computers only, from the medium level up, one player on the screen.
const MINE := 1 << 14          # the layer of the car itself: it is not in its own reflection, and only it shows these pictures
var hero: Car
var two: Array[ReflectionProbe] = []   # the first is a little smaller, so the engine lays it over the second
var reach := 0.0                       # for the checks: how far these cameras see, 0 = by the level
var turn := 0; var t := 0.0; var on := false
static func can() -> bool: return RenderingServer.get_current_rendering_method() == "forward_plus" and not Prefs.phone_like() and not OS.get_environment("NOMIRROR")
func _ready() -> void:
	for i in 2:
		var p := ReflectionProbe.new(); p.size = Vector3(300, 60, 300) - Vector3.ONE * (20 * (1 - i)); p.blend_distance = 0.0; p.update_mode = ReflectionProbe.UPDATE_ONCE; p.reflection_mask = MINE; p.intensity = float(i); p.mesh_lod_threshold = 4.0
		p.cull_mask = 0xfffff & ~MINE & ~Weather.IN & ~(1 << 19); p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; p.visible = false; p.top_level = true; add_child(p); two.append(p)
func _show(yes: bool) -> void:
	on = yes; t = 0.0; turn = 0
	for m in hero.body.find_children("*", "GeometryInstance3D", true, false):
		if yes and m.layers == 1: m.layers = MINE
		elif not yes and m.layers == MINE: m.layers = 1
	for i in 2: two[i].visible = yes; two[i].intensity = float(i); _shoot(i)
	for m in hero.shiny: m.set_shader_parameter("street_seen", 1.0 if yes else 0.0)
func _shoot(i: int) -> void:
	two[i].max_distance = reach if reach else 120.0 if Prefs.d.quality > 1 else 70.0
	two[i].global_position = hero.global_position + Vector3.UP * (1.3 + randf() * 0.01) + hero.linear_velocity * 0.25   # where the car will be when it is shown; the small change makes a standing car's picture new too
func _process(d: float) -> void:
	if not is_instance_valid(hero) or not hero.body: return
	if (Prefs.d.quality > 0) != on: _show(not on); return
	if not on: return
	var wait := 0.25; var fade := 0.45 if Prefs.d.quality > 1 else 0.9
	t += d; two[0].intensity = clampf((t - wait) / fade, 0.0, 1.0) if turn == 0 else 1.0 - clampf((t - wait) / fade, 0.0, 1.0)
	if t >= wait + fade: t = 0.0; turn = 1 - turn; _shoot(turn)   # the hidden one takes the next picture
