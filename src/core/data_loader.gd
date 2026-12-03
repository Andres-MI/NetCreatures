extends Node
## Loads and validates the JSON content in res://data/ (see docs/data_schemas.md).
## Validation logic lives in DataValidator; this node only reads files and stores the data.

const DATA_DIR: String = "res://data/"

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

	if errors.is_empty():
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


func _ids(raw: Variant, key: String) -> Array:
	var out: Array = []
	if raw is Dictionary and (raw as Dictionary).get(key) is Array:
		for o: Variant in raw[key]:
			if o is Dictionary and (o as Dictionary).has("id"):
				out.append(o["id"])
	return out


# ---------- getters ----------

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
