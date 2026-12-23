class_name Battler
extends RefCounted
## One creature inside a battle. It is a copy: battles never write to the saved creature.

var species: String = ""
var display_name: String = ""
var types: Array = []
var level: int = 1
var stats: Dictionary = {}
var hp: int = 1
var max_hp: int = 1
var moves: Array[Dictionary] = []   # {id, uses, max_uses}
var stages: Dictionary = {"atk": 0, "def": 0, "spd": 0, "evasion": 0, "accuracy": 0}
var charging: String = ""           # two-turn move waiting for its second turn
var boosted_moves: int = 0          # next N moves go first (DNS)
var shields: Array[Dictionary] = [] # {multiplier, turns (-1 = no limit), hits (-1 = no limit)}
var revealed: Dictionary = {}       # what the rival knows: {"type": true, "hp": true}


## `move_ids` = moves the creature knows; empty = the ones its species has learned at that level.
static func create(species_data: Dictionary, p_level: int, move_db: Dictionary, bal: Dictionary, move_ids: Array = []) -> Battler:
	var b := Battler.new()
	b.species = species_data["id"]
	b.display_name = species_data["name"]
	b.types = species_data["types"]
	b.level = p_level
	b.stats = BattleMath.stats_at(species_data["base_stats"], p_level, bal)
	b.max_hp = int(b.stats["hp"])
	b.hp = b.max_hp
	var learned: Array = move_ids.duplicate()
	for e: Dictionary in species_data["learnset"]:
		if move_ids.is_empty() and int(e["level"]) <= p_level:
			learned.append(e["move"])
	for id: String in learned.slice(maxi(0, learned.size() - int(bal["combat"]["max_moves"]))):
		var uses: int = int(move_db[id]["uses"])
		b.moves.append({"id": id, "uses": uses, "max_uses": uses})
	return b


## Continue with the HP and move uses of a saved creature.
func set_condition(p_hp: int, saved_moves: Array) -> void:
	hp = clampi(p_hp, 0, max_hp)
	for m: Dictionary in saved_moves:
		if not slot(m["id"]).is_empty():
			slot(m["id"])["uses"] = int(m["uses"])


func is_down() -> bool:
	return hp <= 0


func slot(move_id: String) -> Dictionary:
	for m: Dictionary in moves:
		if m["id"] == move_id:
			return m
	return {}


func usable_moves() -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in moves:
		if int(m["uses"]) > 0:
			out.append(m["id"])
	return out
