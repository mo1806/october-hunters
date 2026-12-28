extends Node3D
# Which of our objects upload to the card from the wrong thread? Look for errors after each mark.
func _ready() -> void:
	AudioServer.add_bus(); AudioServer.set_bus_name(1, "Cars"); var c := Camera3D.new(); add_child(c)
	for q in [["person", func(): add_child(Person.make("hoodie", false))], ["still", func(): Person.still("tee")], ["model", func(): add_child(Car.model("evo9", Color.RED).node)], ["car", func(): var k := Car.make("evo9", Color.RED); k.freeze = true; add_child(k)], ["cabin", func(): var n := Node3D.new(); add_child(n); var k := Cabin.new(); n.add_child(k); k.build(Car.model("evo9", Color.RED).node, "evo9")], ["npc", func(): var n := Npc.new(); add_child(n); n.setup("sunny16", Color.RED, 0)], ["smoke", func(): add_child(Fx.tyre_smoke())], ["dust", func(): add_child(Fx.dust())], ["flame", func(): add_child(Fx.flame())], ["engine", func(): add_child(Fx.engine_smoke())], ["end", func(): pass]]:
		print("== ", q[0]); q[1].call()
		for i in 12: await get_tree().process_frame
	get_tree().quit()
