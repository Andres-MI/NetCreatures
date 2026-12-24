extends GutTest
## Battle engine with the real data files.

const P: int = BattleEngine.Side.PLAYER
const F: int = BattleEngine.Side.FOE


func _battler(types: Array, spd: int, moves: Array, level: int = 5) -> Battler:
	return Battler.create({"id": "t", "name": "T", "types": types, "learnset": [],
		"base_stats": {"hp": 200, "atk": 50, "def": 50, "spd": spd}}, level, DataLoader.moves, DataLoader.balance, moves)


func _engine(a: Battler, b: Battler, conditions: Array = [], rng_seed: int = 1) -> BattleEngine:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return BattleEngine.new(a, b, DataLoader.moves, DataLoader.effectiveness, DataLoader.balance, rng, conditions)


func _keys(events: Array[Dictionary]) -> Array:
	return events.map(func(e: Dictionary) -> String: return e["key"])


func _damage_to(events: Array[Dictionary], side: int) -> int:
	for e: Dictionary in events:
		if e["key"] == "hit" and e["side"] == side:
			return int(e["value"])
	return 0


func _hit_rate(move: String, conditions: Array = [], foe_evasion: int = 0) -> float:
	var hits: int = 0
	for i: int in 2000:
		var foe: Battler = _battler(["network"], 10, ["vlan"])
		foe.stages["evasion"] = foe_evasion
		if _keys(_engine(_battler(["network"], 50, [move]), foe, conditions, i * 7919).take_turn(move, "")).has("hit"):
			hits += 1
	return hits / 2000.0


# ---------- formulas ----------

func test_stats_and_damage_formula() -> void:
	var b: Dictionary = DataLoader.balance
	assert_eq(BattleMath.stats_at({"hp": 45, "atk": 50}, 5, b), {"hp": 19, "atk": 10})
	# floor((4 * 50 * 1) / 50 + 2) = 6; x1.5 = 9; x2 = 12; x0.5 = 3
	assert_eq(BattleMath.damage(5, 50, 10, 10, 1.0, b), 6)
	assert_eq(BattleMath.damage(5, 50, 10, 10, 1.5, b), 9)
	assert_eq(BattleMath.damage(5, 50, 10, 10, 0.5, b), 3)
	assert_eq(BattleMath.damage(1, 1, 1, 200, 0.1, b), 1, "minimum 1")
	assert_eq(BattleMath.stage_multiplier(2, b), 2.0)
	assert_eq(BattleMath.stage_multiplier(-2, b), 0.5)


func test_battle_hp_matches_saved_hp() -> void:
	for id: String in DataLoader.creatures:
		for level: int in [1, 5, 20]:
			var made: Dictionary = GameState._make_creature("c_1", id, level, "home")
			assert_eq(Battler.create(DataLoader.get_creature(id), level, DataLoader.moves, DataLoader.balance).max_hp, int(made["hp"]))


func test_types_and_stab() -> void:
	for def_t: String in ["physical", "datalink", "network", "transport"]:
		var e: BattleEngine = _engine(_battler(["application"], 50, ["utp"]), _battler([def_t], 10, ["vlan"]))
		var expected: float = 6 * DataLoader.get_effectiveness("physical", def_t)
		assert_eq(_damage_to(e.take_turn("utp", ""), F), int(expected), def_t)
	var stab: BattleEngine = _engine(_battler(["network"], 50, ["ipv4"]), _battler(["network"], 10, ["vlan"]))
	assert_eq(_damage_to(stab.take_turn("ipv4", ""), F), 9)


# ---------- turn order ----------

func test_faster_goes_first_and_vlan_has_priority() -> void:
	var e: BattleEngine = _engine(_battler(["network"], 10, ["ipv4"]), _battler(["network"], 90, ["ipv4", "vlan"]))
	assert_eq(int(e.take_turn("ipv4", "ipv4")[0]["side"]), F)
	var v: BattleEngine = _engine(_battler(["network"], 10, ["vlan"]), _battler(["network"], 90, ["ipv4"]))
	assert_eq(int(v.take_turn("vlan", "ipv4")[0]["side"]), P)


