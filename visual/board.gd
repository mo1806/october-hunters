extends Node
var lines:Array
var ads:Array
var index:int
var timer:=0.
func _process(d):
	timer-=d
	if timer>0: return
	timer=7.4
	index=(index+1)%ads.size()
	for j in 2: lines[j].text=ads[index][j]
