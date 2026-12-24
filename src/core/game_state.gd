extends Node
## Single in-memory source of truth for the current game: player, creatures, networks,
## inventory, flags and student stats. Applies capture/reassignment using CaptureNetwork and
## CaptureRules and emits signals. Never touches disk or UI (see SaveManager).

signal capture_resolved(result: String, uid: String, details: Dictionary)
signal creature_status_changed(uid: String)
signal network_changed(network_id: String)
signal network_exit_changed(network_id: String, has_exit: bool)
signal team_changed
signal storage_changed
signal stats_changed(topic: String)
signal flag_changed(key: String)
## Extra (not in the contract): lets SaveManager skip autosaves while a capture dialog is open.
signal encounter_changed(active: bool)

const HOME_ID: String = "home"
const HOME_SOURCE: String = "class_c"
const HOME_NAME: String = "Red de casa"
const DEFAULT_PLAYER_NAME: String = "Alumno"
const START_ZONE: String = "pueblo_bus"
const NAME_MAX_LEN: int = 20
const UID_PREFIX: String = "c_"

## Result codes that leave the state untouched and allow a retry.
const RETRY_RESULTS: Array[String] = ["INVALID_FORMAT", "OUT_OF_RANGE", "NETWORK_ADDRESS", "BROADCAST_ADDRESS"]
## Result code -> stats topic (errors). OK is handled separately.
const ERROR_TOPICS: Dictionary = {
	"INVALID_FORMAT": "ip_format",
	"OUT_OF_RANGE": "ip_range",
	"NETWORK_ADDRESS": "network_broadcast",
	"BROADCAST_ADDRESS": "network_broadcast",
	"GATEWAY_CONFLICT": "gateway_conflict",
	"IP_CONFLICT": "ip_conflict",
}
const OK_TOPIC: String = "ip_assignment"

var active: bool = false
var player_name: String = ""
var player_pos: Vector2i = Vector2i.ZERO
var player_zone: String = START_ZONE
var player_region: int = 1
var team: Array[String] = []
var storage: Array[String] = []
var inventory: Dictionary = {}
var badges: Array[String] = []
var flags: Dictionary = {}
## topic -> {attempts, correct, errors}
var stats: Dictionary = {}

## uid -> creature record (see _make_creature)
var creatures: Dictionary = {}
## network id -> CaptureNetwork
var networks: Dictionary = {}
## network id -> source capture_networks.json id
var network_sources: Dictionary = {}

var _next_uid: int = 1
var _encounter_active: bool = false
var _encounter_attempts: int = 0


# ---------- lifecycle ----------

func reset() -> void:
	active = false
	player_name = ""
	player_pos = Vector2i.ZERO
	player_zone = START_ZONE
	player_region = 1
	team.clear()
	storage.clear()
	inventory = {}
	badges.clear()
	flags = {}
	stats = {}
	creatures = {}
	networks = {}
	network_sources = {}
	_next_uid = 1
	_encounter_active = false
	_encounter_attempts = 0


func new_game(p_player_name: String) -> void:
	reset()
	var clean: String = p_player_name.strip_edges().substr(0, NAME_MAX_LEN)
	player_name = clean if not clean.is_empty() else DEFAULT_PLAYER_NAME
	_create_network(HOME_ID, HOME_SOURCE, true)
	active = true
	team_changed.emit()
	storage_changed.emit()
	network_changed.emit(HOME_ID)


func _create_network(id: String, source: String, router: bool) -> CaptureNetwork:
	var data: Dictionary = DataLoader.get_network(source)
	var net: CaptureNetwork = CaptureNetwork.create(str(data["network"]), int(data["prefix"]), str(data["gateway"]), router)
	networks[id] = net
	network_sources[id] = source
	return net


# ---------- queries ----------

func active_network_id() -> String:
	return HOME_ID


func has_exit(network_id: String = HOME_ID) -> bool:
	var net: CaptureNetwork = networks.get(network_id)
	return net != null and net.has_exit()


func team_max() -> int:
	return int(DataLoader.get_balance("combat.team_max"))


func get_creature(uid: String) -> Dictionary:
	if not creatures.has(uid):
		return {}
	var c: Dictionary = creatures[uid]
	var blocked: bool = c["status"] == "blocked"
	return {
		"uid": uid, "species": c["species"], "name": DataLoader.get_creature(c["species"]).get("name", c["species"]),
		"level": c["level"], "ip": c["ip_attempt"] if blocked else c["ip"], "ip_attempt": c["ip_attempt"],
		"status": c["status"], "reason": c["blocked_reason"], "network_id": c["network"],
	}


