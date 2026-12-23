extends GutTest
## Unit tests for DataValidator using in-memory dictionaries and the real data files.

const TYPES: Array = ["physical", "datalink", "network", "transport", "application"]


func _read(file: String) -> Dictionary:
	var json := JSON.new()
	assert_eq(json.parse(FileAccess.get_file_as_string("res://data/" + file)), OK, file)
	return json.data


func _has_error(errs: PackedStringArray, needle: String) -> bool:
	for e: String in errs:
		if needle in e:
			return true
	return false


func test_real_data_loads_without_errors() -> void:
	var loader: Node = load("res://src/core/data_loader.gd").new()
	var ok: bool = loader.load_all()
	assert_true(ok, "errores: %s" % str(loader.errors))
	assert_eq(loader.errors.size(), 0)
	assert_eq(loader.moves.size(), 10)
	assert_eq(loader.creatures.size(), 4)
	assert_eq(loader.networks.size(), 5)
	assert_eq(loader.get_network("apipa")["failure_rate"], 0.5, "@balance resuelto")
	assert_eq(int(loader.get_balance("damage.divisor")), 50)
	assert_true(loader.get_move("nope").is_empty())
	loader.free()


func test_type_chart_all_25_pairs() -> void:
	var expected: Dictionary = {
		"physical": [1, 2, 1, 0.5, 1],
		"datalink": [0.5, 1, 2, 1, 1],
		"network": [1, 0.5, 1, 2, 1],
		"transport": [2, 1, 0.5, 1, 1],
		"application": [1, 1, 1, 1, 1],
	}
	var loader: Node = load("res://src/core/data_loader.gd").new()
	loader.load_all()
	for atk: String in expected:
		for i: int in TYPES.size():
			assert_eq(loader.get_effectiveness(atk, TYPES[i]), float(expected[atk][i]), "%s -> %s" % [atk, TYPES[i]])
	loader.free()


func test_real_files_pass_validator() -> void:
	assert_eq(DataValidator.validate_type_chart(_read("type_chart.json")).size(), 0)
	assert_eq(DataValidator.validate_balance(_read("balance.json")).size(), 0)


func test_missing_required_field() -> void:
	var d: Dictionary = _read("moves.json")
	d["moves"][0].erase("teaches")
	var errs: PackedStringArray = DataValidator.validate_moves(d, TYPES)
	assert_true(_has_error(errs, "moves.json > utp: falta el campo obligatorio 'teaches'"), str(errs))


func test_unknown_type() -> void:
	var d: Dictionary = _read("moves.json")
	d["moves"][0]["type"] = "quantum"
	var errs: PackedStringArray = DataValidator.validate_moves(d, TYPES)
	assert_true(_has_error(errs, "quantum"), str(errs))


func test_duplicate_id() -> void:
	var d: Dictionary = _read("moves.json")
	d["moves"][1]["id"] = "utp"
	var errs: PackedStringArray = DataValidator.validate_moves(d, TYPES)
	assert_true(_has_error(errs, "id duplicado"), str(errs))


func test_learnset_unknown_move() -> void:
	var d: Dictionary = _read("creatures.json")
	d["creatures"][0]["learnset"].append({"level": 10, "move": "ghost_move"})
	var errs: PackedStringArray = DataValidator.validate_creatures(d, ["utp", "wifi", "tcp", "icmp"], TYPES, 4)
	assert_true(_has_error(errs, "ghost_move"), str(errs))


func test_effectiveness_invalid_value() -> void:
	var d: Dictionary = _read("type_chart.json")
	d["effectiveness"]["physical"]["datalink"] = 3
	assert_true(_has_error(DataValidator.validate_type_chart(d), "valor 3 no válido"))
	d["effectiveness"]["physical"]["datalink"] = 0
	assert_true(_has_error(DataValidator.validate_type_chart(d), "nunca 0"))


func test_network_invalid_ip_and_prefix() -> void:
	var bal: Dictionary = _read("balance.json")
	var d: Dictionary = _read("capture_networks.json")
	d["networks"][0]["network"] = "192.168.1.300"
	assert_true(_has_error(DataValidator.validate_networks(d, bal), "IPv4 no válida"))
	d = _read("capture_networks.json")
	d["networks"][0]["prefix"] = 33
	assert_true(_has_error(DataValidator.validate_networks(d, bal), "prefix"))


func test_gateway_outside_network() -> void:
	var d: Dictionary = _read("capture_networks.json")
	d["networks"][0]["gateway"] = "192.168.2.1"
	var errs: PackedStringArray = DataValidator.validate_networks(d, _read("balance.json"))
	assert_true(_has_error(errs, "no pertenece a la red"), str(errs))


func test_ip_rejects_signs_and_spaces() -> void:
	assert_eq(DataValidator.ip_to_int("+1.2.3.4"), -1)
	assert_eq(DataValidator.ip_to_int("1.2.3.+4"), -1)
	assert_eq(DataValidator.ip_to_int("1. 2.3.4"), -1)
	assert_eq(DataValidator.ip_to_int("-1.2.3.4"), -1)
	assert_eq(DataValidator.ip_to_int("192.168.1.1"), 0xC0A80101)


func test_class_network_must_be_in_private_block() -> void:
	var bal: Dictionary = _read("balance.json")
	var d: Dictionary = _read("capture_networks.json")
	d["networks"][1]["network"] = "173.16.0.0"
	d["networks"][1]["gateway"] = "173.16.0.1"
	assert_true(_has_error(DataValidator.validate_networks(d, bal), "clase B privada"))
	d = _read("capture_networks.json")
	d["networks"][0]["network"] = "10.1.0.0"
	d["networks"][0]["gateway"] = "10.1.0.1"
	assert_true(_has_error(DataValidator.validate_networks(d, bal), "clase C privada"))
	d = _read("capture_networks.json")
	d["networks"][2]["network"] = "10.0.0.0"
	d["networks"][2]["prefix"] = 16
	assert_true(_has_error(DataValidator.validate_networks(d, bal), "prefix"))


func test_subnet_network_prefix_range_16_30() -> void:
	var bal: Dictionary = _read("balance.json")
	var d: Dictionary = _read("capture_networks.json")
	d["networks"].append({"id":"sub","name":"Sub","kind":"subnet","class":null,"network":"10.0.0.0",
		"prefix":12,"gateway":"10.0.0.1","region_unlocked":2,"failure_rate":0.0,"needs_router":true,"description":"x"})
	assert_true(_has_error(DataValidator.validate_networks(d, bal), "entre 16 y 30"))


func test_icmp_reveals_type_and_hp() -> void:
	var d: Dictionary = _read("moves.json")
	var whats: Array = []
	for m: Dictionary in d["moves"]:
		if m["id"] == "icmp":
			for e: Dictionary in m["effects"]:
				whats.append(e["params"]["what"])
	assert_true(whats.has("type") and whats.has("hp") and not whats.has("weakness"), str(whats))


func test_battle_text_requires_every_event_and_stat() -> void:
	var d: Dictionary = DataLoader.battle_text.duplicate(true)
	assert_eq(DataValidator.validate_battle_text(d, DataLoader.BATTLE_TEXT_KEYS).size(), 0)
	d["text"].erase("miss")
	d["stats"].erase("spd")
	assert_eq(DataValidator.validate_battle_text(d, DataLoader.BATTLE_TEXT_KEYS).size(), 2)
