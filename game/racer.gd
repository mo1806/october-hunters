class_name Racer extends RefCounted
# Everything the race knows about one competitor.
var name := ""
var car: Car
var brain: Node                 # Driver or Rival, only on the computer that drives this car
var human := false
var gone := false               # left the room: nothing of this car is on the road any more
var cop := false               # police: chases, never placed
var held := 0.0                # seconds the police has had this car boxed in
var caught := false
var first := false              # the hunt: began as the hunter
var caught_at := 0.0            # when, and by whom
var caught_by := ""
var catches := 0
var shadowed := false          # police right beside
var local := true
var peer := 1
var seat := 0                   # which local player (0 / 1)
var bot_mate := false           # computer passenger who throws by itself
var s := 0.0
var off := 0.0
var place := 1
var time := 0.0                 # finish time, 0 = still racing
var sure := false               # the place is final: online only the host says so
var combo := 0
var combo_t := 0.0
var best := 0
var score := 0
var item := ""                  # the tool in the hand
var left := 0                   # how many are left
var bag: Array = []             # the tools behind it, in order: [kind, how many]
const HOLDS := 4                # tools a player can carry, the same one twice counts twice; a computer rival carries one
func held_n() -> int: return int(item != "") + bag.size()
func room() -> bool: return held_n() < (HOLDS if human else 1)
func add(kind: String, n: int) -> void:
	if item == "": item = kind; left = n
	else: bag.append([kind, n])
func next(way := 1) -> bool:    # another tool into the hand
	if item == "" or bag.is_empty(): return false
	if way > 0: bag.append([item, left]); var q: Array = bag.pop_front(); item = q[0]; left = q[1]
	else: bag.push_front([item, left]); var q: Array = bag.pop_back(); item = q[0]; left = q[1]
	return true
func spent() -> void:           # the last one is gone: the next tool moves up
	item = ""; left = 0
	if bag.size(): var q: Array = bag.pop_front(); item = q[0]; left = q[1]
func empty() -> void: item = ""; left = 0; bag.clear()
func pack_bag() -> Array:       # for the network: kind, number, kind, number...
	var a := []
	if item != "": a.append_array([item, left])
	for q in bag: a.append_array(q)
	return a
func load_bag(a: Variant) -> void:
	empty()
	if not a is Array: return
	for i in range(0, mini(a.size() - 1, HOLDS * 2), 2):
		if a[i] is String and Items.ALL.has(a[i]) and a[i + 1] is int and a[i + 1] > 0: add(a[i], mini(a[i + 1], Items.ALL[a[i]].n))
# what a passenger on another computer does with the body
var lean := false               # out of the window
var gaze := Vector2.ZERO        # where the eyes look, from straight ahead: to the left, up
var gaze_t := 0.0               # seconds this stays true without news
var wait := 0.0                 # until the next throw
var immune := 0.0
var fx := {}                    # effect -> seconds left
var stuck := 0.0
var away := 0.0                 # seconds off the road or against the traffic
var why := ""
var resets := 0
var fines := 0
var crashes := 0
var aim := Vector3.ZERO         # where the passenger aims, zero = straight ahead
var info := {}                  # car id, colour, for the network