func test_dns_makes_next_two_moves_go_first() -> void:
	var e: BattleEngine = _engine(_battler(["network"], 10, ["dns", "ipv4"]), _battler(["network"], 90, ["arp"]))
	assert_eq(int(e.take_turn("dns", "arp")[0]["side"]), F, "DNS itself has no priority")
	var firsts: Array = []
	for i: int in 3:
		firsts.append(int(e.take_turn("ipv4", "arp")[0]["side"]))
	assert_eq(firsts, [P, P, F])


func test_vlan_shield_is_up_before_a_dns_boosted_attack() -> void:
	var foe: Battler = _battler(["network"], 90, ["ipv4"])
	foe.boosted_moves = 2
	var e: BattleEngine = _engine(_battler(["network"], 10, ["vlan"]), foe)
	assert_eq(_damage_to(e.take_turn("vlan", "ipv4"), P), 4)


# ---------- protocols ----------

func test_tcp_opens_connection_then_hits() -> void:
	var e: BattleEngine = _engine(_battler(["network"], 50, ["tcp"]), _battler(["network"], 10, ["vlan"]))
	var first: Array[Dictionary] = e.take_turn("tcp", "")
	assert_true(_keys(first).has("charge"))
	assert_eq(_damage_to(first, F), 0)
	assert_eq(e.forced_move(P), "tcp")
	var second: Array[Dictionary] = e.take_turn("", "")
	assert_true(_keys(second).has("release"))
	assert_gt(_damage_to(second, F), 0)
	assert_eq(e.forced_move(P), "")
	assert_eq(int(e.battlers[P].slot("tcp")["uses"]), 9, "one use for both turns")


func test_tcp_never_misses_even_with_evasion() -> void:
	for i: int in 200:
		var foe: Battler = _battler(["network"], 10, ["vlan"])
		foe.stages["evasion"] = 6
		var e: BattleEngine = _engine(_battler(["network"], 50, ["tcp"]), foe, [], i)
		e.take_turn("tcp", "")
		assert_gt(_damage_to(e.take_turn("", ""), F), 0)


func test_tcp_is_cancelled_when_user_goes_down() -> void:
	var user: Battler = _battler(["network"], 90, ["tcp"])
	user.hp = 1
	var e: BattleEngine = _engine(user, _battler(["network"], 10, ["ipv4"]))
	e.take_turn("tcp", "ipv4")
	assert_eq(e.result, BattleEngine.Result.LOSE)
	assert_eq(e.take_turn("", ""), [] as Array[Dictionary])


func test_udp_hits_about_70_percent() -> void:
	assert_almost_eq(_hit_rate("udp"), 0.70, 0.04)


func test_arp_lowers_evasion_and_helps_udp() -> void:
	var e: BattleEngine = _engine(_battler(["network"], 50, ["arp"]), _battler(["network"], 10, ["vlan"]))
	e.take_turn("arp", "")
	assert_eq(e.battlers[F].stages["evasion"], -1)
	assert_eq(_hit_rate("udp", [], -1), 1.0)


func test_icmp_reveals_type_and_hp() -> void:
	var e: BattleEngine = _engine(_battler(["network"], 50, ["icmp"]), _battler(["datalink"], 10, ["vlan"]))
	assert_true(e.battlers[F].revealed.is_empty())
	assert_eq(_keys(e.take_turn("icmp", "")), ["use", "reveal_type", "reveal_hp", "pass"])
	assert_eq(e.battlers[F].revealed, {"type": true, "hp": true})


func test_vlan_halves_damage_for_one_turn() -> void:
	var e: BattleEngine = _engine(_battler(["network"], 50, ["ipv4"]), _battler(["network"], 10, ["vlan"]))
	assert_eq(_damage_to(e.take_turn("ipv4", "vlan"), F), 4)
	assert_eq(_damage_to(e.take_turn("ipv4", ""), F), 9)


