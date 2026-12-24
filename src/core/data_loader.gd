extends Node
## Loads and validates the JSON content in res://data/ (see docs/data_schemas.md).
## Validation logic lives in DataValidator; this node only reads files and stores the data.

const DATA_DIR: String = "res://data/"
const SPRITE_DIR: String = "res://assets/art/creatures/"
## Result codes whose feedback text must exist in capture_feedback.json.
const FEEDBACK_KEYS: Array[String] = ["OK", "INVALID_FORMAT", "OUT_OF_RANGE", "NETWORK_ADDRESS",
	"BROADCAST_ADDRESS", "IP_CONFLICT", "GATEWAY_CONFLICT", "NO_SPACE", "NOT_ALLOWED", "fled"]

## Battle engine events that need a Spanish text in battle_text.json.
const BATTLE_TEXT_KEYS: Array[String] = ["start", "use", "charge", "release", "pass", "miss", "miss_interference",
	"note", "hit", "shielded", "effective", "not_effective", "reveal_type", "reveal_hp", "stage_up", "stage_down",
	"stage_limit", "shield", "boost", "down", "draw", "win", "lose",
	"start_wild", "win_wild", "lose_wild", "xp", "level_up", "learn",
	"start_gym", "win_gym", "lose_gym", "foe_enters", "player_enters"]

## Validation/loading errors (Spanish). Empty when everything is valid.
var errors: PackedStringArray = []

var types: Dictionary = {}          # id -> {id, layer, name_es}
var effectiveness: Dictionary = {}  # atk -> def -> float
var balance: Dictionary = {}
var moves: Dictionary = {}          # id -> move dict
var creatures: Dictionary = {}      # id -> creature dict
var networks: Dictionary = {}       # id -> network dict (failure_rate resolved to float)
var badges: Dictionary = {}
var topics: Dictionary = {}
var zones: Dictionary = {}          # zone_id -> zone dict
var dialogues: Dictionary = {}      # dialogue id -> dialogue dict
var credits: Array = []             # sections {title, lines}
var puzzles: Dictionary = {}        # puzzle id -> puzzle dict
var gyms: Dictionary = {}           # gym id -> gym dict
var battle_text: Dictionary = {}    # {"text": {event key -> Spanish text}, "stats": {stat -> name}}
var feedback: Dictionary = {}       # result code -> Spanish text


func _ready() -> void:
	load_all()


## (Re)loads every data file. Returns true when there were no errors.
func load_all() -> bool:
	errors = PackedStringArray()
	types.clear()
	effectiveness.clear()
	balance.clear()
	moves.clear()
	creatures.clear()
	networks.clear()
	badges.clear()
	topics.clear()
	zones.clear()
	dialogues.clear()
	feedback.clear()
	battle_text.clear()
	puzzles.clear()
	credits = []
	gyms.clear()

	var raw_types: Variant = _read_json("type_chart.json")
	var raw_balance: Variant = _read_json("balance.json")
	var raw_badges: Variant = _read_json("badges.json")
	var raw_topics: Variant = _read_json("topics.json")
	var raw_moves: Variant = _read_json("moves.json")
	var raw_creatures: Variant = _read_json("creatures.json")
	var raw_networks: Variant = _read_json("capture_networks.json")

	var e_types: PackedStringArray = DataValidator.validate_type_chart(raw_types) if raw_types != null else PackedStringArray()
	var e_balance: PackedStringArray = DataValidator.validate_balance(raw_balance) if raw_balance != null else PackedStringArray()
	errors.append_array(e_types)
	errors.append_array(e_balance)
	if raw_badges != null:
		errors.append_array(DataValidator.validate_badges(raw_badges))
	if raw_topics != null:
		errors.append_array(DataValidator.validate_topics(raw_topics))

	var type_ids: Array = DataValidator.TYPE_IDS.duplicate()
	var badge_ids: Array = _ids(raw_badges, "badges")
	var bal: Dictionary = raw_balance if (raw_balance is Dictionary and e_balance.is_empty()) else {}
	var max_moves: int = int(bal.get("combat", {}).get("max_moves", 4))

	if raw_moves != null:
		errors.append_array(DataValidator.validate_moves(raw_moves, type_ids, badge_ids))
	if raw_creatures != null:
		errors.append_array(DataValidator.validate_creatures(raw_creatures, _ids(raw_moves, "moves"), type_ids, max_moves))
	if raw_networks != null:
		errors.append_array(DataValidator.validate_networks(raw_networks, bal))

	var species_ids: Array = _ids(raw_creatures, "creatures")
	var new_zones: Dictionary = {}
	for file: String in _list_json("zones"):
		var raw_z: Variant = _read_json("zones/" + file)
		if raw_z == null:
			continue
		var ez: PackedStringArray = DataValidator.validate_zones(raw_z, "zones/" + file, species_ids)
		errors.append_array(ez)
		if ez.is_empty():
			for z: Dictionary in raw_z["zones"]:
				if new_zones.has(z["zone_id"]):
					errors.append("zones/%s: zone_id '%s' repetido en otro archivo." % [file, z["zone_id"]])
				new_zones[z["zone_id"]] = z
	var new_dialogues: Dictionary = {}
	for file: String in _list_json("dialogues"):
		if file == "capture_feedback.json":
			continue
		var raw_d: Variant = _read_json("dialogues/" + file)
		if raw_d == null:
			continue
		var ed: PackedStringArray = DataValidator.validate_dialogue(raw_d, "dialogues/" + file)
		errors.append_array(ed)
		if ed.is_empty():
			if raw_d["id"] != file.get_basename():
				errors.append("dialogues/%s: el 'id' debe coincidir con el nombre del archivo." % file)
			new_dialogues[raw_d["id"]] = raw_d
	var raw_fb: Variant = _read_json("dialogues/capture_feedback.json")
	var new_feedback: Dictionary = {}
	if raw_fb != null:
		var efb: PackedStringArray = DataValidator.validate_feedback(raw_fb, FEEDBACK_KEYS)
		errors.append_array(efb)
		if efb.is_empty():
			new_feedback = raw_fb["feedback"]
	var new_puzzles: Dictionary = {}
	for file: String in _list_json("puzzles"):
		var raw_p: Variant = _read_json("puzzles/" + file)
		if raw_p == null:
			continue
		var ep: PackedStringArray = DataValidator.validate_puzzle(raw_p, "puzzles/" + file)
		errors.append_array(ep)
		if ep.is_empty():
			new_puzzles[raw_p["id"]] = raw_p
	var raw_credits: Variant = _read_json("credits.json")
	if raw_credits != null:
		errors.append_array(DataValidator.validate_credits(raw_credits))
	var raw_gyms: Variant = _read_json("gyms.json")
	if raw_gyms != null:
		errors.append_array(DataValidator.validate_gyms(raw_gyms, new_puzzles.keys(), badge_ids, _ids(raw_topics, "topics"), species_ids))
	var raw_bt: Variant = _read_json("battle_text.json")
	if raw_bt != null:
		errors.append_array(DataValidator.validate_battle_text(raw_bt, BATTLE_TEXT_KEYS))

	if errors.is_empty():
		battle_text = raw_bt
		puzzles = new_puzzles
		credits = raw_credits["sections"]
		for g: Dictionary in raw_gyms["gyms"]:
			gyms[g["id"]] = g
		zones = new_zones
		dialogues = new_dialogues
		feedback = new_feedback
		_warn_missing_sprites()
		_store(raw_types, bal, raw_badges, raw_topics, raw_moves, raw_creatures, raw_networks)
	else:
		for msg: String in errors:
			push_error("[DataLoader] " + msg)
	return errors.is_empty()


