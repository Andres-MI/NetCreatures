class_name BattleEngine
extends RefCounted
## 1 vs 1 turn engine. Pure logic: takes the chosen moves and returns the list of events for the
## UI to play. Event = {key, side, hp: [player, foe], ...args}; `key` is a text id of battle_text.json.

enum Side { PLAYER, FOE }
enum Result { ONGOING, WIN, LOSE, DRAW }

## Effect kinds with code behind them. The others of the schema belong to later regions.
const SUPPORTED: Array[String] = ["damage", "two_turn_charge", "reveal", "stat_stage", "reduce_damage", "priority_boost"]
const PASS: String = ""

var battlers: Array[Battler] = []
var conditions: Array = []
var result: Result = Result.ONGOING
var _moves: Dictionary
var _chart: Dictionary
var _bal: Dictionary
var _rng: RandomNumberGenerator
var _events: Array[Dictionary] = []


func _init(player: Battler, foe: Battler, move_db: Dictionary, chart: Dictionary, bal: Dictionary, rng: RandomNumberGenerator, p_conditions: Array = []) -> void:
	battlers = [player, foe]
	_moves = move_db
	_chart = chart
	_bal = bal
	_rng = rng
	conditions = p_conditions


## Move the side is forced to use this turn ("" = free choice).
func forced_move(side: int) -> String:
	return battlers[side].charging


func can_use(side: int, move_id: String) -> bool:
	var s: Dictionary = battlers[side].slot(move_id)
	return not s.is_empty() and int(s["uses"]) > 0


func effectiveness(move_type: String, target: Battler) -> float:
	var e: float = 1.0
	for t: String in target.types:
		e *= float(_chart[move_type][t])
	return e


## Expected damage factor, used by the AI: damage x hit chance.
func expected_damage(side: int, move_id: String) -> float:
	var m: Dictionary = _moves[move_id]
	if not _deals_damage(m):
		return 0.0
	return _damage_for(side, m, false) * _hit_chance(side, m) / 100.0


func take_turn(player_move: String, foe_move: String) -> Array[Dictionary]:
	_events = []
	if result != Result.ONGOING:
		return _events
	var chosen: Array[String] = [_resolve_choice(Side.PLAYER, player_move), _resolve_choice(Side.FOE, foe_move)]
	for side: int in _order(chosen):
		_act(side, chosen[side])
		if result != Result.ONGOING:
			return _events
	if chosen[0] == PASS and chosen[1] == PASS:
		result = Result.DRAW
		_emit("draw", Side.PLAYER)
	_end_turn()
	return _events


## A new creature takes the place of one that went down. The other side keeps its changes.
func replace(side: int, fresh: Battler) -> void:
	_end_turn()  # the turn was cut short when the creature went down
	battlers[side] = fresh
	result = Result.ONGOING


# ---------- turn ----------

func _resolve_choice(side: int, move_id: String) -> String:
	if not forced_move(side).is_empty():
		return forced_move(side)
	return move_id if can_use(side, move_id) else PASS


## Move priority first (a VLAN shield is up before any attack), then the DNS boost, then speed.
func _order(chosen: Array[String]) -> Array[int]:
	var keys: Array = []
	for side: int in 2:
		var b: Battler = battlers[side]
		var prio: int = 0 if chosen[side] == PASS else int(_moves[chosen[side]].get("priority", 0))
		keys.append([prio, 1 if b.boosted_moves > 0 else 0, float(b.stats["spd"]) * _stage(b, "spd")])
	for i: int in 3:
		if keys[0][i] != keys[1][i]:
			return [0, 1] if keys[0][i] > keys[1][i] else [1, 0]
	return [0, 1] if _rng.randf() < 0.5 else [1, 0]


func _act(side: int, move_id: String) -> void:
	var user: Battler = battlers[side]
	if move_id == PASS:
		_emit("pass", side)
		return
	if user.boosted_moves > 0:
		user.boosted_moves -= 1
	var move: Dictionary = _moves[move_id]
	var releasing: bool = user.charging == move_id
	if releasing:
		user.charging = ""
		_emit("release", side, {"move": move["name"]})
	else:
		var s: Dictionary = user.slot(move_id)
		s["uses"] = int(s["uses"]) - 1
		_emit("use", side, {"move": move["name"]})
		var charge: Dictionary = _effect(move, "two_turn_charge")
		if not charge.is_empty():
			user.charging = move_id
			_emit("charge", side, {"text": charge["params"]["charge_text"]})
			return
	if not _hits(side, move):
		return
	for e: Dictionary in move["effects"]:
		if e.has("chance") and _rng.randf() * 100.0 >= float(e["chance"]):
			continue
		_apply(side, move, e)
		if result != Result.ONGOING:
			return


func _end_turn() -> void:
	for b: Battler in battlers:
		for s: Dictionary in b.shields:
			if int(s["turns"]) > 0:
				s["turns"] = int(s["turns"]) - 1
		b.shields = b.shields.filter(func(s: Dictionary) -> bool: return int(s["turns"]) != 0 and int(s["hits"]) != 0)


# ---------- accuracy ----------

