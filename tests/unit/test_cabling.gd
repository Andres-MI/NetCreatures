extends GutTest
## Gym 1 puzzle with the real data file.

const SRV: String = "192.168.50.10"

var _puzzle: Dictionary


func before_all() -> void:
	_puzzle = JSON.parse_string(FileAccess.get_file_as_string("res://data/puzzles/gym1.json"))


func _net(fault: int) -> Cabling:
	return Cabling.new(_puzzle, fault)


func test_every_fault_starts_broken_only_where_expected() -> void:
	assert_eq(_net(0).failing_computers(), ["pc1"] as Array[String])
	assert_eq(_net(1).failing_computers(), ["pc2"] as Array[String])
	assert_eq(_net(2).failing_computers(), ["pc1", "pc2", "pc3"] as Array[String])


func test_fault_1_plugging_the_cable_solves_it() -> void:
	var n: Cabling = _net(0)
	assert_false(n.link_up("pc1"))
	assert_false(n.link_up("sw1"), "both ends of a dead link are off")
	assert_true(n.link_up("sw2"))
	assert_true(n.box_cables().is_empty(), "no spares before the tester")
	assert_true(n.free_ports("c1", "b").has("r1"))
	assert_true(n.plug("c1", "b", "r1"))
	assert_true(n.is_solved())


func test_fault_1_wrong_socket_does_not_work() -> void:
	var n: Cabling = _net(0)
	assert_eq(n.free_ports("c1", "b"), ["r1", "r4"] as Array[String])
	assert_true(n.plug("c1", "b", "r4"))
	assert_false(n.is_solved())
	assert_false(n.plug("c1", "b", "r1"), "that end is already plugged")


func test_fault_2_needs_the_good_spare() -> void:
	var n: Cabling = _net(1)
	assert_true(n.test_cable("c2").is_empty(), "the tester needs both ends free")
	n.unplug("c2", "a")
	n.unplug("c2", "b")
	assert_eq(n.test_cable("c2"), [true, true, false, true, true, true, true, true] as Array[bool])
	assert_eq(n.test_cable("s1")[5], false)
	assert_false(n.test_cable("s2").has(false))
	assert_true(n.replace_cable("c2", "s1"), "c2 was really broken")
	assert_false(n.is_solved())
	assert_true(n.replace_cable("s1", "s2"))
	assert_true(n.is_solved())
	assert_eq(n.cables["s2"]["a"], "pc2")
	assert_eq(n.box_cables(), ["c2", "s1"] as Array[String])


func test_replacing_a_healthy_cable_is_reported() -> void:
	var n: Cabling = _net(1)
	assert_false(n.replace_cable("c5", "s2"))
	assert_false(n.is_solved())


func test_unused_wire_does_not_cut_the_link() -> void:
	var n: Cabling = _net(0)
	n.plug("c1", "b", "r1")
	n.cables["c1"]["broken"] = [4]
	assert_true(n.is_solved(), "100BASE-TX only uses 1, 2, 3 and 6")
	n.cables["c1"]["broken"] = [6]
	assert_false(n.is_solved())


func test_fault_3_has_two_causes() -> void:
	var n: Cabling = _net(2)
	assert_false(n.link_up("srv1"))
	n.set_power("sw", true)
	assert_eq(n.failing_computers(), ["pc3"] as Array[String])
	n.unplug("c6", "a")
	assert_eq(n.free_ports("c6", "a"), ["p3", "p4"] as Array[String])
	n.plug("c6", "a", "p3")
	assert_true(n.is_solved())


func test_any_switch_port_works() -> void:
	var n: Cabling = _net(0)
	n.plug("c1", "b", "r1")
	n.unplug("c4", "b")
	assert_false(n.is_solved())
	assert_true(n.plug("c4", "b", "sw5"))
	assert_true(n.is_solved())


func test_ping_results() -> void:
	var n: Cabling = _net(0)
	assert_eq(n.ping("pc1", SRV), Cabling.Ping.NO_LINK)
	assert_eq(n.ping("pc2", SRV), Cabling.Ping.REPLY)
	assert_eq(n.ping("pc2", "192.168.50.11"), Cabling.Ping.UNREACHABLE, "pc1 has no link")
	assert_eq(n.ping("pc2", "192.168.50.99"), Cabling.Ping.UNREACHABLE)
	assert_eq(n.ping("pc2", "192.168.1.10"), Cabling.Ping.OUTSIDE)
	assert_eq(n.ping("pc2", "192.168.50.255"), Cabling.Ping.NOT_A_HOST)
	assert_eq(n.ping("pc2", "hola"), Cabling.Ping.INVALID)


func test_gym_progress_tool_badge_and_stats() -> void:
	GameState.new_game("Test")
	assert_false(GameState.has_tool("tool_cable_tester"))
	GameState.complete_fault("gym1")
	assert_true(GameState.has_tool("tool_cable_tester"))
	GameState.record_needless_change("gym1")
	GameState.complete_fault("gym1")
	assert_false(GameState.gym_network_fixed("gym1"))
	GameState.complete_fault("gym1")
	assert_true(GameState.gym_network_fixed("gym1"))
	var s: Dictionary = GameState.stats["diagnosis_physical"]
	assert_eq([int(s["correct"]), int(s["errors"])], [3, 1])
	GameState.award_badge("gym1")
	GameState.award_badge("gym1")
	assert_eq(GameState.badges, ["physical_badge"] as Array[String])
	var saved: Dictionary = GameState.to_dict()
	GameState.reset()
	assert_true(GameState.load_dict(JSON.parse_string(JSON.stringify(saved))))
	assert_true(GameState.gym_network_fixed("gym1"))
	assert_true(GameState.has_tool("tool_cable_tester"))
	GameState.reset()


func test_puzzle_validator_catches_bad_references() -> void:
	assert_eq(DataValidator.validate_puzzle(_puzzle, "p").size(), 0)
	var bad: Dictionary = _puzzle.duplicate(true)
	bad["cables"][0]["b"] = "r9"
	bad["faults"][0]["changes"] = [{"cable": "nope", "end": "a", "plug": null}]
	bad["faults"][1]["hints"] = []
	assert_eq(DataValidator.validate_puzzle(bad, "p").size(), 3)


func test_loopback_answers_without_a_cable() -> void:
	var net := Cabling.new(_puzzle, 0)
	assert_eq(net.ping("pc1", "192.168.50.10"), Cabling.Ping.NO_LINK)
	assert_eq(net.ping("pc1", "127.0.0.1"), Cabling.Ping.REPLY)