func get_network_view(network_id: String = HOME_ID) -> Dictionary:
	var net: CaptureNetwork = networks.get(network_id)
	if net == null:
		return {}
	var ready_list: Array = []
	var blocked_list: Array = []
	for uid: String in creatures:
		if creatures[uid]["network"] != network_id:
			continue
		if creatures[uid]["status"] == "ready":
			ready_list.append(uid)
		else:
			blocked_list.append(uid)
	ready_list.sort_custom(func(a: String, b: String) -> bool:
		return IPv4.parse(creatures[a]["ip"]) < IPv4.parse(creatures[b]["ip"]))
	blocked_list.sort()
	var devs: Array = []
	for uid: String in ready_list + blocked_list:
		devs.append(get_creature(uid))
	var gw_blocked: bool = net.devices.has(net.gateway)
	return {
		"id": network_id, "name": HOME_NAME,
		"cidr": "%s/%d" % [net.address, net.prefix],
		"mask": IPv4.prefix_to_mask(net.prefix), "gateway": net.gateway,
		"has_exit": net.has_exit(),
		"router_status": "conflict" if gw_blocked else "ok",
		"devices": devs,
	}


## Can a new creature be captured right now? (room in the team, or an accessible Server)
func can_capture_now() -> Dictionary:
	if team.size() < team_max() or has_exit(active_network_id()):
		return {"ok": true, "reason": ""}
	return {"ok": false, "reason": DataLoader.get_feedback("NO_SPACE")}


# ---------- encounters ----------

func start_encounter(_species_id: String = "", _level: int = 0) -> void:
	_encounter_active = true
	_encounter_attempts = 0
	encounter_changed.emit(true)


func end_encounter() -> void:
	_encounter_attempts = 0
	if _encounter_active:
		_encounter_active = false
		encounter_changed.emit(false)


func is_encounter_active() -> bool:
	return _encounter_active


# ---------- battles ----------

func max_hp(uid: String) -> int:
	var c: Dictionary = creatures[uid]
	return int(BattleMath.stats_at(DataLoader.get_creature(c["species"])["base_stats"], int(c["level"]), DataLoader.balance)["hp"])


## Team members that can fight now: connected and with some HP left.
func available_fighters() -> Array[String]:
	var out: Array[String] = []
	for uid: String in team:
		if creatures[uid]["status"] == "ready" and int(creatures[uid]["hp"]) > 0:
			out.append(uid)
	return out


## Restores HP and move uses of every creature.
func heal_all() -> void:
	for uid: String in creatures:
		creatures[uid]["hp"] = max_hp(uid)
		for m: Dictionary in creatures[uid]["moves"]:
			m["uses"] = int(DataLoader.get_move(m["id"])["uses"])


## Stores what a real battle left (HP and uses) and gives XP for a win.
## Returns what happened, as battle text events: xp, level_up, learn.
func apply_battle(uid: String, fighter: Battler, won: bool, foe_level: int) -> Array[Dictionary]:
	var c: Dictionary = creatures[uid]
	c["hp"] = fighter.hp
	c["moves"] = fighter.moves.map(func(m: Dictionary) -> Dictionary: return {"id": m["id"], "uses": m["uses"]})
	var out: Array[Dictionary] = []
	if won:
		out = _gain_xp(uid, foe_level * int(DataLoader.get_balance("experience.win_per_foe_level")))
	return out


## `xp` is the progress inside the current level.
func _gain_xp(uid: String, amount: int) -> Array[Dictionary]:
	var c: Dictionary = creatures[uid]
	var max_level: int = int(DataLoader.get_balance("experience.max_level"))
	var out: Array[Dictionary] = []
	if int(c["level"]) >= max_level:
		return out
	out.append({"key": "xp", "value": amount})
	c["xp"] = int(c["xp"]) + amount
	while int(c["level"]) < max_level and int(c["xp"]) >= xp_to_next(int(c["level"])):
		c["xp"] = int(c["xp"]) - xp_to_next(int(c["level"]))
		var old_max: int = max_hp(uid)
		c["level"] = int(c["level"]) + 1
		c["hp"] = int(c["hp"]) + max_hp(uid) - old_max
		out.append({"key": "level_up", "value": int(c["level"])})
		out.append_array(_learn_moves(c))
	if int(c["level"]) >= max_level:
		c["xp"] = 0
	return out


# ---------- gyms ----------

## Number of faults already repaired in a gym.
func gym_progress(gym_id: String) -> int:
	return int(get_flag(gym_id + "_faults", 0))


