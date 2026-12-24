extends GutTest
## Tree: core switch A with B and C below. pc1 and pc2 in VLAN 10, pc3 in VLAN 20, server in VLAN 10.

const P := SwitchedLan.Ping

var lan: SwitchedLan


func before_each() -> void:
	lan = SwitchedLan.new()
	for id: String in ["a", "b", "c"]:
		lan.add_switch(id, range(1, 9).map(func(n: int) -> String: return id + str(n)))
	lan.link("a1", "b8")
	lan.link("a2", "c8")
	lan.add_host("srv", "192.168.10.10", 24, "02:00:00:00:00:10", "a5")
	lan.add_host("pc1", "192.168.10.11", 24, "02:00:00:00:00:11", "b1")
	lan.add_host("pc2", "192.168.10.12", 24, "02:00:00:00:00:12", "c1")
	lan.add_host("pc3", "192.168.20.13", 24, "02:00:00:00:00:13", "c2")
	for p: String in ["a5", "b1", "c1"]:
		lan.port(p)["vlan"] = 10
	lan.port("c2")["vlan"] = 20


func test_same_vlan_talks_across_switches() -> void:
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.REPLY)
	assert_eq(lan.ping("pc1", "192.168.10.12"), P.REPLY)


func test_another_network_needs_a_gateway() -> void:
	assert_eq(lan.ping("pc1", "192.168.20.13"), P.OUTSIDE)


func test_wrong_vlan_has_link_but_no_answer() -> void:
	lan.port("c1")["vlan"] = 20
	assert_eq(lan.ping("pc2", "192.168.10.10"), P.UNREACHABLE)
	assert_eq(lan.ping("pc1", "192.168.10.12"), P.UNREACHABLE)
	lan.port("c1")["vlan"] = 10
	assert_eq(lan.ping("pc2", "192.168.10.10"), P.REPLY)


func test_vlan_separates_even_the_same_network() -> void:
	lan.add_host("pc4", "192.168.10.14", 24, "02:00:00:00:00:14", "b2")
	assert_eq(int(lan.port("b2")["vlan"]), 1, "default VLAN")
	assert_eq(lan.ping("pc4", "192.168.10.11"), P.UNREACHABLE)


func test_unplugged_host() -> void:
	lan.hosts["pc1"]["port"] = ""
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.NO_LINK)
	assert_eq(lan.ping("pc1", "127.0.0.1"), P.REPLY)
	assert_eq(lan.ping("srv", "192.168.10.11"), P.UNREACHABLE)


func test_port_security() -> void:
	lan.port("b1")["allowed_mac"] = "02:00:00:00:00:99"
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.UNREACHABLE)
	assert_false(lan.mac_table("b").any(func(r: Dictionary) -> bool: return r["port"] == "b1"), "not learned")
	lan.port("b1")["allowed_mac"] = "02:00:00:00:00:11"
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.REPLY)


func test_mac_table() -> void:
	assert_eq(lan.mac_table("a"), [
		{"mac": "02:00:00:00:00:11", "vlan": 10, "port": "a1"},
		{"mac": "02:00:00:00:00:12", "vlan": 10, "port": "a2"},
		{"mac": "02:00:00:00:00:13", "vlan": 20, "port": "a2"},
		{"mac": "02:00:00:00:00:10", "vlan": 10, "port": "a5"}] as Array[Dictionary])
	assert_eq(lan.mac_table("b")[0], {"mac": "02:00:00:00:00:11", "vlan": 10, "port": "b1"})
	assert_eq(lan.mac_table("b").size(), 4, "the others are behind the trunk")


func test_loop_floods_and_stp_fixes_it() -> void:
	lan.link("b7", "c7")
	assert_true(lan.has_loop())
	assert_eq(lan.stormed_switches().size(), 3)
	assert_false(lan.is_mac_table_stable("a"))
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.TIMEOUT)
	lan.stp = true
	assert_true(lan.stormed_switches().is_empty())
	assert_true(lan.is_mac_table_stable("a"))
	assert_eq(lan.blocked_links(), [["b7", "c7"]] as Array[Array], "the root keeps its two links")
	assert_eq(lan.ping("pc1", "192.168.10.12"), P.REPLY)


func test_unplugging_the_loop_also_stops_the_storm() -> void:
	lan.link("b7", "c7")
	lan.unlink("b7", "c7")
	assert_true(lan.stormed_switches().is_empty())
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.REPLY)


func test_with_stp_the_spare_link_takes_over() -> void:
	lan.link("b7", "c7")
	lan.stp = true
	lan.unlink("a1", "b8")
	assert_true(lan.blocked_links().is_empty())
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.REPLY)
	assert_eq(lan.mac_table("a")[0]["port"], "a2", "pc1 is now reached through C")


func test_without_a_spare_link_the_branch_is_isolated() -> void:
	lan.unlink("a1", "b8")
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.UNREACHABLE)
	assert_eq(lan.ping("pc2", "192.168.10.10"), P.REPLY)


func test_two_cables_between_the_same_switches_are_a_loop() -> void:
	lan.link("a3", "b6")
	assert_eq(lan.stormed_switches().size(), 3)


func test_storm_stays_in_its_own_network() -> void:
	lan.add_switch("z", ["z1", "z2"])
	lan.link("a3", "b6")
	assert_false(lan.stormed_switches().has("z"))


## Gym 2, fault 2: moving the server to the wrong VLAN is not a solution.
func test_moving_the_server_breaks_the_other_computer() -> void:
	lan.port("c1")["vlan"] = 20
	lan.port("a5")["vlan"] = 20
	assert_eq(lan.ping("pc2", "192.168.10.10"), P.REPLY)
	assert_eq(lan.ping("pc1", "192.168.10.10"), P.UNREACHABLE)
	assert_true(lan.same_segment("pc3", "srv"), "guests would share the VLAN of the server")
