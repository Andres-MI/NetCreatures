class_name BattleAI
extends RefCounted
## Picks the rival's move: usually the best expected damage, sometimes any usable move.


static func choose(engine: BattleEngine, side: int, best_move_chance: float, rng: RandomNumberGenerator) -> String:
	var options: Array[String] = engine.battlers[side].usable_moves()
	if options.is_empty():
		return BattleEngine.PASS
	if rng.randf() >= best_move_chance:
		return options[rng.randi() % options.size()]
	var best: String = options[0]
	for id: String in options:
		if engine.expected_damage(side, id) > engine.expected_damage(side, best):
			best = id
	return best