func _env_multiplier(move: Dictionary) -> float:
	for c: String in move.get("affected_by", []):
		if conditions.has(c):
			return float(_bal["state_defaults"]["%s_accuracy_mult" % c])
	return 1.0


func _hit_chance(side: int, move: Dictionary, with_env: bool = true) -> float:
	var charge: Dictionary = _effect(move, "two_turn_charge")
	if not charge.is_empty() and bool(charge["params"]["hit_never_misses"]):
		return 100.0
	return BattleMath.hit_chance(move["accuracy"], battlers[side].stages["accuracy"], battlers[1 - side].stages["evasion"],
		_env_multiplier(move) if with_env else 1.0, _bal)


func _hits(side: int, move: Dictionary) -> bool:
	# moves that only act on the user do not have to reach anybody
	if not move["effects"].any(func(e: Dictionary) -> bool: return _target(side, e) != side):
		return true
	var roll: float = _rng.randf() * 100.0
	if roll < _hit_chance(side, move):
		return true
	_emit("miss", side, {"move": move["name"]})
	if roll < _hit_chance(side, move, false):
		_emit("miss_interference", side)
	elif move.has("miss_text"):
		_emit("note", side, {"text": move["miss_text"]})
	return false


# ---------- effects ----------

func _effect(move: Dictionary, kind: String) -> Dictionary:
	for e: Dictionary in move["effects"]:
		if e["kind"] == kind:
			return e
	return {}


func _deals_damage(move: Dictionary) -> bool:
	return not _effect(move, "damage").is_empty() or not _effect(move, "two_turn_charge").is_empty()


func _target(side: int, e: Dictionary) -> int:
	var on_self: bool = e["kind"] in ["reduce_damage", "priority_boost"]
	if e.has("target"):
		on_self = e["target"] == "self"
	return side if on_self else 1 - side


func _apply(side: int, move: Dictionary, e: Dictionary) -> void:
	var p: Dictionary = e["params"]
	var tside: int = _target(side, e)
	var target: Battler = battlers[tside]
	match str(e["kind"]):
		"damage", "two_turn_charge":
			_deal_damage(side, move)
		"reveal":
			target.revealed[p["what"]] = true
			_emit("reveal_" + str(p["what"]), tside, {"value": target.hp if p["what"] == "hp" else "", "types": target.types})
		"stat_stage":
			_change_stage(tside, str(p["stat"]), int(p["stages"]))
		"reduce_damage":
			target.shields.append({"multiplier": float(p["multiplier"]), "turns": int(p.get("turns", -1)), "hits": int(p.get("hits", -1))})
			_emit("shield", tside)
		"priority_boost":
			target.boosted_moves = int(p["moves"])
			_emit("boost", tside, {"value": int(p["moves"])})
		_:
			push_error("[BattleEngine] efecto sin implementar: %s" % e["kind"])


func _change_stage(side: int, stat: String, amount: int) -> void:
	var b: Battler = battlers[side]
	var before: int = b.stages[stat]
	b.stages[stat] = clampi(before + amount, int(_bal["stat_stage"]["min"]), int(_bal["stat_stage"]["max"]))
	if b.stages[stat] == before:
		_emit("stage_limit", side, {"stat": stat})
	else:
		_emit("stage_up" if amount > 0 else "stage_down", side, {"stat": stat})


func _stage(b: Battler, stat: String) -> float:
	return BattleMath.stage_multiplier(b.stages[stat], _bal)


func _damage_for(side: int, move: Dictionary, with_shields: bool) -> int:
	var user: Battler = battlers[side]
	var target: Battler = battlers[1 - side]
	var mult: float = effectiveness(move["type"], target)
	if user.types.has(move["type"]):
		mult *= float(_bal["stab"])
	if with_shields:
		for s: Dictionary in target.shields:
			mult *= float(s["multiplier"])
	return BattleMath.damage(user.level, int(move["power"]), float(user.stats["atk"]) * _stage(user, "atk"),
		float(target.stats["def"]) * _stage(target, "def"), mult, _bal)


func _deal_damage(side: int, move: Dictionary) -> void:
	var tside: int = 1 - side
	var target: Battler = battlers[tside]
	var dmg: int = _damage_for(side, move, true)
	target.hp = maxi(0, target.hp - dmg)
	_emit("hit", tside, {"value": dmg})
	if not target.shields.is_empty():
		_emit("shielded", tside)
		for s: Dictionary in target.shields:
			if int(s["hits"]) > 0:
				s["hits"] = int(s["hits"]) - 1
		target.shields = target.shields.filter(func(s: Dictionary) -> bool: return int(s["hits"]) != 0)
	var eff: float = effectiveness(move["type"], target)
	if eff != 1.0:
		_emit("effective" if eff > 1.0 else "not_effective", tside)
	if target.is_down():
		result = Result.WIN if tside == Side.FOE else Result.LOSE
		_emit("down", tside)


func _emit(key: String, side: int, args: Dictionary = {}) -> void:
	var ev: Dictionary = {"key": key, "side": side, "hp": [battlers[0].hp, battlers[1].hp]}
	ev.merge(args)
	_events.append(ev)