func gym_network_fixed(gym_id: String) -> bool:
	return gym_progress(gym_id) >= (DataLoader.puzzles[DataLoader.gyms[gym_id]["puzzle"]]["faults"] as Array).size()


## The current fault works again: counts it, records the success and gives the tool, if any.
func complete_fault(gym_id: String) -> void:
	var gym: Dictionary = DataLoader.gyms[gym_id]
	var fault: Dictionary = DataLoader.puzzles[gym["puzzle"]]["faults"][gym_progress(gym_id)]
	set_flag(gym_id + "_faults", gym_progress(gym_id) + 1)
	_record_stat(gym["topic"], true)
	if fault.has("reward_tool"):
		inventory[fault["reward_tool"]] = 1


## A healthy part was changed.
func record_needless_change(gym_id: String) -> void:
	_record_stat(DataLoader.gyms[gym_id]["topic"], false)


func has_tool(tool_id: String) -> bool:
	return int(inventory.get(tool_id, 0)) > 0


func award_badge(gym_id: String) -> void:
	var badge: String = DataLoader.gyms[gym_id]["badge"]
	if not badges.has(badge):
		badges.append(badge)


func xp_to_next(level: int) -> int:
	return level * int(DataLoader.get_balance("experience.next_level_per_level"))


## New moves fill free slots only. Replacing a known move is not needed until a species has more than max_moves.
func _learn_moves(c: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in DataLoader.get_creature(c["species"])["learnset"]:
		var known: bool = (c["moves"] as Array).any(func(m: Dictionary) -> bool: return m["id"] == e["move"])
		if int(e["level"]) != int(c["level"]) or known or c["moves"].size() >= int(DataLoader.get_balance("combat.max_moves")):
			continue
		var data: Dictionary = DataLoader.get_move(e["move"])
		c["moves"].append({"id": e["move"], "uses": int(data["uses"])})
		out.append({"key": "learn", "move": data["name"]})
	return out


# ---------- capture ----------

func attempt_capture(species_id: String, level: int, ip_text: String) -> Dictionary:
	var net: CaptureNetwork = networks.get(active_network_id())
	var species: Dictionary = DataLoader.get_creature(species_id)
	if net == null or species.is_empty() \
			or not CaptureRules.can_capture(species.get("capture_requirement", {}), net):
		return _capture_reply("NOT_ALLOWED", "", false, species_id, level, ip_text)
	if not bool(can_capture_now()["ok"]):
		return _capture_reply("NO_SPACE", "", false, species_id, level, ip_text)

	var nid: String = active_network_id()
	var before: Dictionary = _snapshot(nid)
	var uid: String = UID_PREFIX + "%04d" % _next_uid
	var code: String = _code(net.assign(uid, ip_text))
	var fled: bool = false
	if code in RETRY_RESULTS:
		_record_stat(ERROR_TOPICS[code], false)
		_encounter_attempts += 1
		var max_attempts: int = int(DataLoader.get_balance("capture.max_attempts_per_encounter"))
		if _encounter_attempts >= max_attempts:
			fled = true
			end_encounter()
		return _capture_reply(code, "", fled, species_id, level, ip_text)

	_next_uid += 1
	creatures[uid] = _make_creature(uid, species_id, level, nid)
	if team.size() < team_max():
		team.append(uid)
	else:
		storage.append(uid)
	_refresh(nid, before)
	if code == "OK":
		_record_stat(OK_TOPIC, true)
	else:
		_record_stat(ERROR_TOPICS[code], false)
	if team.has(uid):
		team_changed.emit()
	else:
		storage_changed.emit()
	end_encounter()
	return _capture_reply(code, uid, false, species_id, level, ip_text)


func _capture_reply(code: String, uid: String, fled: bool, species_id: String, level: int, ip_text: String) -> Dictionary:
	var message: String = DataLoader.get_feedback("fled") if fled else DataLoader.get_feedback(code)
	var reply: Dictionary = {"result": code, "uid": uid, "message": message, "fled": fled}
	capture_resolved.emit(code, uid, {"message": message, "fled": fled, "species": species_id,
		"level": level, "ip_text": ip_text})
	return reply


# ---------- reassignment ----------

func reassign_ip(uid: String, ip_text: String) -> Dictionary:
	if not creatures.has(uid):
		return {"result": "NOT_ALLOWED", "message": DataLoader.get_feedback("NOT_ALLOWED")}
	var c: Dictionary = creatures[uid]
	var nid: String = c["network"]
	var net: CaptureNetwork = networks[nid]
	var was_blocked: bool = c["status"] == "blocked"
	var old_reason: String = c["blocked_reason"]
	var before: Dictionary = _snapshot(nid)
	var code: String = _code(net.assign(uid, ip_text))
	if code == "OK" and net.is_blocked(uid):
		code = "IP_CONFLICT"  # re-entering the very IP that is still in conflict
	_refresh(nid, before)
	if code == "OK":
		_record_stat(old_reason if was_blocked else OK_TOPIC, true)
	else:
		_record_stat(ERROR_TOPICS[code], false)
	return {"result": code, "message": DataLoader.get_feedback(code)}


# ---------- team / storage ----------

func move_to_storage(uid: String) -> bool:
	if not team.has(uid) or creatures[uid]["status"] != "ready" or not has_exit(creatures[uid]["network"]):
		return false
	team.erase(uid)
	storage.append(uid)
	team_changed.emit()
	storage_changed.emit()
	return true


func move_to_team(uid: String) -> bool:
	if not creatures.has(uid) or team.has(uid) or creatures[uid]["status"] != "ready" \
			or not has_exit(creatures[uid]["network"]) or team.size() >= team_max():
		return false
	storage.erase(uid)
	team.append(uid)
	team_changed.emit()
	storage_changed.emit()
	return true


# ---------- flags / stats ----------

func get_flag(key: String, default: Variant = null) -> Variant:
	return flags.get(key, default)


func set_flag(key: String, value: Variant) -> void:
	if flags.has(key) and flags[key] == value:
		return
	flags[key] = value
	flag_changed.emit(key)


func _record_stat(topic: String, correct: bool) -> void:
	var s: Dictionary = stats.get(topic, {"attempts": 0, "correct": 0, "errors": 0})
	s["attempts"] = int(s["attempts"]) + 1
	if correct:
		s["correct"] = int(s["correct"]) + 1
	else:
		s["errors"] = int(s["errors"]) + 1
	stats[topic] = s
	stats_changed.emit(topic)


# ---------- network <-> creature sync ----------

static func _code(result: int) -> String:
	return str(CaptureNetwork.AssignResult.keys()[result])


func _make_creature(uid: String, species_id: String, level: int, nid: String) -> Dictionary:
	var sp: Dictionary = DataLoader.get_creature(species_id)
	var bal_f: Dictionary = DataLoader.get_balance("stat_formula")
	var base_hp: int = int(sp["base_stats"]["hp"])
	var hp: int = int(floor(2.0 * base_hp * level / float(bal_f["base_div"]))) + level + int(bal_f["hp_level_add"])
	var learned: Array = []
	for entry: Dictionary in sp["learnset"]:
		if int(entry["level"]) <= level:
			learned.append(entry["move"])
	var max_moves: int = int(DataLoader.get_balance("combat.max_moves"))
	if learned.size() > max_moves:
		learned = learned.slice(learned.size() - max_moves)
	var mv: Array = []
	for m: String in learned:
		mv.append({"id": m, "uses": int(DataLoader.get_move(m)["uses"])})
	return {"uid": uid, "species": species_id, "level": level, "xp": 0, "hp": hp, "moves": mv,
		"status": "ready", "blocked_reason": "", "network": nid, "ip": "", "ip_attempt": ""}


## uid -> ip currently tied to it in the network (owner or newcomer in conflict).
func _ip_map(net: CaptureNetwork) -> Dictionary:
	var out: Dictionary = {}
	for ip: String in net.devices:
		out[net.devices[ip]] = ip
	var conflicts: Dictionary = net.to_dict()["conflicts"]
	for u: String in conflicts:
		out[u] = conflicts[u]["ip"]
	return out


func _snapshot(nid: String) -> Dictionary:
	var snap: Dictionary = {"exit": has_exit(nid), "status": {}}
	for uid: String in creatures:
		if creatures[uid]["network"] == nid:
			snap["status"][uid] = [creatures[uid]["status"], creatures[uid]["ip"], creatures[uid]["blocked_reason"]]
	return snap


## Rewrites creature records from the network model and emits change signals.
func _refresh(nid: String, before: Dictionary) -> void:
	var net: CaptureNetwork = networks[nid]
	var ips: Dictionary = _ip_map(net)
	for uid: String in creatures:
		var c: Dictionary = creatures[uid]
		if c["network"] != nid:
			continue
		var ip: String = str(ips.get(uid, ""))
		if net.is_blocked(uid):
			c["status"] = "blocked"
			c["blocked_reason"] = "gateway_conflict" if net.devices.get(net.gateway, "") == uid else "ip_conflict"
			c["ip"] = ""
			c["ip_attempt"] = ip
		else:
			c["status"] = "ready"
			c["blocked_reason"] = ""
			c["ip"] = ip
			c["ip_attempt"] = ""
		var old: Variant = before["status"].get(uid)
		if old == null or old != [c["status"], c["ip"], c["blocked_reason"]]:
			creature_status_changed.emit(uid)
	network_changed.emit(nid)
	var now_exit: bool = net.has_exit()
	if now_exit != bool(before["exit"]):
		network_exit_changed.emit(nid, now_exit)


# ---------- serialization (used by SaveManager) ----------

func to_dict() -> Dictionary:
	var cs: Dictionary = {}
	for uid: String in creatures:
		var c: Dictionary = creatures[uid]
		var o: Dictionary = {"uid": uid, "species": c["species"], "level": c["level"], "xp": c["xp"],
			"hp": c["hp"], "moves": c["moves"].duplicate(true), "status": c["status"], "network": c["network"]}
		if c["status"] == "blocked":
			o["blocked_reason"] = c["blocked_reason"]
			o["ip_attempt"] = c["ip_attempt"]
		else:
			o["ip"] = c["ip"]
		cs[uid] = o
	var nets: Array = []
	for nid: String in networks:
		var net: CaptureNetwork = networks[nid]
		var devs: Dictionary = {}
		var pending: Array = []
		for ip: String in net.devices:
			if not net.is_blocked(net.devices[ip]):
				devs[ip] = net.devices[ip]
		for uid: String in creatures:
			if creatures[uid]["network"] == nid and creatures[uid]["status"] == "blocked":
				pending.append(uid)
		pending.sort()
		nets.append({"id": nid, "source": network_sources[nid], "router": {"present": net.router_installed},
			"devices": devs, "pending": pending})
	return {
		"player": {"name": player_name, "zone": player_zone, "pos": [player_pos.x, player_pos.y], "region": player_region},
		"team": team.duplicate(), "storage": storage.duplicate(), "creatures": cs, "networks": nets,
		"inventory": inventory.duplicate(true), "badges": badges.duplicate(),
		"flags": flags.duplicate(true), "stats": stats.duplicate(true),
	}


## Replaces the whole state from an already validated dictionary (see SaveValidator).
func load_dict(d: Dictionary) -> bool:
	reset()
	var p: Dictionary = d["player"]
	player_name = str(p["name"])
	player_zone = str(p["zone"])
	player_pos = Vector2i(int(p["pos"][0]), int(p["pos"][1]))
	player_region = int(p["region"])
	for u: Variant in d["team"]:
		team.append(str(u))
	for u: Variant in d["storage"]:
		storage.append(str(u))
	for u: Variant in d["badges"]:
		badges.append(str(u))
	for k: String in d["inventory"]:
		inventory[k] = int(d["inventory"][k])
	flags = (d["flags"] as Dictionary).duplicate(true)
	for t: String in d["stats"]:
		var s: Dictionary = d["stats"][t]
		stats[t] = {"attempts": int(s["attempts"]), "correct": int(s["correct"]), "errors": int(s["errors"])}
	for uid: String in d["creatures"]:
		var o: Dictionary = d["creatures"][uid]
		var c: Dictionary = _make_creature(uid, str(o["species"]), int(o["level"]), str(o["network"]))
		c["xp"] = int(o.get("xp", 0))
		c["hp"] = int(o.get("hp", c["hp"]))
		var mv: Array = []
		for m: Dictionary in o.get("moves", []):
			mv.append({"id": str(m["id"]), "uses": int(m["uses"])})
		c["moves"] = mv
		creatures[uid] = c
		var n: int = int(uid.trim_prefix(UID_PREFIX))
		_next_uid = maxi(_next_uid, n + 1)
	for nd: Dictionary in d["networks"]:
		var nid: String = str(nd["id"])
		var net: CaptureNetwork = _create_network(nid, str(nd["source"]), bool(nd["router"]["present"]))
		_replay_network(net, nid, nd, d["creatures"])
		_refresh(nid, {"exit": net.has_exit(), "status": {}})
	active = true
	team_changed.emit()
	storage_changed.emit()
	return true


## Rebuilds the conflict model: ready devices first, then blocked ones (owner before newcomers).
func _replay_network(net: CaptureNetwork, _nid: String, nd: Dictionary, cs: Dictionary) -> void:
	var devs: Dictionary = nd["devices"]
	for ip: String in devs:
		net.assign(str(devs[ip]), ip)
	var pending: Array = nd["pending"].duplicate()
	pending.sort()
	for u: Variant in pending:
		var uid: String = str(u)
		net.assign(uid, str(cs[uid].get("ip_attempt", "")))
