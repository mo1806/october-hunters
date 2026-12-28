extends Node
# Exercise stage 1 with the same collisions, scenery and traffic as a local race.
func _ready():
	if OS.get_environment("OH_CHECK")!="1":
		get_tree().quit(2)
		return
	seed(290)
	Prefs.save_off=true
	var m=load("res://ui/main.tscn").instantiate()
	add_child(m)
	while not m.show_car: await get_tree().process_frame
	m.club.cinema=false
	var cfg={"mode":"solo","seed":43,"traffic":35,"level":1,"damage":true,"radar":false,"stage":1,"sky":0,"auto":true}
	m._launch(cfg,[{"name":"QA","car":"cerato","paint":0,"human":true}])
	while not m.race: await get_tree().process_frame
	var race=m.race
	var r=race.racers[0]
	var previous=-1
	var bad=0
	var total=0
	var space=m.world.get_world_3d().direct_space_state
	while race.clock<390 and race.state!="done":
		await get_tree().physics_frame
		var k=m.world.piece_at(r.s)
		if previous==k: continue
		previous=k
		# Fixed frame tests can outrun the scenery thread. Wait for the actual collision shapes.
		if not m.world.pieces.has(k):
			race.process_mode=Node.PROCESS_MODE_DISABLED
			while not m.world.pieces.has(k): await get_tree().process_frame
			race.process_mode=Node.PROCESS_MODE_PAUSABLE
		await get_tree().physics_frame
		var edges=m.world.road().edge
		for s in range(ceili(edges[k]),mini(6310,ceili(edges[k+1])),2):
			for off in [-5.4,-1.8,1.8,5.4]:
				var p=race.lane.at(s,off)
				var q=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.75,p-Vector3.UP*.3,1)
				var hit=space.intersect_ray(q)
				if hit.is_empty() or absf(hit.position.y-p.y)>.08 or hit.collider.get_meta("kind","")!="road":
					if bad<12: print("CHECK SURFACE ",s," ",off," ",hit)
					bad+=1
				total+=1
		print("SAMPLED ",k," ",total," ",bad)
	print("STAGE1 ",race.state," seconds ",r.time," metres ",r.s," resets ",r.resets," samples ",total," bad ",bad)
	var failed=bad>0 or total<12620 or race.state!="done"
	m._quit_race()
	await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
