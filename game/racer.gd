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
var shadowed := false          # police right beside
var local := true
var peer := 1
var seat := 0                   # which local player (0 / 1)
var bot_mate := false           # computer passenger who throws by itself
var s := 0.0
var off := 0.0
var place := 1
var time := 0.0                 # finish time, 0 = still racing
var combo := 0
var combo_t := 0.0
var best := 0
var score := 0
var item := ""
var left := 0                   # how many are left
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
