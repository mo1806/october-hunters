extends Control
var face:FontVariation
var u:=0.
var ink:ShaderMaterial
func start(font):
	face=FontVariation.new()
	face.base_font=font.base_font
	face.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):1000}
	face.variation_transform=Transform2D(Vector2(1,0),Vector2(.18,1),Vector2.ZERO)
	ink=ShaderMaterial.new()
	ink.shader=preload("res://visual/film/foil.gdshader")
	material=ink
func update_at(value):
	u=value
	visible=u>=0.
	if visible:
		ink.set_shader_parameter("sweep",lerpf(-.15,1.6,smoothstep(.2,2.,u)))
		queue_redraw()
func _draw():
	if not visible: return
	var k=minf(size.x/1920.,size.y/1080.)
	var px=maxi(30,roundi(184*k))
	var center=size*.5
	var zoom=1.0+.34*exp(-u*9.)+u*.012
	for i in 2:
		var word=["OCTOBER","HUNTERS"][i]
		var rect=face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var scale_x=(934.*k)/rect.x
		var a=clampf((u-i*.075)/.35,0,1)
		var dx=pow(1.-a,3.)*(650 if i else -650)
		var base=center+Vector2((-482+dx+22-25*i)*k,(-20+154*i)*k)*zoom
		draw_set_transform(base,0,Vector2(scale_x*zoom,zoom))
		draw_string(face,Vector2.ZERO,word,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(1,1,1,smoothstep(0.,.12,a)))
