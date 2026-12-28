extends Node
var m
func _ready():
	if OS.get_environment("OH_CHECK")!="1":
		get_tree().quit(2)
		return
	seed(65)
	m=load("res://ui/main.tscn").instantiate()
	add_child(m)
	while not m.show_car: await get_tree().process_frame
	m.club.profile.xp=0
	m.club.profile.id="aveo"
	m.club.cinema=false
	m.club.launch(true,true)
	while not m.race: await get_tree().process_frame
	var race=m.race
	var human=race.racers[0]
	print("ROUTE ",race.START," ",race.FINISH," ",human.car.spec.torque)
	while race.clock<90 and race.state!="done": await get_tree().process_frame
	print("CHECK ",race.state," ",human.time," ",human.s," ",human.place," ",human.resets)
	if race.state!="done": push_error("Race did not finish")
	m._quit_race()
	await get_tree().process_frame
	m._close_lab()
