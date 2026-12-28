extends RefCounted
const PORT:=24682
var link:PacketPeerUDP
var mine:Dictionary
var peers:={}
var guests:=[]
var host:=""
var countdown:=0.0
var status:="عرض محلي"
var last:=0
func close():
	if link: link.close()
	link=null
	peers.clear()
	guests.clear()
func local(ip:String):
	if not ip.is_valid_ip_address() or ip.contains(":"): return false
	var a=ip.split(".")
	return a[0] in ["10","127"] or ip.begins_with("192.168.") or (a[0]=="172" and int(a[1]) in range(16,32))
func open(ip:String):
	close()
	host=ip
	if host!="" and not local(ip): status="اكتب عنوان محلي صحيح"; return
	link=PacketPeerUDP.new()
	if link.bind(PORT if not host else 0,"0.0.0.0")!=OK: status="المنفذ مش متاح"; close(); return
	last=Time.get_ticks_msec()
	status="مستني صحابك" if not host else "جاري الاتصال"
	countdown=0
func valid(q):
	return q is Dictionary and q.get("car") is String and Garage.SPECS.has(q.car) and q.get("paint") is float and int(q.paint) in range(Garage.PAINTS.size()) and q.get("name") is String and q.name.length()<=22 and not q.name.contains("\n")
func send(ip,port,what):
	link.set_dest_address(ip,port)
	link.put_packet(JSON.stringify(what).to_utf8_buffer())
func cars():
	if host and guests: return guests
	return [mine]+peers.values().map(func(p): return p.car)
func tick(d):
	if not link: return
	var now=Time.get_ticks_msec()
	for i in mini(link.get_available_packet_count(),16):
		var b=link.get_packet()
		var ip=link.get_packet_ip()
		var port=link.get_packet_port()
		if b.size()>1400 or not local(ip): continue
		var q=JSON.parse_string(b.get_string_from_utf8())
		if not host and valid(q):
			var id=ip+str(":")+str(port)
			if peers.size()>=4 and not peers.has(id): continue
			q.paint=int(q.paint)
			peers[id]={"ip":ip,"port":port,"car":q,"at":now}
		elif host==ip and port==PORT and q is Array and q.size() in range(1,6) and q.all(valid):
			for c in q: c.paint=int(c.paint)
			guests=q
			last=now
			status="متصل"
	countdown-=d
	if countdown>0: return
	countdown=.8
	if host:
		send(host,PORT,mine)
		if now-last>4300: guests=[]; status="مفيش رد من المضيف"
	else:
		for id in peers.keys():
			if now-peers[id].at>3900: peers.erase(id)
		status="المضيف"
		for p in peers.values(): send(p.ip,p.port,cars())
