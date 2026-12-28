extends MeshInstance3D
# A digital billboard: changes to the next advert of this race every few seconds, only while somebody can see it.
var index := 0
var timer := 0.0
func _process(d: float) -> void:
	timer -= d
	if timer > 0.0: return
	timer = 8.0 + index % 3; index = (index + 5) % Ads.WIDE; material_override = Ads.wide[index]