func test_interference_only_affects_unshielded_media() -> void:
	assert_eq(_hit_rate("utp"), 1.0)
	assert_almost_eq(_hit_rate("utp", ["interference"]), 0.75, 0.04)
	assert_almost_eq(_hit_rate("wifi", ["interference"]), 0.60, 0.04)
	assert_eq(_hit_rate("ethernet", ["interference"]), 1.0)


# ---------- end of battle, AI, data ----------

func test_win_stops_the_turn() -> void:
	var foe: Battler = _battler(["network"], 10, ["ipv4"])
	foe.hp = 1
	var e: BattleEngine = _engine(_battler(["network"], 50, ["ipv4"]), foe)
	assert_eq(_keys(e.take_turn("ipv4", "ipv4")).back(), "down")
	assert_eq(e.result, BattleEngine.Result.WIN)
	assert_eq(e.battlers[P].hp, e.battlers[P].max_hp)


func test_no_uses_left_on_both_sides_is_a_draw() -> void:
	var a: Battler = _battler(["network"], 50, ["ipv4"])
	var b: Battler = _battler(["network"], 10, ["ipv4"])
	a.moves[0]["uses"] = 0
	b.moves[0]["uses"] = 0
	var e: BattleEngine = _engine(a, b)
	e.take_turn("ipv4", "ipv4")
	assert_eq(e.result, BattleEngine.Result.DRAW)


func test_ai_prefers_best_expected_damage() -> void:
	var e: BattleEngine = _engine(_battler(["network"], 50, ["ipv4"]), _battler(["network"], 10, ["icmp", "utp", "ipv4"]))
	var rng := RandomNumberGenerator.new()
	assert_eq(BattleAI.choose(e, F, 1.0, rng), "ipv4")
	e.battlers[F].slot("ipv4")["uses"] = 0
	assert_eq(BattleAI.choose(e, F, 1.0, rng), "utp")


func test_every_move_is_supported_and_every_pairing_ends() -> void:
	for id: String in DataLoader.moves:
		for ef: Dictionary in DataLoader.moves[id]["effects"]:
			assert_true(BattleEngine.SUPPORTED.has(ef["kind"]), id)
			if ef["kind"] == "reveal":
				assert_true(["type", "hp"].has(ef["params"]["what"]), id)
		assert_ne(BattleScreen.card_text(DataLoader.moves[id]), "")
	for a: String in DataLoader.creatures:
		for b: String in DataLoader.creatures:
			for i: int in 10:
				var rng := RandomNumberGenerator.new()
				rng.seed = i
				var pair: Array[Battler] = []
				for id: String in [a, b]:
					pair.append(Battler.create(DataLoader.get_creature(id), 5, DataLoader.moves, DataLoader.balance))
				var e := BattleEngine.new(pair[0], pair[1], DataLoader.moves, DataLoader.effectiveness, DataLoader.balance, rng)
				var turns: int = 0
				while e.result == BattleEngine.Result.ONGOING and turns < 300:
					turns += 1
					for ev: Dictionary in e.take_turn(BattleAI.choose(e, P, 0.5, rng), BattleAI.choose(e, F, 0.75, rng)):
						assert_false(BattleScreen.event_text(ev, e.battlers).contains("{"), str(ev))
				assert_ne(e.result, BattleEngine.Result.ONGOING, "%s vs %s" % [a, b])


