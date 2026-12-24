class_name SwitchedLan
extends RefCounted
## Data link layer of a LAN: switches with access/trunk ports, MAC tables, port security, loops and
## Spanning Tree. Pure logic, no UI. Cables are assumed healthy: broken ones belong to Cabling.
##
## Simplifications: trunks carry every VLAN; STP is one switch for the whole network and picks the
## first switch added as root; port security drops the frames but keeps the link up ("protect" mode).

enum Ping { REPLY, NO_LINK, OUTSIDE, UNREACHABLE, TIMEOUT }

var stp: bool = false
var hosts: Dictionary = {}     # id -> {id, ip, prefix, mac, port}
var switches: Dictionary = {}  # id -> {id, ports: {port id -> {vlan, trunk, allowed_mac}}}
var _links: Array[Array] = []  # [port, port] between switches
var _switch_of: Dictionary = {}


func add_switch(id: String, ports: Array) -> void:
	switches[id] = {"id": id, "ports": {}}
	for p: String in ports:
		switches[id]["ports"][p] = {"vlan": 1, "trunk": false, "allowed_mac": ""}
		_switch_of[p] = id


func add_host(id: String, ip: String, prefix: int, mac: String, port: String = "") -> void:
	hosts[id] = {"id": id, "ip": IPv4.to_int(ip), "prefix": prefix, "mac": mac.to_upper(), "port": port}


func port(port_id: String) -> Dictionary:
	return switches[_switch_of[port_id]]["ports"][port_id]


## Joins two switches. Both ends become trunks.
func link(a: String, b: String) -> void:
	port(a)["trunk"] = true
	port(b)["trunk"] = true
	_links.append([a, b])


func unlink(a: String, b: String) -> void:
	_links = _links.filter(func(l: Array) -> bool: return not (l.has(a) and l.has(b)))


## Links that Spanning Tree keeps blocked: the ones left out of the tree.
func blocked_links() -> Array[Array]:
	if not stp:
		return []
	return _links.filter(func(l: Array) -> bool: return not _tree_links().has(l))


func has_loop() -> bool:
	return _links.size() > _tree_links().size()


## A loop with no Spanning Tree: broadcasts go round for ever and flood these switches.
func stormed_switches() -> Array[String]:
	var out: Array[String] = []
	if stp:
		return out
	for group: Array in _groups():
		var inside: int = _links.filter(func(l: Array) -> bool: return group.has(_switch_of[l[0]])).size()
		if inside >= group.size():  # a tree of n switches has n - 1 links
			for id: String in group:
				out.append(id)
	return out


## The switch port accepts what the host sends.
func is_admitted(host_id: String) -> bool:
	var h: Dictionary = hosts[host_id]
	if str(h["port"]).is_empty():
		return false
	var allowed: String = port(h["port"])["allowed_mac"]
	return allowed.is_empty() or allowed.to_upper() == h["mac"]


## A frame can go from one host to the other: same VLAN and connected switches.
func same_segment(a: String, b: String) -> bool:
	if not is_admitted(a) or not is_admitted(b):
		return false
	var pa: String = hosts[a]["port"]
	var pb: String = hosts[b]["port"]
	return int(port(pa)["vlan"]) == int(port(pb)["vlan"]) and _group_of(_switch_of[pa]).has(_switch_of[pb])


## In a storm the addresses jump from port to port: the table must be shown as unstable.
func is_mac_table_stable(switch_id: String) -> bool:
	return not stormed_switches().has(switch_id)


## MAC table of a switch once every host has talked: [{mac, vlan, port}], sorted by port.
func mac_table(switch_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: Dictionary in hosts.values():
		if not is_admitted(h["id"]):
			continue
		var home: String = _switch_of[h["port"]]
		var via: String = h["port"] if home == switch_id else _port_towards(switch_id, home)
		if not via.is_empty():
			out.append({"mac": h["mac"], "vlan": int(port(h["port"])["vlan"]), "port": via})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return x["port"].naturalnocasecmp_to(y["port"]) < 0 if x["port"] != y["port"] else x["mac"] < y["mac"])
	return out


## Hosts without a gateway: they only reach their own network.
func ping(from: String, to_ip: String) -> Ping:
	var src: Dictionary = hosts[from]
	var ip: int = IPv4.to_int(to_ip)
	if IPv4.is_loopback(ip) or ip == src["ip"]:
		return Ping.REPLY
	if str(src["port"]).is_empty():
		return Ping.NO_LINK
	if not IPv4.contains(IPv4.network_address(src["ip"], src["prefix"]), src["prefix"], ip):
		return Ping.OUTSIDE
	if stormed_switches().has(_switch_of[src["port"]]):
		return Ping.TIMEOUT
	for h: Dictionary in hosts.values():
		if h["ip"] == ip and same_segment(from, h["id"]) \
				and IPv4.contains(IPv4.network_address(h["ip"], h["prefix"]), h["prefix"], src["ip"]):
			return Ping.REPLY
	return Ping.UNREACHABLE


# ---------- tree ----------

## Breadth-first tree over the switches: the links a frame may use.
func _tree_links() -> Array[Array]:
	var used: Array[Array] = []
	var seen: Dictionary = {}
	for root: String in switches:
		if seen.has(root):
			continue
		seen[root] = true
		var queue: Array[String] = [root]
		while not queue.is_empty():
			var id: String = queue.pop_front()
			for l: Array in _links:
				var other: String = _other_side(l, id)
				if not other.is_empty() and not seen.has(other):
					seen[other] = true
					used.append(l)
					queue.append(other)
	return used


func _other_side(l: Array, switch_id: String) -> String:
	if _switch_of[l[0]] == switch_id:
		return _switch_of[l[1]]
	return _switch_of[l[0]] if _switch_of[l[1]] == switch_id else ""


func _group_of(switch_id: String) -> Array[String]:
	var group: Array[String] = [switch_id]
	var i: int = 0
	while i < group.size():
		for l: Array in _links:
			var other: String = _other_side(l, group[i])
			if not other.is_empty() and not group.has(other):
				group.append(other)
		i += 1
	return group


func _groups() -> Array[Array]:
	var out: Array[Array] = []
	for id: String in switches:
		if not out.any(func(g: Array) -> bool: return g.has(id)):
			out.append(_group_of(id))
	return out


## Port of a switch that leads to another one along the tree. "" if there is no way.
func _port_towards(from: String, to: String) -> String:
	var tree: Array[Array] = _tree_links()
	for l: Array in tree:
		var next: String = _other_side(l, from)
		if next.is_empty():
			continue
		var seen: Array[String] = [from, next]
		var i: int = 1
		while i < seen.size():
			for m: Array in tree:
				var other: String = _other_side(m, seen[i])
				if not other.is_empty() and not seen.has(other):
					seen.append(other)
			i += 1
		if seen.has(to):
			return l[0] if _switch_of[l[0]] == from else l[1]
	return ""
