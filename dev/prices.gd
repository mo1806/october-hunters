extends Node
func _ready() -> void:
	Prefs.save_off = true
	for id in Wallet.ranked(): print("P %-10s %.1f %6d  %s" % [id, Wallet.lap(id), Wallet.price(id), Garage.SPECS[id].title])
	get_tree().quit()
