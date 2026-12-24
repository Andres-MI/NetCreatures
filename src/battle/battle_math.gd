class_name BattleMath
extends RefCounted
## Pure battle formulas. Every constant comes from balance.json.


static func stats_at(base: Dictionary, level: int, bal: Dictionary) -> Dictionary:
	var f: Dictionary = bal["stat_formula"]
	var out: Dictionary = {}
	for stat: String in base:
		var grown: int = int(floor(2.0 * float(base[stat]) * level / float(f["base_div"])))
		out[stat] = grown + (level + int(f["hp_level_add"]) if stat == "hp" else int(f["other_add"]))
	return out


static func stage_multiplier(stage: int, bal: Dictionary) -> float:
	var b: float = float(bal["stat_stage"]["base"])
	return maxf(b, b + stage) / maxf(b, b - stage)


## multiplier = effectiveness x STAB x shields. Any hit deals at least 1.
static func damage(level: int, power: int, atk: float, def: float, multiplier: float, bal: Dictionary) -> int:
	var d: Dictionary = bal["damage"]
	var raw: float = (float(d["level_mult"]) * level / float(d["level_div"]) + float(d["level_add"])) * power * atk / def
	return maxi(1, int(floor(floor(raw / float(d["divisor"]) + float(d["flat_add"])) * multiplier)))


## Hit chance in %, 100 when accuracy is null (never misses).
static func hit_chance(accuracy: Variant, acc_stage: int, eva_stage: int, env_multiplier: float, bal: Dictionary) -> float:
	if accuracy == null:
		return 100.0
	var pct: float = float(accuracy) * stage_multiplier(acc_stage, bal) / stage_multiplier(eva_stage, bal) * env_multiplier
	return clampf(pct, float(bal["combat"]["min_accuracy"]), 100.0)
