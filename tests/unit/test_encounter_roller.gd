extends GutTest

const SPECIES: Dictionary = {"a": {"wild_levels": [2, 4]}, "b": {"wild_levels": [7, 7]}}


func _zone(rate: float) -> Dictionary:
	return {"encounter_rate": rate, "entries": [{"species": "a", "weight": 3}, {"species": "b", "weight": 1}]}


func test_rate_zero_never_triggers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i: int in 200:
		assert_true(EncounterRoller.roll(_zone(0.0), rng, SPECIES).is_empty())


func test_rate_one_always_triggers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i: int in 200:
		assert_false(EncounterRoller.roll(_zone(1.0), rng, SPECIES).is_empty())


func test_rate_and_weights_are_respected() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var n: int = 20000
	var hits: int = 0
	var a: int = 0
	for i: int in n:
		var r: Dictionary = EncounterRoller.roll(_zone(0.25), rng, SPECIES)
		if not r.is_empty():
			hits += 1
			if r["species"] == "a":
				a += 1
	assert_almost_eq(float(hits) / n, 0.25, 0.02)
	assert_almost_eq(float(a) / hits, 0.75, 0.03)


func test_level_within_wild_levels() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 300:
		var r: Dictionary = EncounterRoller.roll(_zone(1.0), rng, SPECIES)
		var lv: int = int(r["level"])
		if r["species"] == "a":
			assert_between(lv, 2, 4)
		else:
			assert_eq(lv, 7)


func test_empty_entries_and_zero_weights() -> void:
	var rng := RandomNumberGenerator.new()
	assert_true(EncounterRoller.roll({"encounter_rate": 1.0, "entries": []}, rng, SPECIES).is_empty())
	assert_true(EncounterRoller.roll({"encounter_rate": 1.0, "entries": [{"species": "a", "weight": 0}]}, rng, SPECIES).is_empty())


func test_same_seed_same_result() -> void:
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 99
	r2.seed = 99
	for i: int in 50:
		assert_eq(EncounterRoller.roll(_zone(0.5), r1, SPECIES), EncounterRoller.roll(_zone(0.5), r2, SPECIES))


func test_uses_dataloader_by_default() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var zone: Dictionary = DataLoader.get_zone("west").duplicate()
	zone["encounter_rate"] = 1.0
	var r: Dictionary = EncounterRoller.roll(zone, rng)
	var wl: Array = DataLoader.get_creature(r["species"])["wild_levels"]
	assert_between(int(r["level"]), int(wl[0]), int(wl[1]))
