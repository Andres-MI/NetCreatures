extends GutTest

func test_parse_valid() -> void:
	assert_eq(IPv4.parse("0.0.0.0"), 0)
	assert_eq(IPv4.parse("192.168.1.1"), 0xC0A80101)
	assert_eq(IPv4.parse("255.255.255.255"), 0xFFFFFFFF)
	assert_eq(IPv4.parse("10.0.0.0"), 0x0A000000)


func test_parse_invalid() -> void:
	for s: String in ["192.168.1.256", "192.168.1", "192.168.1.1.1", "+1.2.3.4", " 1.2.3.4",
			"1.2.3.4 ", "01.2.3.4", "1.2.3.04", "00.0.0.0", "1.2.3.", ".1.2.3", "1..2.3",
			"-1.2.3.4", "a.b.c.d", "1.2.3.4a", "1.2.3.1000", "", "...", "1,2,3,4", "١.2.3.4",
			"0x1.2.3.4", "1.2.3.4\n"]:
		assert_eq(IPv4.parse(s), -1, "debe rechazar '%s'" % s)
	assert_eq(IPv4.parse(null), -1)
	assert_eq(IPv4.parse(5), -1)


func test_int_roundtrip() -> void:
	for s: String in ["0.0.0.0", "1.2.3.4", "172.16.0.255", "255.255.255.255"]:
		assert_eq(IPv4.from_int(IPv4.to_int(s)), s)


func test_prefix_mask() -> void:
	assert_eq(IPv4.prefix_to_mask(24), "255.255.255.0")
	assert_eq(IPv4.prefix_to_mask(16), "255.255.0.0")
	assert_eq(IPv4.prefix_to_mask(8), "255.0.0.0")
	assert_eq(IPv4.prefix_to_mask(26), "255.255.255.192")
	assert_eq(IPv4.prefix_to_mask(30), "255.255.255.252")
	assert_eq(IPv4.prefix_to_mask(0), "0.0.0.0")
	assert_eq(IPv4.prefix_to_mask(32), "255.255.255.255")
	assert_eq(IPv4.prefix_to_mask(33), "")
	assert_eq(IPv4.prefix_to_mask(-1), "")
	for p: int in range(0, 33):
		assert_eq(IPv4.mask_to_prefix(IPv4.prefix_to_mask(p)), p)


func test_valid_mask() -> void:
	assert_true(IPv4.is_valid_mask("255.255.255.0"))
	assert_true(IPv4.is_valid_mask("255.255.255.224"))
	assert_true(IPv4.is_valid_mask("0.0.0.0"))
	assert_false(IPv4.is_valid_mask("255.0.255.0"))
	assert_false(IPv4.is_valid_mask("255.255.255.250"))
	assert_false(IPv4.is_valid_mask("0.255.255.255"))
	assert_false(IPv4.is_valid_mask("255.255.255"))
	assert_false(IPv4.is_valid_mask("255.255.255.256"))
	assert_eq(IPv4.mask_to_prefix("255.255.255.250"), -1)


func test_network_broadcast_hosts() -> void:
	var cases: Array = [
		["192.168.1.77", 24, "192.168.1.0", "192.168.1.255", 254],
		["172.16.5.9", 16, "172.16.0.0", "172.16.255.255", 65534],
		["10.9.9.9", 8, "10.0.0.0", "10.255.255.255", 16777214],
		["192.168.10.100", 26, "192.168.10.64", "192.168.10.127", 62],
		["192.168.1.5", 30, "192.168.1.4", "192.168.1.7", 2],
	]
	for c: Array in cases:
		var ip: int = IPv4.parse(c[0])
		assert_eq(IPv4.from_int(IPv4.network_address(ip, c[1])), c[2])
		assert_eq(IPv4.from_int(IPv4.broadcast_address(ip, c[1])), c[3])
		assert_eq(IPv4.host_count(c[1]), c[4])
		assert_eq(IPv4.from_int(IPv4.first_host(ip, c[1])), IPv4.from_int(IPv4.network_address(ip, c[1]) + 1))


func test_example_26() -> void:
	var ip: int = IPv4.parse("192.168.10.64")
	assert_eq(IPv4.from_int(IPv4.first_host(ip, 26)), "192.168.10.65")
	assert_eq(IPv4.from_int(IPv4.last_host(ip, 26)), "192.168.10.126")
	assert_eq(IPv4.from_int(IPv4.broadcast_address(ip, 26)), "192.168.10.127")


func test_no_hosts_for_31_32() -> void:
	assert_eq(IPv4.host_count(31), 0)
	assert_eq(IPv4.host_count(32), 0)
	assert_eq(IPv4.first_host(IPv4.parse("1.1.1.1"), 31), -1)
	assert_eq(IPv4.last_host(IPv4.parse("1.1.1.1"), 32), -1)


func test_contains() -> void:
	var net: int = IPv4.parse("192.168.10.64")
	assert_true(IPv4.contains(net, 26, IPv4.parse("192.168.10.100")))
	assert_true(IPv4.contains(net, 26, IPv4.parse("192.168.10.64")))
	assert_true(IPv4.contains(net, 26, IPv4.parse("192.168.10.127")))
	assert_false(IPv4.contains(net, 26, IPv4.parse("192.168.10.128")))
	assert_false(IPv4.contains(net, 26, IPv4.parse("192.168.10.63")))
	assert_false(IPv4.contains(net, 33, net))


func test_special_ranges() -> void:
	assert_true(IPv4.is_private_rfc1918(IPv4.parse("10.200.1.1")))
	assert_true(IPv4.is_private_rfc1918(IPv4.parse("172.16.0.1")))
	assert_true(IPv4.is_private_rfc1918(IPv4.parse("172.31.255.254")))
	assert_false(IPv4.is_private_rfc1918(IPv4.parse("172.32.0.1")))
	assert_false(IPv4.is_private_rfc1918(IPv4.parse("172.15.0.1")))
	assert_true(IPv4.is_private_rfc1918(IPv4.parse("192.168.0.1")))
	assert_false(IPv4.is_private_rfc1918(IPv4.parse("192.169.0.1")))
	assert_false(IPv4.is_private_rfc1918(IPv4.parse("169.254.1.1")))
	assert_true(IPv4.is_loopback(IPv4.parse("127.0.0.1")))
	assert_true(IPv4.is_loopback(IPv4.parse("127.255.0.9")))
	assert_false(IPv4.is_loopback(IPv4.parse("128.0.0.1")))
	assert_true(IPv4.is_apipa(IPv4.parse("169.254.10.3")))
	assert_false(IPv4.is_apipa(IPv4.parse("169.255.0.1")))
