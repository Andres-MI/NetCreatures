class_name CaptureNetwork
extends RefCounted
## A player-owned capture network (pure logic, serializable).
## Conflict model: the creature that held the IP first stays in `devices`;
## the newcomer is only in `_conflicts` (uid -> {ip, other}). Both are blocked.
## A creature assigned the gateway IP (the Router's) is placed in `devices`
## and blocked; the network has no exit until it is moved away.

enum AssignResult {
	OK,
	INVALID_FORMAT,
	OUT_OF_RANGE,
	NETWORK_ADDRESS,
	BROADCAST_ADDRESS,
	GATEWAY_CONFLICT,
	IP_CONFLICT,
}

const MESSAGE_KEYS: Dictionary = {
	AssignResult.OK: "assign.ok",
	AssignResult.INVALID_FORMAT: "assign.invalid_format",
	AssignResult.OUT_OF_RANGE: "assign.out_of_range",
	AssignResult.NETWORK_ADDRESS: "assign.network_address",
	AssignResult.BROADCAST_ADDRESS: "assign.broadcast_address",
	AssignResult.GATEWAY_CONFLICT: "assign.gateway_conflict",
	AssignResult.IP_CONFLICT: "assign.ip_conflict",
}

var address: String = ""
var prefix: int = 24
var gateway: String = ""
var router_installed: bool = false
## ip_string -> creature uid
var devices: Dictionary = {}
## uid -> true
var blocked: Dictionary = {}
## newcomer uid -> {"ip": String, "other": owner uid}
var _conflicts: Dictionary = {}


static func message_key(result: int) -> String:
	return MESSAGE_KEYS.get(result, "assign.unknown")


static func create(p_address: String, p_prefix: int, p_gateway: String, p_router: bool = true) -> CaptureNetwork:
	var n := CaptureNetwork.new()
	n.address = p_address
	n.prefix = p_prefix
	n.gateway = p_gateway
	n.router_installed = p_router
	return n


## Pure check of `ip_text` against this network (no state change).
func check(ip_text: String) -> int:
	var ip: int = IPv4.parse(ip_text)
	if ip < 0:
		return AssignResult.INVALID_FORMAT
	var net: int = IPv4.parse(address)
	if not IPv4.contains(net, prefix, ip):
		return AssignResult.OUT_OF_RANGE
	if ip == IPv4.network_address(net, prefix):
		return AssignResult.NETWORK_ADDRESS
	if ip == IPv4.broadcast_address(net, prefix):
		return AssignResult.BROADCAST_ADDRESS
	if ip == IPv4.parse(gateway):
		return AssignResult.GATEWAY_CONFLICT
	if devices.has(IPv4.from_int(ip)):
		return AssignResult.IP_CONFLICT
	return AssignResult.OK


## Assign (or move) creature `uid` to `ip_text`. Invalid input (format, range,
## network, broadcast) leaves the state untouched. Conflicts place the creature.
func assign(uid: String, ip_text: String) -> int:
	var ip: int = IPv4.parse(ip_text)
	var canon: String = IPv4.from_int(ip) if ip >= 0 else ""
	# Re-assigning the same free-of-conflict IP it already owns is a no-op.
	if ip >= 0 and devices.get(canon, "") == uid and canon != gateway:
		return AssignResult.OK
	var res: int = check(ip_text)
	if res == AssignResult.INVALID_FORMAT or res == AssignResult.OUT_OF_RANGE \
			or res == AssignResult.NETWORK_ADDRESS or res == AssignResult.BROADCAST_ADDRESS:
		return res
	release(uid)
	match res:
		AssignResult.OK:
			devices[canon] = uid
		AssignResult.GATEWAY_CONFLICT:
			devices[canon] = uid
			blocked[uid] = true
		AssignResult.IP_CONFLICT:
			var owner: String = devices[canon]
			_conflicts[uid] = {"ip": canon, "other": owner}
			blocked[uid] = true
			blocked[owner] = true
	return res


## Remove a creature from this network. If it was in a conflict, its partner(s)
## are unblocked; a displaced newcomer takes over the IP.
func release(uid: String) -> void:
	if _conflicts.has(uid):
		_conflicts.erase(uid)
	else:
		for ip: String in devices.keys():
			if devices[ip] != uid:
				continue
			devices.erase(ip)
			# Newcomers waiting for this IP: the first takes it, the rest now conflict with it.
			var heirs: Array = []
			for n: String in _conflicts.keys():
				if _conflicts[n]["ip"] == ip:
					heirs.append(n)
			if not heirs.is_empty():
				var heir: String = heirs[0]
				_conflicts.erase(heir)
				devices[ip] = heir
				for n: String in heirs.slice(1):
					_conflicts[n]["other"] = heir
			break
	_refresh_blocked()


## Blocked = anyone in a conflict (owner or newcomer) or sitting on the gateway.
func _refresh_blocked() -> void:
	blocked.clear()
	for n: String in _conflicts.keys():
		blocked[n] = true
		blocked[_conflicts[n]["other"]] = true
	if devices.has(gateway):
		blocked[devices[gateway]] = true


func reassign(uid: String, ip_text: String) -> int:
	return assign(uid, ip_text)


func is_blocked(uid: String) -> bool:
	return blocked.has(uid)


func has_exit() -> bool:
	return router_installed and not devices.has(gateway)


## Free usable host addresses (excludes gateway, which the Router owns).
func free_ip_count() -> int:
	var total: int = IPv4.host_count(prefix) - 1  # minus gateway
	var used: int = 0
	for ip: String in devices.keys():
		if ip != gateway:
			used += 1
	return maxi(total - used, 0)


func to_dict() -> Dictionary:
	return {
		"address": address, "prefix": prefix, "gateway": gateway,
		"router_installed": router_installed,
		"devices": devices.duplicate(),
		"conflicts": _conflicts.duplicate(true),
	}


static func from_dict(d: Dictionary) -> CaptureNetwork:
	var n := CaptureNetwork.new()
	n.address = str(d.get("address", ""))
	n.prefix = int(d.get("prefix", 24))
	n.gateway = str(d.get("gateway", ""))
	n.router_installed = bool(d.get("router_installed", false))
	var dev: Dictionary = d.get("devices", {})
	for ip: Variant in dev.keys():
		n.devices[str(ip)] = str(dev[ip])
	var conf: Dictionary = d.get("conflicts", {})
	for u: Variant in conf.keys():
		var c: Dictionary = conf[u]
		n._conflicts[str(u)] = {"ip": str(c.get("ip", "")), "other": str(c.get("other", ""))}
	n._refresh_blocked()
	return n