func test_battle_screen_opens_with_saved_creatures_and_plays_to_the_end() -> void:
	GameState.new_game("Test")
	for i: int in 2:
		GameState.start_encounter("routron", 5)
		assert_eq(GameState.attempt_capture("routron", 5, "192.168.1.%d" % (10 + i))["result"], "OK")
	var before: Dictionary = GameState.creatures.duplicate(true)
	var screen: BattleScreen = load("res://scenes/ui/battle_screen.tscn").instantiate()
	add_child_autofree(screen)
	screen.open_practice(GameState.team[0], GameState.team[1])
	assert_eq(screen._engine.battlers[0].species, "routron")
	assert_eq(screen._engine.battlers[0].moves.size(), 4)
	screen._next_event()
	screen._choose("icmp")
	while not screen._message.text.begins_with("El ping"):
		assert_string_contains(screen._names[1].text, "¿tipo?")
		screen._next_event()
	assert_string_contains(screen._names[1].text, "Red")
	for i: int in 2000:
		if screen._hint.visible:
			screen._next_event()
		elif screen._moves_box.visible:
			screen._choose(screen._engine.battlers[0].usable_moves()[0])
		else:
			break
	assert_true(screen._end_box.visible)
	assert_eq(GameState.creatures, before, "practice never changes the saved creatures")
	GameState.reset()


func _wild_battle(foe_level: int, player_level: int) -> BattleScreen:
	GameState.new_game("Test")
	GameState.start_encounter("framix", player_level)
	GameState.attempt_capture("framix", player_level, "192.168.1.10")
	var screen: BattleScreen = load("res://scenes/ui/battle_screen.tscn").instantiate()
	add_child_autofree(screen)
	screen._rng.seed = 7
	screen.open_wild(GameState.team[0], "cablorm", foe_level, [])
	return screen


func _finish(screen: BattleScreen) -> void:
	for i: int in 2000:
		if screen._hint.visible:
			screen._next_event()
		elif screen._moves_box.visible:
			screen._choose("ethernet")
		else:
			return


func test_wild_win_keeps_damage_and_gives_xp_once() -> void:
	var screen: BattleScreen = _wild_battle(2, 10)
	var uid: String = GameState.team[0]
	assert_true(GameState.is_encounter_active(), "no autosave in the middle of a battle")
	_finish(screen)
	assert_eq(screen._engine.result, BattleEngine.Result.WIN)
	screen._close()
	assert_eq(int(GameState.creatures[uid]["xp"]), 20)
	assert_eq(int(GameState.creatures[uid]["hp"]), screen._engine.battlers[0].hp)
	assert_lt(int(GameState.creatures[uid]["moves"][0]["uses"]), 25)
	assert_false(GameState.is_encounter_active())
	GameState.reset()


func test_wild_loss_gives_no_xp_and_heal_all_restores() -> void:
	var screen: BattleScreen = _wild_battle(60, 2)
	var uid: String = GameState.team[0]
	_finish(screen)
	assert_eq(screen._engine.result, BattleEngine.Result.LOSE)
	screen._close()
	assert_eq(int(GameState.creatures[uid]["xp"]), 0)
	assert_eq(GameState.available_fighters(), [] as Array[String])
	GameState.heal_all()
	assert_eq(int(GameState.creatures[uid]["hp"]), GameState.max_hp(uid))
	assert_eq(int(GameState.creatures[uid]["moves"][0]["uses"]), 25)
	assert_eq(GameState.available_fighters(), [uid] as Array[String])
	GameState.reset()


func test_level_up_raises_hp_and_learns_the_move() -> void:
	_wild_battle(2, 2)._close()
	var uid: String = GameState.team[0]
	var hp: int = GameState.max_hp(uid)
	var events: Array[Dictionary] = GameState._gain_xp(uid, GameState.xp_to_next(2) + 5)
	assert_eq(_keys(events), ["xp", "level_up", "learn"])
	assert_eq(events[2]["move"], "ARP")
	assert_eq(int(GameState.creatures[uid]["level"]), 3)
	assert_eq(int(GameState.creatures[uid]["xp"]), 5)
	assert_eq(int(GameState.creatures[uid]["hp"]), GameState.max_hp(uid))
	assert_gt(GameState.max_hp(uid), hp)
	GameState.reset()


