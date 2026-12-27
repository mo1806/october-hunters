extends Node
# Can this connection host an internet game? Reads only: no port is opened and no address is printed.
func _ready() -> void:
	var u := UPNP.new(); var r := u.discover(3000); var g := u.get_gateway() if r == UPNP.UPNP_RESULT_SUCCESS and u.get_device_count() else null; var ip := u.query_external_address() if g and g.is_valid_gateway() else ""
	print("ROUTER discover %d gateway %s address %s" % [r, g != null and g.is_valid_gateway(), "none" if ip == "" else "behind the provider" if Net.inside(ip) else "public"])
	print("ROUTER codes ok %s" % [["41.33.10.7", "100.101.2.3", "255.255.255.255"].all(func(a): return Net.decode(Net.encode(a)) == a)]); get_tree().quit()
