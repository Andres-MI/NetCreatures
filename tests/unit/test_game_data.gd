extends GutTest
## Phase 1 data: species, zones, dialogues, feedback, topics, balance.


func test_four_region1_species_class_c() -> void:
	assert_eq(DataLoader.creatures.size(), 4)
	for id: String in ["cablorm", "wavolt", "framix", "routron"]:
		var c: Dictionary = DataLoader.get_creature(id)
		assert_false(c.is_empty(), id)
		assert_eq(int(c["region"]), 1)
		assert_eq(c["capture_requirement"], {"kind": "class", "min_class": "C"})
	assert_eq(DataLoader.get_creature("framix")["types"], ["datalink"])
	assert_eq(DataLoader.get_creature("routron")["types"], ["network"])


func test_dataloader_has_no_errors() -> void:
	assert_eq(DataLoader.errors.size(), 0, str(DataLoader.errors))


func test_zones_reference_known_species() -> void:
	for z: String in ["west", "east"]:
		var zone: Dictionary = DataLoader.get_zone(z)
		assert_false(zone.is_empty(), z)
		assert_between(float(zone["encounter_rate"]), 0.0, 1.0)
		for e: Dictionary in zone["entries"]:
			assert_false(DataLoader.get_creature(e["species"]).is_empty())


func test_sprite_paths_resolve_and_missing_file_is_not_an_error() -> void:
	assert_eq(DataLoader.get_sprite_path("cablorm", "front"), DataLoader.SPRITE_DIR + "cablorm_front.png")
	assert_eq(DataLoader.get_sprite_path("cablorm", "icon"), DataLoader.SPRITE_DIR + "cablorm_icon.png")
	assert_eq(DataLoader.get_sprite_path("nope"), "")


func test_referenced_sprites_exist() -> void:
	for id: String in DataLoader.creatures:
		for kind: String in ["front", "back", "icon"]:
			var p: String = DataLoader.get_sprite_path(id, kind)
			assert_true(FileAccess.file_exists(p) or ResourceLoader.exists(p), "falta " + p)


func test_dialogues_and_feedback() -> void:
	var d: Dictionary = DataLoader.get_dialogue("professor_intro")
	assert_false(d.is_empty())
	assert_gt((d["lines"] as Array).size(), 2)
	for k: String in DataLoader.FEEDBACK_KEYS:
		assert_ne(DataLoader.get_feedback(k), "", k)
	assert_eq(DataLoader.get_feedback("nonexistent"), "")


func test_topic_and_balance() -> void:
	assert_true(DataLoader.topics.has("ip_assignment"))
	assert_eq(DataLoader.topics["ip_assignment"]["name_es"], "Asignar IP")
	assert_eq(int(DataLoader.get_balance("capture.max_attempts_per_encounter")), 3)


func test_zone_validation_errors() -> void:
	var bad: Dictionary = {"schema": 1, "zones": [{"zone_id": "z", "encounter_rate": 2, "entries": [{"species": "ghost", "weight": 1}]}]}
	var errs: PackedStringArray = DataValidator.validate_zones(bad, "zones/x.json", ["cablorm"])
	assert_eq(errs.size(), 2, str(errs))
