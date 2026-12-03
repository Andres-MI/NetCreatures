extends GutTest

func _n(a: String, p: int) -> CaptureNetwork:
	return CaptureNetwork.create(a, p, IPv4.from_int(IPv4.parse(a) + 1))


func test_class_rule() -> void:
	var c := _n("192.168.1.0", 24)
	var b := _n("172.16.0.0", 16)
	var a := _n("10.0.0.0", 8)
	var req_c := {"kind": "class", "min_class": "C"}
	var req_b := {"kind": "class", "min_class": "B"}
	var req_a := {"kind": "class", "min_class": "A"}
	assert_true(CaptureRules.can_capture(req_c, c))
	assert_true(CaptureRules.can_capture(req_c, b))
	assert_true(CaptureRules.can_capture(req_c, a))
	assert_false(CaptureRules.can_capture(req_b, c))
	assert_true(CaptureRules.can_capture(req_b, b))
	assert_true(CaptureRules.can_capture(req_b, a))
	assert_false(CaptureRules.can_capture(req_a, c))
	assert_false(CaptureRules.can_capture(req_a, b))
	assert_true(CaptureRules.can_capture(req_a, a))


func test_class_bad_data() -> void:
	assert_false(CaptureRules.can_capture({"kind": "class", "min_class": "Z"}, _n("192.168.1.0", 24)))
	assert_false(CaptureRules.can_capture({"kind": "class", "min_class": "C"}, _n("8.8.8.0", 24)))


func test_subnet_rule() -> void:
	var req := {"kind": "subnet", "network": "192.168.10.64", "prefix": 26}
	assert_true(CaptureRules.can_capture(req, _n("192.168.10.64", 26)))
	assert_false(CaptureRules.can_capture(req, _n("192.168.10.0", 26)))
	assert_false(CaptureRules.can_capture(req, _n("192.168.10.64", 27)))
	assert_false(CaptureRules.can_capture(req, _n("192.168.10.0", 24)))


func test_min_hosts_rule() -> void:
	var req := {"kind": "min_hosts", "min_hosts": 50}
	assert_true(CaptureRules.can_capture(req, _n("192.168.10.0", 26)))  # 62
	assert_false(CaptureRules.can_capture(req, _n("192.168.10.0", 27)))  # 30
	assert_true(CaptureRules.can_capture(req, _n("10.0.0.0", 8)))
	assert_true(CaptureRules.can_capture({"kind": "min_hosts", "min_hosts": 62}, _n("192.168.10.0", 26)))
	assert_false(CaptureRules.can_capture({"kind": "min_hosts", "min_hosts": 63}, _n("192.168.10.0", 26)))


func test_unknown_kind() -> void:
	assert_false(CaptureRules.can_capture({"kind": "x"}, _n("192.168.1.0", 24)))
	assert_false(CaptureRules.can_capture({}, _n("192.168.1.0", 24)))
