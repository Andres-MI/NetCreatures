class_name Cabling
extends RefCounted
## Physical network of a gym puzzle: devices, wall runs and cables. Pure logic, no UI.
## A port id is "<kind><n>": pc1 (computer), r1 (wall socket), p1 (patch panel), sw1 (switch), srv1 (server).

enum Ping { REPLY, NO_LINK, OUTSIDE, UNREACHABLE, NOT_A_HOST, INVALID }

const WIRES: int = 8
## Which kinds of port a cable may join. Also keeps room cables in the room and rack cables in the rack.
const JOINS: Dictionary = {"pc": ["r"], "r": ["pc"], "p": ["sw"], "sw": ["p", "srv"], "srv": ["sw"]}

var devices: Dictionary = {}  # id -> {id, name, kind, ip, ports, powered}
var cables: Dictionary = {}   # id -> {id, name, a, b, last_a, last_b, broken, box, tested}
var _runs: Dictionary = {}    # port -> port at the other side of the wall
var _device_of: Dictionary = {}
var _network: String = ""
var _used_wires: Array = []


## Builds the healthy network and then applies the changes of one fault.
func _init(puzzle: Dictionary, fault_index: int) -> void:
	_network = puzzle["network"]
	_used_wires = puzzle["used_wires"].map(func(w: Variant) -> int: return int(w))
	for d: Dictionary in puzzle["devices"]:
		devices[d["id"]] = {"id": d["id"], "name": d["name"], "kind": d["kind"], "ip": d.get("ip", ""), "ports": d["ports"], "powered": true}
		for p: String in d["ports"]:
			_device_of[p] = d["id"]
	for run: Array in puzzle["runs"]:
		_runs[run[0]] = run[1]
		_runs[run[1]] = run[0]
	for c: Dictionary in puzzle["cables"]:
		_add_cable(c, false)
	var fault: Dictionary = puzzle["faults"][fault_index]
	if bool(fault.get("spares", false)):
		for c: Dictionary in puzzle["spares"]:
			_add_cable(c, true)
	for ch: Dictionary in fault["changes"]:
		if ch.has("device"):
			devices[ch["device"]]["powered"] = bool(ch["powered"])
		elif ch.has("broken"):
			cables[ch["cable"]]["broken"] = _ints(ch["broken"])
		else:
			cables[ch["cable"]][ch["end"]] = ch["plug"] if ch["plug"] != null else ""


func _add_cable(c: Dictionary, in_box: bool) -> void:
	cables[c["id"]] = {"id": c["id"], "name": c["name"], "a": c.get("a", ""), "b": c.get("b", ""),
		"last_a": c.get("a", ""), "last_b": c.get("b", ""), "broken": _ints(c.get("broken", [])), "box": in_box, "tested": false}


static func _ints(values: Array) -> Array:
	return values.map(func(w: Variant) -> int: return int(w))


static func kind_of(port: String) -> String:
	return port.rstrip("0123456789")


# ---------- ports and links ----------

func ports() -> Array:
	return _device_of.keys() + _runs.keys()


func cable_at(port: String) -> Dictionary:
	for c: Dictionary in cables.values():
		if not port.is_empty() and (c["a"] == port or c["b"] == port):
			return c
	return {}


## A cable is good when every wire that this network uses gets through.
func is_healthy(cable_id: String) -> bool:
	return not (cables[cable_id]["broken"] as Array).any(func(w: int) -> bool: return _used_wires.has(w))


## Device port at the other end of the path that starts in a device port, "" if the path is cut.
func far_port(port: String) -> String:
	var at: String = port
	while true:
		var c: Dictionary = cable_at(at)
		if c.is_empty() or not is_healthy(c["id"]):
			return ""
		at = c["b"] if c["a"] == at else c["a"]
		if at.is_empty() or _device_of.has(at):
			return at
		at = _runs[at]
	return ""


## Link LED of a device port: both devices powered and a good path between them.
func link_up(port: String) -> bool:
	var far: String = far_port(port)
	return not far.is_empty() and is_powered(port) and is_powered(far)


