class_name SaveValidator
extends RefCounted
## Pure validation of a (migrated) save dictionary against the loaded game data
## (docs/data_schemas.md §6). Returns "" when valid, otherwise a reason code.
## Reason codes: structure, unknown_species, unknown_move, unknown_network, unknown_uid, bad_ip.

const STATUSES: Array[String] = ["ready", "blocked"]
const REASONS: Array[String] = ["ip_conflict", "gateway_conflict"]
const NAME_MAX_LEN: int = 20


static func validate(d: Dictionary, species: Dictionary, moves: Dictionary, capture_networks: Dictionary, team_max: int, max_moves: int) -> String:
	for k: String in ["player", "team", "storage", "creatures", "networks", "inventory", "badges", "flags", "stats"]:
		if not d.has(k):
			return "structure"
	if not (d["player"] is Dictionary and d["team"] is Array and d["storage"] is Array and d["creatures"] is Dictionary \
			and d["networks"] is Array and d["inventory"] is Dictionary and d["badges"] is Array \
			and d["flags"] is Dictionary and d["stats"] is Dictionary):
		return "structure"
	var r: String = _player(d["player"])
	if r.is_empty():
		r = _stats(d["stats"])
	if r.is_empty():
		r = _simple(d)
	if not r.is_empty():
		return r
	var cs: Dictionary = d["creatures"]
	for uid: Variant in cs:
		r = _creature(str(uid), cs[uid], species, moves, max_moves)
		if not r.is_empty():
			return r
	r = _lists(d, cs, team_max)
	if not r.is_empty():
		return r
	return _networks(d["networks"], cs, capture_networks)


static func _player(p: Dictionary) -> String:
	var nm: Variant = p.get("name")
	if typeof(nm) != TYPE_STRING or (nm as String).is_empty() or (nm as String).length() > NAME_MAX_LEN:
		return "structure"
	if typeof(p.get("zone")) != TYPE_STRING:
		return "structure"
	var pos: Variant = p.get("pos")
	if not (pos is Array) or (pos as Array).size() != 2 or not DataValidator.is_int(pos[0]) or not DataValidator.is_int(pos[1]):
		return "structure"
	if not DataValidator.is_int(p.get("region")) or int(p["region"]) < 1 or int(p["region"]) > 4:
		return "structure"
	return ""


static func _stats(st: Dictionary) -> String:
	var rx := RegEx.new()
	rx.compile(DataValidator.ID_REGEX)
	for t: Variant in st:
		var s: Variant = st[t]
		if typeof(t) != TYPE_STRING or rx.search(t) == null or not (s is Dictionary):
			return "structure"
		for k: String in ["attempts", "correct", "errors"]:
			if not DataValidator.is_int(s.get(k)) or int(s[k]) < 0:
				return "structure"
		if int(s["attempts"]) != int(s["correct"]) + int(s["errors"]):
			return "structure"
	return ""


static func _simple(d: Dictionary) -> String:
	var seen: Dictionary = {}
	for b: Variant in d["badges"]:
		if typeof(b) != TYPE_STRING or seen.has(b):
			return "structure"
		seen[b] = true
	for k: Variant in d["inventory"]:
		if not DataValidator.is_int(d["inventory"][k]) or int(d["inventory"][k]) < 0:
			return "structure"
	for k: Variant in d["flags"]:
		var t: int = typeof(d["flags"][k])
		if typeof(k) != TYPE_STRING or not (t == TYPE_BOOL or t == TYPE_INT or t == TYPE_FLOAT or t == TYPE_STRING):
			return "structure"
	return ""


