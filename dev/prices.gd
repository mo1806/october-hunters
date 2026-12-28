extends Node
func _ready() -> void:
	Prefs.save_off = true
	for id in Wallet.ranked(): print("P %-10s %.3f %6d  %s" % [id, Wallet.strength(id), Wallet.price(id), Garage.SPECS[id].title])
	get_tree().quit()