func _store(t: Dictionary, bal: Dictionary, b: Dictionary, tp: Dictionary, m: Dictionary, c: Dictionary, n: Dictionary) -> void:
	for o: Dictionary in t["types"]:
		types[o["id"]] = o
	for atk: String in t["effectiveness"]:
		effectiveness[atk] = {}
		for def_t: String in t["effectiveness"][atk]:
			effectiveness[atk][def_t] = float(t["effectiveness"][atk][def_t])
	balance = bal
	for o: Dictionary in b["badges"]:
		badges[o["id"]] = o
	for o: Dictionary in tp["topics"]:
		topics[o["id"]] = o
	for o: Dictionary in m["moves"]:
		moves[o["id"]] = o
	for o: Dictionary in c["creatures"]:
		creatures[o["id"]] = o
	for o: Dictionary in n["networks"]:
		var net: Dictionary = o.duplicate(true)
		net["failure_rate"] = DataValidator.resolve_failure_rate(o["failure_rate"], bal)
		networks[net["id"]] = net


func _read_json(file: String) -> Variant:
	var path: String = DATA_DIR + file
	if not FileAccess.file_exists(path):
		errors.append("%s: no se encuentra el archivo." % file)
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		errors.append("%s: JSON mal formado (línea %d): %s." % [file, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


func _list_json(sub: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(DATA_DIR + sub):
		var name: String = f.trim_suffix(".remap").trim_suffix(".import")
		if name.ends_with(".json") and not out.has(name):
			out.append(name)
	out.sort()
	return out


func _warn_missing_sprites() -> void:
	for id: String in creatures:
		for kind: String in ["front", "back", "icon"]:
			var path: String = get_sprite_path(id, kind)
			if not path.is_empty() and not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
				push_warning("[DataLoader] falta el sprite %s de '%s': %s" % [kind, id, path])


func _ids(raw: Variant, key: String) -> Array:
	var out: Array = []
	if raw is Dictionary and (raw as Dictionary).get(key) is Array:
		for o: Variant in raw[key]:
			if o is Dictionary and (o as Dictionary).has("id"):
				out.append(o["id"])
	return out


# ---------- getters ----------

func get_zone(id: String) -> Dictionary:
	return zones.get(id, {})


func get_dialogue(id: String) -> Dictionary:
	return dialogues.get(id, {})


## Spanish feedback text for a capture result code ("OK", "IP_CONFLICT", ..., "fled").
func get_feedback(result: String) -> String:
	return str(feedback.get(result, ""))


## Placeholder sprite path of a species ("front", "back" or "icon"); "" if the species has no such key.
## The file may not exist (only a warning at load time).
func get_sprite_path(species_id: String, kind: String = "front") -> String:
	var key: String = str(creatures.get(species_id, {}).get("sprite", {}).get(kind, ""))
	return "" if key.is_empty() else SPRITE_DIR + key + ".png"


func get_move(id: String) -> Dictionary:
	return moves.get(id, {})


func get_creature(id: String) -> Dictionary:
	return creatures.get(id, {})


func get_network(id: String) -> Dictionary:
	return networks.get(id, {})


func get_type(id: String) -> Dictionary:
	return types.get(id, {})


## Damage multiplier of an attacking type against a defending type (0.5, 1 or 2).
func get_effectiveness(atk_type: String, def_type: String) -> float:
	return float(effectiveness.get(atk_type, {}).get(def_type, 1.0))


## Reads a balance value by path, e.g. get_balance("damage.divisor").
func get_balance(path: String, default: Variant = null) -> Variant:
	var cur: Variant = balance
	for key: String in path.split("."):
		if cur is Dictionary and (cur as Dictionary).has(key):
			cur = cur[key]
		else:
			return default
	return cur
