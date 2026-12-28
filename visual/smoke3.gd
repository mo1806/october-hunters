extends SceneTree
class CareerCheck extends "res://visual/club.gd":
	func career(): pass
	func tune(_paid:=false): pass
func _initialize():
	call_deferred("run")
func run():
	var c=CareerCheck.new()
	c.path="user://test-"+str(OS.get_process_id())+".cfg"
	root.add_child(c)
	var id=c.listings()[0]
	c.market_id=id
	var cost=c.quote(id,c.condition())
	c.buy()
	assert(c.profile.cash==1600-cost and c.profile.cars.has(id))
	c.buy()
	assert(c.profile.cash==1600-cost)
	c.award({"place":1,"crashes":2})
	c.upgrade(true,id,3)
	assert(c.profile.xp==60 and c.parts(true,id)[3])
	var replica=CareerCheck.new()
	replica.path=c.path
	root.add_child(replica)
	assert(replica.profile==c.profile)
	c.repair()
	assert(c.profile.cars[id]==100)
	c.sell()
	assert(c.profile.cars.size()==1 and c.profile.id=="aveo")
	c.sell()
	assert(c.profile.cars.size()==1)
	print("CAREER PASS ",id," ",cost," ",c.profile)
	DirAccess.remove_absolute(c.path)
	for key in Garage.SPECS:
		var car=Car.make(key,Color.WHITE)
		for axle in ["FL","FR","RL","RR"]:
			assert(car.body.has_node(axle+"/Rotor"))
		if key=="evo9":
			car.speed=42
			car.brake=1
			car.wheels[2].surf=.6
			for j in 100: car._show(.02)
			assert(car.brake_heat>.72 and car.grime>.24)
			print("BRAKE HEAT ",car.brake_heat," DIRT ",car.grime)
			car.speed=0.
			for j in 60: car._show(.2)
			assert(car.brake_heat<.5)
		car.free()
	print("BRAKE PASS ",Garage.SPECS.size())
	var h=preload("res://visual/meet.gd").new()
	var peer=preload("res://visual/meet.gd").new()
	h.mine={"name":"test","car":"evo9","paint":1}
	peer.mine={"name":"test2","car":"e36","paint":2}
	h.open("")
	peer.open("127.0.0.1")
	for f in 35:
		peer.tick(.1)
		h.tick(.1)
		await process_frame
	print("LAN TEST ",h.cars()," ",peer.cars())
	assert(h.cars().size()==2 and h.cars()==peer.cars())
	h.close()
	peer.close()
	quit()