func test_encounter_menu_only_offers_creatures_that_can_fight() -> void:
	_wild_battle(2, 2)._close()
	var menu: EncounterMenu = load("res://scenes/ui/encounter_menu.tscn").instantiate()
	add_child_autofree(menu)
	menu.open("cablorm", 3)
	assert_true(menu._fighters.get_child(0) is Button)
	GameState.creatures[GameState.team[0]]["hp"] = 0
	menu.open("cablorm", 3)
	assert_true(menu._fighters.get_child(0) is Label)
	GameState.reset()


# ---------- gym ----------

func _gym_battle(species: Array, level: int) -> BattleScreen:
	GameState.new_game("Test")
	for i: int in species.size():
		GameState.start_encounter(species[i], level)
		GameState.attempt_capture(species[i], level, "192.168.1.%d" % (10 + i))
	var screen: BattleScreen = load("res://scenes/ui/battle_screen.tscn").instantiate()
	add_child_autofree(screen)
	screen._rng.seed = 5
	screen.open_gym(DataLoader.gyms["gym1"])
	return screen


## Plays with the best move each turn; returns the messages shown.
func _play_gym(screen: BattleScreen) -> Array[String]:
	var seen: Array[String] = []
	for i: int in 4000:
		if screen._fighters_box.visible:
			(screen._fighters_box.get_child(0) as Button).pressed.emit()
		elif screen._hint.visible:
			seen.append(screen._message.text)
			screen._next_event()
		elif screen._moves_box.visible:
			screen._choose(BattleAI.choose(screen._engine, P, 1.0, screen._rng))
		else:
			break
	return seen


func test_gym_win_goes_through_both_rivals() -> void:
	var screen: BattleScreen = _gym_battle(["routron", "framix"], 20)
	assert_eq(screen._fighters_box.get_child_count(), 2, "the student picks who goes first")
	var seen: Array[String] = _play_gym(screen)
	assert_eq(screen._engine.result, BattleEngine.Result.WIN)
	assert_true(seen.has("Entra Coilith rival."), str(seen))
	assert_eq(screen._message.text, DataLoader.battle_text["text"]["win_gym"])
	assert_eq(int(GameState.creatures[GameState.team[0]]["xp"]), 140, "10 x (6 + 8)")
	GameState.reset()


func test_gym_loss_only_when_the_whole_team_is_down() -> void:
	var screen: BattleScreen = _gym_battle(["cablorm", "cablorm"], 1)
	_play_gym(screen)
	assert_eq(screen._engine.result, BattleEngine.Result.LOSE)
	assert_true(GameState.available_fighters().is_empty())
	GameState.reset()


func test_leaving_before_choosing_is_safe() -> void:
	var screen: BattleScreen = _gym_battle(["cablorm"], 5)
	watch_signals(screen)
	screen._close()
	assert_signal_emitted_with_parameters(screen, "closed", [BattleEngine.Result.ONGOING])
	assert_false(GameState.is_encounter_active())
	GameState.reset()


func test_level_up_between_rivals_keeps_the_new_level() -> void:
	var screen: BattleScreen = _gym_battle(["routron"], 9)
	GameState.creatures[GameState.team[0]]["xp"] = GameState.xp_to_next(9) - 1
	screen._rng.seed = 3
	(screen._fighters_box.get_child(0) as Button).pressed.emit()
	screen._engine.battlers[F].hp = 1
	while screen._engine.battlers[F].species != "coilith" and not screen._end_box.visible:
		if screen._hint.visible:
			screen._next_event()
		else:
			screen._choose("ipv4")
	assert_eq(screen._engine.battlers[P].level, 10)
	screen._close()
	assert_eq(int(GameState.creatures[GameState.team[0]]["level"]), 10)
	GameState.reset()


func test_shielded_cables_ignore_interference() -> void:
	for id: String in ["ftp_cable", "stp_cable"]:
		assert_eq(_hit_rate(id, ["interference"]), 1.0, id)
