extends SceneTree
# The first start: "steady" is on for phones and off for computers, and a saved choice stays. Headless, with a HOME of its own, once with -- --phone and once without.
func _init() -> void: call_deferred("run")
func run() -> void:
	var phone := Prefs.phone_like(); var bad := 0
	Prefs.read(); bad += int(Prefs.d.steady != phone)
	Prefs.d.steady = not phone; Prefs.save(); Prefs.d.steady = phone
	Prefs.read(); bad += int(Prefs.d.steady == phone)
	print("STEADY DEFAULT phone=", phone, " bad=", bad); quit(bad)
