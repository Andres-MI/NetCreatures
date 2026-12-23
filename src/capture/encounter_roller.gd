class_name EncounterRoller
extends RefCounted
## Pure encounter roll for a grass step. All randomness comes from the injected RNG.


## Rolls one step in `zone` ({encounter_rate, entries:[{species, weight}]}).
## Returns {} (no encounter) or {species: String, level: int}.
## `creatures` (id -> species dict with wild_levels) defaults to DataLoader.creatures.
static func roll(zone: Dictionary, rng: RandomNumberGenerator, creatures: Dictionary = {}) -> Dictionary:
	var entries: Array = zone.get("entries", [])
	if entries.is_empty():
		return {}
	if rng.randf() >= float(zone.get("encounter_rate", 0.0)):
		return {}
	var species: String = _pick_species(entries, rng)
	if species.is_empty():
		return {}
	var data: Dictionary = creatures if not creatures.is_empty() else DataLoader.creatures
	var levels: Array = data.get(species, {}).get("wild_levels", [1, 1])
	return {"species": species, "level": rng.randi_range(int(levels[0]), int(levels[1]))}


static func _pick_species(entries: Array, rng: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for e: Dictionary in entries:
		total += maxf(float(e.get("weight", 0)), 0.0)
	if total <= 0.0:
		return ""
	var r: float = rng.randf() * total
	for e: Dictionary in entries:
		r -= maxf(float(e.get("weight", 0)), 0.0)
		if r < 0.0:
			return str(e["species"])
	return str(entries[entries.size() - 1]["species"])
