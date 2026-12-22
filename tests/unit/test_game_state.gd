extends GutTest
## GameState: capture, conflicts, gateway, team/storage, stats.

const NET: String = "home"


func before_each() -> void:
	GameState.new_game("Ana")


func after_all() -> void:
	GameState.reset()


func _cap(ip: String, species: String = "cablorm") -> Dictionary:
	return GameState.attempt_capture(species, 3, ip)


func test_new_game_home_network() -> void:
	var v: Dictionary = GameState.get_network_view()
	assert_eq(v["cidr"], "192.168.1.0/24")
	assert_eq(v["mask"], "255.255.255.0")
	assert_eq(v["gateway"], "192.168.1.1")
	assert_true(v["has_exit"])
	assert_eq(v["router_status"], "ok")
	assert_eq(GameState.player_name, "Ana")
	assert_eq(GameState.active_network_id(), "home")


func test_capture_ok() -> void:
	var r: Dictionary = _cap("192.168.1.10")
	assert_eq(r["result"], "OK")
	assert_false(r["fled"])
	assert_eq(r["uid"], "c_0001")
	assert_eq(GameState.team, ["c_0001"] as Array[String])
	var c: Dictionary = GameState.get_creature("c_0001")
	assert_eq(c["status"], "ready")
	assert_eq(c["ip"], "192.168.1.10")
	assert_eq(c["name"], "Cablorm")
	assert_eq(c["network_id"], "home")


func test_error_codes_do_not_change_state() -> void:
	var cases: Dictionary = {"abc": "INVALID_FORMAT", "10.0.0.5": "OUT_OF_RANGE", "192.168.1.0": "NETWORK_ADDRESS", "192.168.1.255": "BROADCAST_ADDRESS"}
	for ip: String in cases:
		GameState.start_encounter("cablorm", 3)
		var r: Dictionary = _cap(ip)
		assert_eq(r["result"], cases[ip], ip)
		assert_eq(r["uid"], "")
		assert_ne(r["message"], "")
		assert_true(GameState.creatures.is_empty())
		assert_true(GameState.team.is_empty())
	assert_true(GameState.get_network_view()["has_exit"])


func test_flee_after_max_attempts() -> void:
	GameState.start_encounter("cablorm", 3)
	var max_a: int = int(DataLoader.get_balance("capture.max_attempts_per_encounter"))
	for i: int in max_a - 1:
		assert_false(_cap("x")["fled"])
	var r: Dictionary = _cap("x")
	assert_true(r["fled"])
	assert_eq(r["message"], DataLoader.get_feedback("fled"))
	# a new encounter restarts the counter
	GameState.start_encounter("cablorm", 3)
	assert_false(_cap("x")["fled"])


func test_ip_conflict_blocks_both_and_reassign_unblocks_both() -> void:
	_cap("192.168.1.10")
	var r: Dictionary = _cap("192.168.1.10", "wavolt")
	assert_eq(r["result"], "IP_CONFLICT")
	for uid: String in ["c_0001", "c_0002"]:
		var c: Dictionary = GameState.get_creature(uid)
		assert_eq(c["status"], "blocked", uid)
		assert_eq(c["reason"], "ip_conflict")
		assert_eq(c["ip"], "192.168.1.10")
	assert_true(GameState.has_exit(NET))
	var fix: Dictionary = GameState.reassign_ip("c_0002", "192.168.1.11")
	assert_eq(fix["result"], "OK")
	assert_eq(GameState.get_creature("c_0001")["status"], "ready")
	assert_eq(GameState.get_creature("c_0001")["ip"], "192.168.1.10")
	assert_eq(GameState.get_creature("c_0002")["status"], "ready")
	assert_eq(GameState.get_creature("c_0002")["ip"], "192.168.1.11")


func test_reassign_owner_also_unblocks_both() -> void:
	_cap("192.168.1.10")
	_cap("192.168.1.10", "wavolt")
	assert_eq(GameState.reassign_ip("c_0001", "192.168.1.20")["result"], "OK")
	assert_eq(GameState.get_creature("c_0001")["status"], "ready")
	assert_eq(GameState.get_creature("c_0002")["status"], "ready")
	assert_eq(GameState.get_creature("c_0002")["ip"], "192.168.1.10")