static func _creature(uid: String, o: Variant, species: Dictionary, moves: Dictionary, max_moves: int) -> String:
	if not (o is Dictionary) or str(o.get("uid", "")) != uid or not uid.begins_with("c_") or not uid.substr(2).is_valid_int():
		return "structure"
	if typeof(o.get("species")) != TYPE_STRING:
		return "structure"
	if not species.has(o["species"]):
		return "unknown_species"
	if not DataValidator.is_int(o.get("level")) or int(o["level"]) < 1 or int(o["level"]) > 100:
		return "structure"
	if not DataValidator.is_int(o.get("hp")) or int(o["hp"]) < 0:
		return "structure"
	if not (o.get("moves") is Array) or (o["moves"] as Array).size() > max_moves:
		return "structure"
	for m: Variant in o["moves"]:
		if not (m is Dictionary) or typeof(m.get("id")) != TYPE_STRING or not DataValidator.is_int(m.get("uses")):
			return "structure"
		if not moves.has(m["id"]):
			return "unknown_move"
		if int(m["uses"]) < 0 or int(m["uses"]) > int(moves[m["id"]]["uses"]):
			return "structure"
	if typeof(o.get("network")) != TYPE_STRING:
		return "structure"
	var st: Variant = o.get("status")
	if typeof(st) != TYPE_STRING or not STATUSES.has(st):
		return "structure"
	if st == "blocked":
		if not REASONS.has(o.get("blocked_reason")) or typeof(o.get("ip_attempt")) != TYPE_STRING:
			return "structure"
	elif typeof(o.get("ip")) != TYPE_STRING:
		return "structure"
	return ""


static func _lists(d: Dictionary, cs: Dictionary, team_max: int) -> String:
	if (d["team"] as Array).size() > team_max:
		return "structure"
	var seen: Dictionary = {}
	for key: String in ["team", "storage"]:
		for u: Variant in d[key]:
			if typeof(u) != TYPE_STRING:
				return "structure"
			if not cs.has(u):
				return "unknown_uid"
			if seen.has(u):
				return "structure"
			seen[u] = true
	return ""


static func _networks(nets: Array, cs: Dictionary, capture_networks: Dictionary) -> String:
	var seen_ids: Dictionary = {}
	var placed: Dictionary = {}
	for n: Variant in nets:
		if not (n is Dictionary) or typeof(n.get("id")) != TYPE_STRING or typeof(n.get("source")) != TYPE_STRING \
				or not (n.get("router") is Dictionary) or typeof(n["router"].get("present")) != TYPE_BOOL \
				or not (n.get("devices") is Dictionary) or not (n.get("pending") is Array):
			return "structure"
		if seen_ids.has(n["id"]):
			return "structure"
		seen_ids[n["id"]] = true
		if not capture_networks.has(n["source"]):
			return "unknown_network"
		var def: Dictionary = capture_networks[n["source"]]
		if def.get("kind") == "apipa" or def.get("network") == null or def.get("gateway") == null:
			return "unknown_network"
		var scratch: CaptureNetwork = CaptureNetwork.create(str(def["network"]), int(def["prefix"]), str(def["gateway"]), bool(n["router"]["present"]))
		for ip: Variant in n["devices"]:
			var uid: String = str(n["devices"][ip])
			if not cs.has(uid):
				return "unknown_uid"
			if placed.has(uid) or str(cs[uid].get("network")) != n["id"] or cs[uid].get("status") != "ready":
				return "structure"
			placed[uid] = true
			if scratch.check(str(ip)) != CaptureNetwork.AssignResult.OK:
				return "bad_ip"
			if str(cs[uid].get("ip")) != IPv4.from_int(IPv4.parse(str(ip))):
				return "bad_ip"
			scratch.assign(uid, str(ip))
		var groups: Dictionary = {}
		for u: Variant in n["pending"]:
			var uid: String = str(u)
			if not cs.has(uid):
				return "unknown_uid"
			if placed.has(uid) or str(cs[uid].get("network")) != n["id"] or cs[uid].get("status") != "blocked":
				return "structure"
			placed[uid] = true
			var ip_a: String = str(cs[uid]["ip_attempt"])
			var parsed: int = IPv4.parse(ip_a)
			if parsed < 0:
				return "bad_ip"
			var reason: String = str(cs[uid]["blocked_reason"])
			if reason == "gateway_conflict":
				if ip_a != IPv4.from_int(parsed) or ip_a != str(def["gateway"]):
					return "bad_ip"
			else:
				var chk: int = scratch.check(ip_a)
				# A conflict IP must be a usable host address (it may collide with a ready device or another pending).
				if chk != CaptureNetwork.AssignResult.OK and chk != CaptureNetwork.AssignResult.IP_CONFLICT:
					return "bad_ip"
				groups[ip_a] = int(groups.get(ip_a, 0)) + 1
		# Every ip_conflict group needs at least two blocked creatures (owner + newcomer).
		for ip_g: String in groups:
			if int(groups[ip_g]) < 2:
				return "structure"
	# Every creature must live in exactly one network.
	for uid: Variant in cs:
		if not placed.has(uid):
			return "structure"
	return ""
