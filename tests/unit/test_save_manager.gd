extends GutTest
## SaveManager: save/load, migrations, atomic write, export/import, rejections.

var sm: Node


func before_each() -> void:
	sm = load("res://src/core/save_manager.gd").new()
	sm.save_path = "user://test_save.json"
	sm.backup_path = "user://test_backup.json"
	add_child_autofree(sm)
	_clean()
	GameState.new_game("Ana")
	GameState.attempt_capture("cablisk", 3, "192.168.1.10")
	GameState.attempt_capture("wyfox", 4, "192.168.1.10")      # conflict
	GameState.attempt_capture("portoise", 5, "192.168.1.1")   # gateway
	GameState.attempt_capture("routowl", 6, "192.168.1.40")
	GameState.set_flag("intro_done", true)
	GameState.badges.append("physical_badge")


func after_each() -> void:
	_clean()


func after_all() -> void:
	GameState.reset()


func _clean() -> void:
	for p: String in [sm.save_path, sm.save_path + ".tmp", sm.backup_path, sm.backup_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _state() -> Dictionary:
	return GameState.to_dict()


func _mutated_state_json(mut: Callable) -> String:
	var d: Dictionary = sm.build_save()
	mut.call(d)
	return JSON.stringify(d)


func test_save_then_load_identical() -> void:
	var before: Dictionary = _state()
	assert_true(sm.save_now())
	assert_true(sm.has_save())
	GameState.new_game("Otro")
	assert_true(sm.load_game())
	assert_eq(_state(), before)


func test_load_without_save_returns_false() -> void:
	assert_false(sm.has_save())
	assert_false(sm.load_game())


func test_atomic_write_failure_keeps_previous_save() -> void:
	assert_true(sm.save_now())
	var good: String = FileAccess.get_file_as_string(sm.save_path)
	GameState.set_flag("later", 5)
	sm.simulate_write_failure = true
	assert_false(sm.save_now())
	assert_eq(FileAccess.get_file_as_string(sm.save_path), good)
	sm.simulate_write_failure = false
	assert_true(sm.load_game())
	assert_false(GameState.flags.has("later"))


func test_migration_chain_with_synthetic_versions() -> void:
	var m: Dictionary = {
		1: func(d: Dictionary) -> Dictionary:
			d["a"] = 1
			return d,
		2: func(d: Dictionary) -> Dictionary:
			d["b"] = int(d["a"]) + 1
			return d,
	}
	var out: Dictionary = sm.migrate({"save_version": 1}, 3, m)
	assert_eq(out, {"save_version": 3, "a": 1, "b": 2})
	assert_eq(sm.migrate({"save_version": 3}, 3, m), {"save_version": 3})


func test_export_json_roundtrip() -> void:
	var before: Dictionary = _state()
	var text: String = sm.export_json()
	GameState.new_game("Otro")
	var r: Dictionary = sm.import_text(text)
	assert_true(r["ok"], r["reason"])
	assert_eq(r["summary"]["name"], "Ana")
	assert_eq(r["summary"]["creatures"], 4)
	assert_eq(r["summary"]["badges"], 1)
	assert_eq(GameState.player_name, "Otro", "import_text no toca la partida")
	assert_true(sm.confirm_import())
	assert_eq(_state(), before)
	assert_true(sm.has_backup())


func test_export_code_roundtrip() -> void:
	var before: Dictionary = _state()
	var code: String = sm.export_code()
	assert_true(code.begins_with("NC1:"))
	assert_false("\n" in code)
	GameState.new_game("Otro")
	var r: Dictionary = sm.import_text(code)
	assert_true(r["ok"], r["reason"])
	assert_true(sm.confirm_import())
	assert_eq(_state(), before)


func test_confirm_without_pending_fails() -> void:
	assert_false(sm.confirm_import())


func _assert_rejected(text: String, reason: String) -> void:
	var before: Dictionary = _state()
	var r: Dictionary = sm.import_text(text)
	assert_false(r["ok"])
	assert_eq(r["reason"], reason)
	assert_eq(_state(), before, "la partida no cambia")
	assert_false(sm.confirm_import())
	assert_ne(sm.reason_text(reason), reason, "hay texto en español para " + reason)


func test_reject_invalid_json() -> void:
	_assert_rejected("{no es json", "invalid_json")
	_assert_rejected("[1,2]", "not_object")
	_assert_rejected("", "no_data")


func test_reject_bad_code() -> void:
	_assert_rejected("NC1:%%%%", "bad_code")
	_assert_rejected("NC1:" + Marshalls.raw_to_base64("hola mundo no gzip".to_utf8_buffer()), "bad_code")


func test_reject_newer_version() -> void:
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["save_version"] = sm.SAVE_VERSION + 1), "version_newer")
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["save_version"] = "x"), "version_invalid")


func test_reject_structure() -> void:
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d.erase("team")), "structure")
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["stats"] = {"ip_range": {"attempts": 3, "correct": 1, "errors": 1}}), "structure")
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["team"] = ["c_0001", "c_0001"]), "structure")


func test_reject_unknown_uid() -> void:
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["team"].append("c_0999")), "unknown_uid")


func test_reject_unknown_species_and_move_and_network() -> void:
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["creatures"]["c_0001"]["species"] = "ghost"), "unknown_species")
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["creatures"]["c_0001"]["moves"][0]["id"] = "ghost"), "unknown_move")
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void: d["networks"][0]["source"] = "nope"), "unknown_network")


func test_reject_ip_outside_network() -> void:
	_assert_rejected(_mutated_state_json(func(d: Dictionary) -> void:
		var devs: Dictionary = d["networks"][0]["devices"]
		for ip: String in devs.keys():
			if devs[ip] == "c_0004":
				devs.erase(ip)
				devs["10.0.0.4"] = "c_0004"
				d["creatures"]["c_0004"]["ip"] = "10.0.0.4"), "bad_ip")


func test_reject_input_over_2mb() -> void:
	var big: String = "x".repeat(sm.MAX_INPUT_BYTES + 1)
	_assert_rejected(big, "too_large")


func test_reject_decompression_bomb() -> void:
	var zeros := PackedByteArray()
	zeros.resize(sm.MAX_DECOMPRESSED_BYTES + 1024)
	var code: String = "NC1:" + Marshalls.raw_to_base64(sm._gzip(zeros))
	assert_lt(code.length(), sm.MAX_INPUT_BYTES, "el código en sí es pequeño")
	_assert_rejected(code, "decompress_too_large")


func test_failed_import_keeps_game_and_pending_cleared() -> void:
	assert_true(sm.import_text(sm.export_json())["ok"])
	assert_false(sm.import_text("basura")["ok"])
	assert_false(sm.confirm_import())


func test_autosave_is_debounced() -> void:
	watch_signals(sm)
	sm.request_autosave()
	sm.request_autosave()
	sm.request_autosave()
	await wait_seconds(sm.AUTOSAVE_DELAY_S + 0.5)
	assert_signal_emit_count(sm, "saved", 1)
	assert_true(sm.has_save())
