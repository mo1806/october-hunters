extends RefCounted
static var panels:Dictionary={}
static func body(n:Node3D,id:String) -> void:
	var shell:MeshInstance3D=n.get_node("Body")
	if not panels.has(id):
		var path:="res://visual/"+id+"_panels.res"
		if not ResourceLoader.exists(path): return
		var baked:Resource=load(path)
		var original:ArrayMesh=shell.mesh
		if baked.get_meta("format")!=original.surface_get_format(1) or baked.get_meta("count")!=original.surface_get_array_index_len(1): return
		# Update a private copy so the original model and its LODs remain intact.
		var model:ArrayMesh=original.duplicate()
		model.surface_update_vertex_region(1,0,baked.get_meta("vertices"))
		panels[id]=model
	shell.mesh=panels[id]
static func showroom(n:Node3D,id:String) -> void:
	var cabin:=Cabin.new()
	n.add_child(cabin)
	cabin.build(n,id)
static func finish(id:String,part:StringName,index:int,mat:ShaderMaterial) -> void:
	if part=="Body":
		if mat.get_meta("kind","")=="glass": mat.set_shader_parameter("privacy_glass",1 if id=="cerato" else 2)
		else: mat.set_shader_parameter("kia_part",(10 if id=="cerato" else 20)+index)
	elif part in [&"FL",&"FR",&"RL",&"RR"]:
		mat.set_shader_parameter("machined",true)
