extends GutTest
## The puzzle screen played from start to end, and the maps: every exit, door and person can be reached.

const MAPS: Array[String] = ["pueblo_bus", "ciudad_estrella", "gym1_interior"]


func before_each() -> void:
	GameState.new_game("Test")


func after_each() -> void:
	GameState.reset()


func _press(screen: PuzzleScreen, text: String) -> void:
	for b: Node in screen._actions.get_children():
		if (b as Button).text == text:
			assert_false((b as Button).disabled, text)
			(b as Button).pressed.emit()
			return
	fail_test("no action: " + text)


func _select(screen: PuzzleScreen, id: String) -> void:
	screen._selected = id
	screen._refresh()


func test_whole_puzzle_from_the_screen() -> void:
	var screen: PuzzleScreen = load("res://scenes/ui/puzzle_screen.tscn").instantiate()
	add_child_autofree(screen)
	watch_signals(screen)
	screen.open("gym1")
	# fault 1: loose cable
	_select(screen, "c1")
	_press(screen, "Conectar a R1")
	_press(screen, "Continuar")
	assert_true(GameState.has_tool("tool_cable_tester"))
	# fault 2: broken cable, found with the tester
	var broken: String = ""
	for c: Dictionary in screen._net.cables.values():
		if not c["box"] and not screen._net.is_healthy(c["id"]):
			broken = c["id"]
	_select(screen, broken)
	for end: String in ["a", "b"]:
		_press(screen, "Desconectar de " + PuzzleScreen.port_name(screen._net.cables[broken][end]))
	_press(screen, "Medir con el tester")
	assert_string_contains(screen._log.text, "NO")
	_select(screen, "s2")
	_press(screen, "Medir con el tester")
	_select(screen, broken)
	_press(screen, "Cambiar por %s (bueno)" % screen._net.cables["s2"]["name"])
	if not screen._solved:
		for end: String in ["a", "b"]:
			var c: Dictionary = screen._net.cables["s2"]
			if str(c[end]).is_empty():
				_press(screen, "Conectar a " + PuzzleScreen.port_name(c["last_" + end]))
	_press(screen, "Continuar")
	# fault 3: switch off and a cable in the wrong panel port
	_select(screen, "sw")
	_press(screen, "Encender")
	assert_false(screen._solved, "turning the switch on is not enough")
	_select(screen, "c6")
	_press(screen, "Desconectar de P4")
	_press(screen, "Conectar a P3")
	_press(screen, "Continuar")
	assert_true(GameState.gym_network_fixed("gym1"))
	assert_false(screen.visible)
	assert_signal_emit_count(screen, "fault_fixed", 3)
	assert_signal_emit_count(screen, "closed", 1)
	assert_eq(int(GameState.stats["diagnosis_physical"]["errors"]), 0)


func _open_map(id: String) -> WorldMap:
	var map: WorldMap = load("res://scenes/world/%s.tscn" % id).instantiate()
	add_child_autofree(map)
	return map


func _reachable(map: WorldMap, from: Vector2i) -> Dictionary:
	var seen: Dictionary = {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if not seen.has(c + d) and not map.is_blocked(c + d):
				seen[c + d] = true
				queue.append(c + d)
	return seen


func test_everything_on_the_maps_can_be_reached() -> void:
	for i: int in 3:
		GameState.complete_fault("gym1")
	for id: String in MAPS:
		var map: WorldMap = _open_map(id)
		var seen: Dictionary = _reachable(map, map.spawn_cell)
		assert_false(map._exits.is_empty(), id)
		for c: Vector2i in map._exits:
			assert_true(seen.has(c), "%s exit %s" % [id, c])
			assert_true(MAPS.has(map._exits[c][0]))
			var other: WorldMap = _open_map(map._exits[c][0])
			assert_false(other.is_blocked(map._exits[c][1]), "%s -> %s" % [id, map._exits[c]])
			assert_false(other._exits.has(map._exits[c][1]), "arriving must not send you back")
		for c: Vector2i in map._doors.keys():
			assert_true(seen.has(c + Vector2i.DOWN), "%s door %s" % [id, c])
		for c: Vector2i in map._npcs:
			assert_true([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(
				func(d: Vector2i) -> bool: return seen.has(c + d)), "%s npc %s" % [id, c])


func test_machine_room_opens_only_when_the_network_works() -> void:
	var map: Gym1Interior = _open_map("gym1_interior")
	var leader_side: Vector2i = Gym1Interior.MACHINE_DOOR + Vector2i.RIGHT
	assert_false(_reachable(map, map.spawn_cell).has(leader_side))
	for i: int in 3:
		GameState.complete_fault("gym1")
	map.refresh_door()
	assert_true(_reachable(map, map.spawn_cell).has(leader_side))