func test_reassign_to_same_conflicting_ip_stays_blocked() -> void:
	_cap("192.168.1.10")
	_cap("192.168.1.10", "wavolt")
	assert_eq(GameState.reassign_ip("c_0001", "192.168.1.10")["result"], "IP_CONFLICT")
	assert_eq(GameState.get_creature("c_0001")["status"], "blocked")
	assert_eq(GameState.get_creature("c_0002")["status"], "blocked")


func test_reassign_bad_ip_keeps_blocked() -> void:
	_cap("192.168.1.10")
	_cap("192.168.1.10", "wavolt")
	assert_eq(GameState.reassign_ip("c_0002", "192.168.1.300")["result"], "INVALID_FORMAT")
	assert_eq(GameState.get_creature("c_0002")["status"], "blocked")


func test_gateway_conflict_removes_exit_and_fixing_restores_it() -> void:
	var exit_events: Array = []
	GameState.network_exit_changed.connect(func(n: String, e: bool) -> void: exit_events.append([n, e]))
	var r: Dictionary = _cap("192.168.1.1")
	assert_eq(r["result"], "GATEWAY_CONFLICT")
	var c: Dictionary = GameState.get_creature(r["uid"])
	assert_eq(c["status"], "blocked")
	assert_eq(c["reason"], "gateway_conflict")
	var v: Dictionary = GameState.get_network_view()
	assert_false(v["has_exit"])
	assert_eq(v["router_status"], "conflict")
	assert_false(GameState.has_exit(NET))
	assert_eq(GameState.reassign_ip(r["uid"], "192.168.1.1")["result"], "GATEWAY_CONFLICT")
	assert_eq(GameState.reassign_ip(r["uid"], "192.168.1.50")["result"], "OK")
	assert_true(GameState.has_exit(NET))
	assert_eq(GameState.get_network_view()["router_status"], "ok")
	assert_eq(exit_events, [[NET, false], [NET, true]])


func test_full_team_sends_to_storage() -> void:
	for i: int in GameState.team_max():
		assert_eq(_cap("192.168.1.%d" % (10 + i))["result"], "OK")
	assert_eq(GameState.team.size(), GameState.team_max())
	var r: Dictionary = _cap("192.168.1.100")
	assert_eq(r["result"], "OK")
	assert_eq(GameState.team.size(), GameState.team_max())
	assert_eq(GameState.storage, [r["uid"]] as Array[String])


func test_no_exit_blocks_transfers_and_full_team_blocks_capture() -> void:
	_cap("192.168.1.10")
	_cap("192.168.1.1", "wavolt")  # gateway conflict: no exit
	assert_false(GameState.move_to_storage("c_0001"))
	assert_true(GameState.team.has("c_0001"))
	for i: int in GameState.team_max() - 2:
		_cap("192.168.1.%d" % (20 + i))
	assert_eq(GameState.team.size(), GameState.team_max())
	var now: Dictionary = GameState.can_capture_now()
	assert_false(now["ok"])
	assert_ne(now["reason"], "")
	var r: Dictionary = _cap("192.168.1.99")
	assert_eq(r["result"], "NO_SPACE")
	assert_eq(r["uid"], "")
	assert_eq(GameState.creatures.size(), GameState.team_max())
	assert_false(GameState.stats.has("ip_range"))


func test_move_team_storage_with_exit() -> void:
	_cap("192.168.1.10")
	assert_true(GameState.move_to_storage("c_0001"))
	assert_true(GameState.team.is_empty())
	assert_eq(GameState.storage, ["c_0001"] as Array[String])
	assert_true(GameState.move_to_team("c_0001"))
	assert_false(GameState.move_to_team("c_0001"))
	assert_false(GameState.move_to_storage("nope"))


func test_move_to_team_respects_limit() -> void:
	for i: int in GameState.team_max() + 1:
		_cap("192.168.1.%d" % (10 + i))
	var stored: String = GameState.storage[0]
	assert_false(GameState.move_to_team(stored))
	assert_true(GameState.move_to_storage(GameState.team[0]))
	assert_true(GameState.move_to_team(stored))


func test_not_allowed_species() -> void:
	assert_eq(GameState.attempt_capture("ghost", 1, "192.168.1.10")["result"], "NOT_ALLOWED")
	assert_true(GameState.creatures.is_empty())


