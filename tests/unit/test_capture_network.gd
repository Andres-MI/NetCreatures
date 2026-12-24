extends GutTest

const R := CaptureNetwork.AssignResult

func _net() -> CaptureNetwork:
	return CaptureNetwork.create("192.168.1.0", 24, "192.168.1.1")


func test_ok_and_free_count() -> void:
	var n := _net()
	assert_eq(n.free_ip_count(), 253)
	assert_eq(n.assign("a", "192.168.1.10"), R.OK)
	assert_eq(n.devices["192.168.1.10"], "a")
	assert_false(n.is_blocked("a"))
	assert_eq(n.free_ip_count(), 252)
	assert_true(n.has_exit())


func test_invalid_paths() -> void:
	var n := _net()
	assert_eq(n.assign("a", "192.168.1.256"), R.INVALID_FORMAT)
	assert_eq(n.assign("a", "192.168.1"), R.INVALID_FORMAT)
	assert_eq(n.assign("a", "192.168.2.5"), R.OUT_OF_RANGE)
	assert_eq(n.assign("a", "10.0.0.5"), R.OUT_OF_RANGE)
	assert_eq(n.assign("a", "192.168.1.0"), R.NETWORK_ADDRESS)
	assert_eq(n.assign("a", "192.168.1.255"), R.BROADCAST_ADDRESS)
	assert_true(n.devices.is_empty())
	assert_false(n.is_blocked("a"))


func test_invalid_keeps_previous_position() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	assert_eq(n.reassign("a", "192.168.1.255"), R.BROADCAST_ADDRESS)
	assert_eq(n.devices["192.168.1.10"], "a")


func test_message_keys() -> void:
	for r: int in CaptureNetwork.AssignResult.values():
		assert_ne(CaptureNetwork.message_key(r), "assign.unknown")


func test_gateway_conflict_and_recovery() -> void:
	var n := _net()
	assert_eq(n.assign("a", "192.168.1.1"), R.GATEWAY_CONFLICT)
	assert_false(n.has_exit())
	assert_true(n.is_blocked("a"))
	assert_eq(n.reassign("a", "192.168.1.20"), R.OK)
	assert_true(n.has_exit())
	assert_false(n.is_blocked("a"))
	n.assign("b", "192.168.1.1")
	assert_false(n.has_exit())
	n.release("b")
	assert_true(n.has_exit())


func test_no_router_no_exit() -> void:
	var n := CaptureNetwork.create("192.168.1.0", 24, "192.168.1.1", false)
	assert_false(n.has_exit())
	n.router_installed = true
	assert_true(n.has_exit())


func test_ip_conflict_blocks_both() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	assert_eq(n.assign("b", "192.168.1.10"), R.IP_CONFLICT)
	assert_true(n.is_blocked("a"))
	assert_true(n.is_blocked("b"))
	assert_true(n.has_exit())


func test_conflict_resolved_by_moving_newcomer() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	n.assign("b", "192.168.1.10")
	assert_eq(n.reassign("b", "192.168.1.11"), R.OK)
	assert_false(n.is_blocked("a"))
	assert_false(n.is_blocked("b"))
	assert_eq(n.devices["192.168.1.10"], "a")
	assert_eq(n.devices["192.168.1.11"], "b")


func test_conflict_resolved_by_moving_owner() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	n.assign("b", "192.168.1.10")
	assert_eq(n.reassign("a", "192.168.1.30"), R.OK)
	assert_false(n.is_blocked("a"))
	assert_false(n.is_blocked("b"))
	assert_eq(n.devices["192.168.1.10"], "b")


func test_reassign_to_another_conflict_keeps_blocked() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	n.assign("c", "192.168.1.20")
	n.assign("b", "192.168.1.10")
	assert_eq(n.reassign("b", "192.168.1.20"), R.IP_CONFLICT)
	assert_false(n.is_blocked("a"))
	assert_true(n.is_blocked("b"))
	assert_true(n.is_blocked("c"))


func test_release_unblocks_partner() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	n.assign("b", "192.168.1.10")
	n.release("b")
	assert_false(n.is_blocked("a"))
	n.assign("b", "192.168.1.10")
	n.release("a")
	assert_false(n.is_blocked("b"))
	assert_eq(n.devices["192.168.1.10"], "b")


func test_three_way_conflict() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	n.assign("b", "192.168.1.10")
	n.assign("c", "192.168.1.10")
	n.reassign("b", "192.168.1.11")
	assert_false(n.is_blocked("b"))
	assert_true(n.is_blocked("a"))
	assert_true(n.is_blocked("c"))
	n.reassign("c", "192.168.1.12")
	assert_false(n.is_blocked("a"))
	assert_false(n.is_blocked("c"))


func test_same_ip_same_creature_is_ok() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	assert_eq(n.assign("a", "192.168.1.10"), R.OK)
	assert_eq(n.devices.size(), 1)


func test_slash16_edge_hosts_valid() -> void:
	var n := CaptureNetwork.create("172.16.0.0", 16, "172.16.0.1")
	assert_eq(n.assign("a", "172.16.0.255"), R.OK)
	assert_eq(n.assign("b", "172.16.1.0"), R.OK)
	assert_eq(n.assign("c", "172.16.255.255"), R.BROADCAST_ADDRESS)
	assert_eq(n.assign("c", "172.16.0.0"), R.NETWORK_ADDRESS)


func test_slash26_range() -> void:
	var n := CaptureNetwork.create("192.168.10.64", 26, "192.168.10.65")
	assert_eq(n.assign("a", "192.168.10.66"), R.OK)
	assert_eq(n.assign("b", "192.168.10.126"), R.OK)
	assert_eq(n.assign("c", "192.168.10.127"), R.BROADCAST_ADDRESS)
	assert_eq(n.assign("c", "192.168.10.64"), R.NETWORK_ADDRESS)
	assert_eq(n.assign("c", "192.168.10.65"), R.GATEWAY_CONFLICT)
	assert_eq(n.free_ip_count(), 61 - 2)


func test_serialization_roundtrip() -> void:
	var n := _net()
	n.assign("a", "192.168.1.10")
	n.assign("b", "192.168.1.10")
	n.assign("c", "192.168.1.1")
	n.assign("d", "192.168.1.50")
	var d: Dictionary = JSON.parse_string(JSON.stringify(n.to_dict()))
	var m := CaptureNetwork.from_dict(d)
	assert_eq(m.to_dict(), n.to_dict())
	assert_eq(m.blocked, n.blocked)
	assert_false(m.has_exit())
	assert_true(m.is_blocked("b"))
	assert_false(m.is_blocked("d"))
	m.reassign("b", "192.168.1.60")
	assert_false(m.is_blocked("a"))