func is_powered(port: String) -> bool:
	return bool(devices[_device_of[port]]["powered"])


func ping(from_device: String, ip_text: String) -> Ping:
	var net: Dictionary = _parse_cidr()
	var ip: int = DataValidator.ip_to_int(ip_text.strip_edges())
	if ip < 0:
		return Ping.INVALID
	if IPv4.is_loopback(ip):
		return Ping.REPLY  # loopback never leaves the computer: it works even without a cable
	var src: Dictionary = devices[from_device]
	if not link_up(src["ports"][0]):
		return Ping.NO_LINK
	if ip < int(net["first"]) or ip > int(net["last"]):
		return Ping.OUTSIDE
	if ip == int(net["first"]) or ip == int(net["last"]):
		return Ping.NOT_A_HOST
	for d: Dictionary in devices.values():
		if DataValidator.ip_to_int(d["ip"]) == ip and (d["id"] == from_device or link_up(d["ports"][0])):
			return Ping.REPLY
	return Ping.UNREACHABLE


func _parse_cidr() -> Dictionary:
	var first: int = DataValidator.ip_to_int(_network.get_slice("/", 0))
	return {"first": first, "last": first + (1 << (32 - int(_network.get_slice("/", 1)))) - 1}


## Computers that cannot reach the server.
func failing_computers() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in devices.values():
		if d["kind"] != "pc":
			continue
		for s: Dictionary in devices.values():
			if s["kind"] == "server" and ping(d["id"], s["ip"]) != Ping.REPLY:
				out.append(d["id"])
	return out


func is_solved() -> bool:
	return failing_computers().is_empty()


# ---------- actions ----------

func unplug(cable_id: String, end: String) -> void:
	var c: Dictionary = cables[cable_id]
	if not str(c[end]).is_empty():
		c["last_" + end] = c[end]
	c[end] = ""


## Free ports where this end fits, given where the cable is or was.
func free_ports(cable_id: String, end: String) -> Array[String]:
	var c: Dictionary = cables[cable_id]
	var other: String = "b" if end == "a" else "a"
	var anchor: String = c[other] if not str(c[other]).is_empty() else c["last_" + other]
	var out: Array[String] = []
	for p: String in ports():
		if cable_at(p).is_empty() and (JOINS[kind_of(anchor)] as Array).has(kind_of(p)):
			out.append(p)
	return out


func plug(cable_id: String, end: String, port: String) -> bool:
	if not str(cables[cable_id][end]).is_empty() or not free_ports(cable_id, end).has(port):
		return false
	cables[cable_id][end] = port
	return true


func set_power(device_id: String, on: bool) -> void:
	devices[device_id]["powered"] = on


func can_test(cable_id: String) -> bool:
	return str(cables[cable_id]["a"]).is_empty() and str(cables[cable_id]["b"]).is_empty()


## Cable tester: for each wire 1-8, does it reach the other end? Empty if the cable is still plugged in.
func test_cable(cable_id: String) -> Array[bool]:
	var out: Array[bool] = []
	if not can_test(cable_id):
		return out
	cables[cable_id]["tested"] = true
	for w: int in range(1, WIRES + 1):
		out.append(not (cables[cable_id]["broken"] as Array).has(w))
	return out


func box_cables() -> Array[String]:
	var out: Array[String] = []
	for c: Dictionary in cables.values():
		if c["box"]:
			out.append(c["id"])
	return out


## Puts a cable of the box where another one is (or was) and sends the old one to the box.
## Returns false if the old cable was fine: a part was changed without need.
func replace_cable(old_id: String, new_id: String) -> bool:
	var old: Dictionary = cables[old_id]
	var fresh: Dictionary = cables[new_id]
	for end: String in ["a", "b"]:
		unplug(old_id, end)
	for end: String in ["a", "b"]:
		fresh["last_" + end] = old["last_" + end]
		fresh[end] = old["last_" + end] if cable_at(old["last_" + end]).is_empty() else ""
	old["box"] = true
	fresh["box"] = false
	return not is_healthy(old_id)