func test_signals_emitted() -> void:
	watch_signals(GameState)
	_cap("192.168.1.10")
	assert_signal_emitted(GameState, "capture_resolved")
	assert_signal_emitted(GameState, "team_changed")
	assert_signal_emitted(GameState, "network_changed")
	assert_signal_emitted(GameState, "creature_status_changed")
	assert_signal_emitted(GameState, "stats_changed")
	GameState.set_flag("intro_done", true)
	assert_signal_emitted_with_parameters(GameState, "flag_changed", ["intro_done"])
	assert_eq(GameState.get_flag("intro_done", false), true)
	assert_eq(GameState.get_flag("zzz", 5), 5)


func _stat(topic: String) -> Dictionary:
	return GameState.stats.get(topic, {"attempts": 0, "correct": 0, "errors": 0})


func test_stats_per_result() -> void:
	var expect: Dictionary = {
		"abc": "ip_format", "10.0.0.5": "ip_range", "192.168.1.0": "network_broadcast",
		"192.168.1.255": "network_broadcast",
	}
	for ip: String in expect:
		GameState.start_encounter("cablorm", 3)
		_cap(ip)
	assert_eq(_stat("ip_format"), {"attempts": 1, "correct": 0, "errors": 1})
	assert_eq(_stat("ip_range"), {"attempts": 1, "correct": 0, "errors": 1})
	assert_eq(_stat("network_broadcast"), {"attempts": 2, "correct": 0, "errors": 2})
	_cap("192.168.1.10")
	assert_eq(_stat("ip_assignment"), {"attempts": 1, "correct": 1, "errors": 0})
	_cap("192.168.1.10", "wavolt")
	assert_eq(_stat("ip_conflict"), {"attempts": 1, "correct": 0, "errors": 1})
	_cap("192.168.1.1", "framix")
	assert_eq(_stat("gateway_conflict"), {"attempts": 1, "correct": 0, "errors": 1})
	for t: String in GameState.stats:
		var s: Dictionary = GameState.stats[t]
		assert_eq(s["attempts"], s["correct"] + s["errors"], t)


func test_stats_resolving_blocks_count_as_correct_on_their_topic() -> void:
	_cap("192.168.1.10")
	_cap("192.168.1.10", "wavolt")
	GameState.reassign_ip("c_0002", "192.168.1.11")
	assert_eq(_stat("ip_conflict"), {"attempts": 2, "correct": 1, "errors": 1})
	var g: String = _cap("192.168.1.1", "framix")["uid"]
	GameState.reassign_ip(g, "192.168.1.1")
	GameState.reassign_ip(g, "192.168.1.12")
	assert_eq(_stat("gateway_conflict"), {"attempts": 3, "correct": 1, "errors": 2})
	for t: String in GameState.stats:
		var s: Dictionary = GameState.stats[t]
		assert_eq(s["attempts"], s["correct"] + s["errors"], t)


func test_network_view_orders_ready_by_ip_then_blocked() -> void:
	_cap("192.168.1.30")
	_cap("192.168.1.9")
	_cap("192.168.1.30", "wavolt")
	var ips: Array = []
	for dev: Dictionary in GameState.get_network_view()["devices"]:
		ips.append([dev["status"], dev["ip"]])
	assert_eq(ips[0], ["ready", "192.168.1.9"])
	assert_eq(ips[1][0], "blocked")
	assert_eq(ips[2][0], "blocked")


func test_serialization_roundtrip_with_conflicts() -> void:
	_cap("192.168.1.10")
	_cap("192.168.1.10", "wavolt")
	_cap("192.168.1.1", "framix")
	_cap("192.168.1.40", "routron")
	GameState.set_flag("intro_done", true)
	var d: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	var before: Dictionary = GameState.to_dict()
	assert_true(GameState.load_dict(d))
	assert_eq(GameState.to_dict(), before)
	assert_false(GameState.has_exit(NET))
	assert_eq(GameState.reassign_ip("c_0002", "192.168.1.11")["result"], "OK")
	assert_eq(GameState.get_creature("c_0001")["status"], "ready")
	var r: Dictionary = _cap("192.168.1.77")
	assert_eq(r["uid"], "c_0005")
