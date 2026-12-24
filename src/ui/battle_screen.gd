class_name BattleScreen
extends CanvasLayer
## Shows a 1 vs 1 battle. All rules live in BattleEngine; this plays its events.

signal closed(result: int)  # BattleEngine.Result; ONGOING = the player left

enum Mode { PRACTICE, WILD, GYM }

const SPRITE_PX: int = 256  # 64 px sprite x4
const ROLE_NAMES: Dictionary = {"attack": "Ataque", "status": "Estado", "defense": "Defensa", "info": "Info"}

var _engine: BattleEngine
var _rng := RandomNumberGenerator.new()
var _uids: Array[String] = ["", ""]
var _mode: Mode = Mode.PRACTICE  # WILD and GYM are real: HP, uses and XP are kept
var _next_foes: Array[Battler] = []
var _fighters_box: GridContainer
var _settled: bool = false
var _again: Button
var _back: Button
var _leave: Button
var _queue: Array[Dictionary] = []
var _known: Dictionary = {}  # what the events shown so far have revealed about the rival
var _sprites: Array[TextureRect] = []
var _names: Array[Label] = []
var _hp_bars: Array[ProgressBar] = []
var _hp_labels: Array[Label] = []
var _message: Label
var _hint: Label
var _moves_box: GridContainer
var _end_box: HBoxContainer
var _card: Label


func _ready() -> void:
	layer = 24
	_rng.randomize()
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.13, 0.2)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_add_platform(Vector2(640, 262))
	_add_platform(Vector2(90, 432))
	_add_side(Vector2(110, 180), Vector2(60, 40))      # player: bottom left, panel top left is the rival's
	_add_side(Vector2(660, 10), Vector2(60, 40))
	_names[0].get_parent().get_parent().position = Vector2(440, 330)
	# bottom: messages and moves on the left, move card on the right
	var left: PanelContainer = UiUtil.make_panel()
	left.position = Vector2(20, 460)
	left.size = Vector2(660, 244)
	add_child(left)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	left.add_child(v)
	_message = UiUtil.make_label("", 20)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(0, 58)
	v.add_child(_message)
	_moves_box = GridContainer.new()
	_moves_box.columns = 2
	_moves_box.add_theme_constant_override("h_separation", 10)
	_moves_box.add_theme_constant_override("v_separation", 8)
	v.add_child(_moves_box)
	_fighters_box = GridContainer.new()
	_fighters_box.columns = 2
	_fighters_box.add_theme_constant_override("h_separation", 10)
	_fighters_box.add_theme_constant_override("v_separation", 8)
	v.add_child(_fighters_box)
	_end_box = HBoxContainer.new()
	_end_box.add_theme_constant_override("separation", 12)
	v.add_child(_end_box)
	_again = UiUtil.make_button("Repetir", 18)
	_again.pressed.connect(func() -> void: open_practice(_uids[0], _uids[1]))
	_end_box.add_child(_again)
	_back = UiUtil.make_button("", 18)
	_back.pressed.connect(_close)
	_end_box.add_child(_back)
	_hint = UiUtil.make_label("Espacio / clic para continuar", 14, Color(0.7, 0.75, 0.85))
	v.add_child(_hint)
	var right: PanelContainer = UiUtil.make_panel(Color(0.07, 0.09, 0.15, 0.97))
	right.position = Vector2(700, 350)
	right.size = Vector2(560, 354)
	add_child(right)
	_card = UiUtil.make_label("", 16)
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.custom_minimum_size = Vector2(530, 0)
	_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(_card)
	_leave = UiUtil.make_button("Abandonar", 15)
	_leave.position = Vector2(1150, 16)
	_leave.pressed.connect(_close)
	add_child(_leave)
	visible = false


func _add_platform(pos: Vector2) -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.22, 0.32)
	sb.set_corner_radius_all(24)
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.size = Vector2(300, 26)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)


func _add_side(sprite_pos: Vector2, panel_pos: Vector2) -> void:
	var t := TextureRect.new()
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = sprite_pos
	t.size = Vector2(SPRITE_PX, SPRITE_PX)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	_sprites.append(t)
	var panel: PanelContainer = UiUtil.make_panel()
	panel.position = panel_pos
	panel.custom_minimum_size = Vector2(240, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var n: Label = UiUtil.make_label("", 17)
	v.add_child(n)
	_names.append(n)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.8, 0.4)
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	v.add_child(bar)
	_hp_bars.append(bar)
	var h: Label = UiUtil.make_label("", 15, Color(0.8, 0.85, 0.95))
	v.add_child(h)
	_hp_labels.append(h)


## localhost: two of your own creatures at full HP, nothing is saved.
func open_practice(player_uid: String, foe_uid: String) -> void:
	_uids = [player_uid, foe_uid]
	_mode = Mode.PRACTICE
	_open(_own_battler(player_uid), _own_battler(foe_uid), [])


func open_wild(player_uid: String, species_id: String, level: int, conditions: Array) -> void:
	_uids = [player_uid, ""]
	_mode = Mode.WILD
	GameState.start_encounter(species_id, level)
	_open(_saved_battler(player_uid), Battler.create(DataLoader.get_creature(species_id), level, DataLoader.moves, DataLoader.balance), conditions)


## Team battle: when a creature goes down the next one enters. No switching otherwise.
func open_gym(gym: Dictionary) -> void:
	_mode = Mode.GYM
	GameState.start_encounter()
	var foes: Array[Battler] = []
	for m: Dictionary in gym["leader"]["team"]:
		var foe: Battler = Battler.create(DataLoader.get_creature(m["species"]), int(m["level"]), DataLoader.moves, DataLoader.balance)
		foe.display_name += " rival"
		foes.append(foe)
	_next_foes = foes
	_engine = null
	_settled = true
	for side: int in 2:
		_sprites[side].texture = null
		_names[side].get_parent().get_parent().visible = false
	_card.text = gym["environment"]["description_es"] if gym.has("environment") else ""
	_leave.text = "Abandonar"
	_leave.visible = true
	_moves_box.visible = false
	_end_box.visible = false
	_hint.visible = false
	visible = true
	_ask_fighter("¿Quién sale primero contra %s?" % gym["leader"]["name"], func(uid: String) -> void:
		_uids = [uid, ""]
		_open(_saved_battler(uid), _next_foes.pop_front(), gym.get("environment", {}).get("conditions", [])))


func _ask_fighter(question: String, on_pick: Callable) -> void:
	_message.text = question
	for c: Node in _fighters_box.get_children():
		_fighters_box.remove_child(c)
		c.queue_free()
	for uid: String in GameState.available_fighters():
		var c: Dictionary = GameState.creatures[uid]
		var b: Button = UiUtil.make_button("%s nv.%d   Vida %d/%d" % [UiUtil.species_name(c["species"]), int(c["level"]), int(c["hp"]), GameState.max_hp(uid)], 15)
		b.custom_minimum_size = Vector2(312, 38)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			_fighters_box.visible = false
			on_pick.call(uid))
		_fighters_box.add_child(b)
	_fighters_box.visible = true


## A creature of the player with the HP and uses it has right now.
func _saved_battler(uid: String) -> Battler:
	var b: Battler = _own_battler(uid)
	b.set_condition(int(GameState.creatures[uid]["hp"]), GameState.creatures[uid]["moves"])
	return b


func _own_battler(uid: String) -> Battler:
	var c: Dictionary = GameState.creatures[uid]
	var move_ids: Array = c["moves"].map(func(m: Dictionary) -> String: return m["id"])
	return Battler.create(DataLoader.get_creature(c["species"]), int(c["level"]), DataLoader.moves, DataLoader.balance, move_ids)


func _open(mine: Battler, foe: Battler, conditions: Array) -> void:
	_known = {}
	_settled = false
	_fighters_box.visible = false
	_again.visible = _mode == Mode.PRACTICE
	_back.text = "Volver a la base" if _mode == Mode.PRACTICE else "Continuar"
	_leave.text = "Huir" if _mode == Mode.WILD else "Abandonar"
	_leave.visible = true
	var sides: Array[Battler] = [mine, foe]
	if _mode == Mode.WILD:
		sides[1].display_name += " salvaje"
	elif _mode == Mode.PRACTICE and sides[0].display_name == sides[1].display_name:
		sides[1].display_name += " rival"
	_engine = BattleEngine.new(sides[0], sides[1], DataLoader.moves, DataLoader.effectiveness, DataLoader.balance, _rng, conditions)
	_show_side(0)
	_show_side(1)
	_card.text = ""
	visible = true
	_play([{"key": "start" + _suffix(), "side": 0, "hp": [sides[0].hp, sides[1].hp]}])


func _suffix() -> String:
	return {Mode.PRACTICE: "", Mode.WILD: "_wild", Mode.GYM: "_gym"}[_mode]


func _show_side(side: int) -> void:
	var b: Battler = _engine.battlers[side]
	_names[side].get_parent().get_parent().visible = true
	_sprites[side].texture = UiUtil.species_texture(b.species, "back" if side == 0 else "front")
	_sprites[side].modulate = Color.WHITE
	_hp_bars[side].max_value = b.max_hp
	_hp_bars[side].value = b.hp
	_refresh_info(side, b.hp)


## Gym battles: puts the next creature in place. Returns false when the battle is really over.
func _continue_team_battle() -> bool:
	if _mode != Mode.GYM:
		return false
	if _engine.result == BattleEngine.Result.WIN and not _next_foes.is_empty():
		# XP may have raised the level or taught a move: refresh, but keep the stat changes
		var mine: Battler = _saved_battler(_uids[0])
		mine.stages = _engine.battlers[0].stages
		mine.boosted_moves = _engine.battlers[0].boosted_moves
		_engine.replace(BattleEngine.Side.PLAYER, mine)
		_known = {}
		_enter(BattleEngine.Side.FOE, _next_foes.pop_front(), "foe_enters")
		_show_side(0)
		return true
	if _engine.result == BattleEngine.Result.LOSE and not GameState.available_fighters().is_empty():
		_ask_fighter("¿Quién sale ahora?", func(uid: String) -> void:
			_uids[0] = uid
			_enter(BattleEngine.Side.PLAYER, _saved_battler(uid), "player_enters"))
		return true
	return false


func _enter(side: int, fresh: Battler, key: String) -> void:
	_engine.replace(side, fresh)
	_settled = false
	_leave.visible = true
	_show_side(side)
	_play([{"key": key, "side": side, "hp": [_engine.battlers[0].hp, _engine.battlers[1].hp]}])


func _close() -> void:
	visible = false
	_queue.clear()
	_settle()
	if _mode != Mode.PRACTICE:
		GameState.end_encounter()  # triggers the autosave
	closed.emit(_engine.result if _engine != null else BattleEngine.Result.ONGOING)


## Saves the outcome of a real battle once. Returns the XP / level events to show.
func _settle() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _mode == Mode.PRACTICE or _settled:
		return out
	_settled = true
	out = GameState.apply_battle(_uids[0], _engine.battlers[0], _engine.result == BattleEngine.Result.WIN, _engine.battlers[1].level)
	for ev: Dictionary in out:
		ev["side"] = 0
		ev["hp"] = [_engine.battlers[0].hp, _engine.battlers[1].hp]
	return out


# ---------- events ----------

func _play(events: Array[Dictionary]) -> void:
	_queue = events
	_moves_box.visible = false
	_end_box.visible = false
	_hint.visible = true
	get_viewport().gui_release_focus()
	_next_event()


func _next_event() -> void:
	if _queue.is_empty():
		_after_events()
		return
	var ev: Dictionary = _queue.pop_front()
	_message.text = event_text(ev, _engine.battlers)
	if ev["side"] == BattleEngine.Side.FOE and str(ev["key"]).begins_with("reveal_"):
		_known[str(ev["key"]).trim_prefix("reveal_")] = true
	for side: int in 2:
		_refresh_info(side, int(ev["hp"][side]))
	var sprite: TextureRect = _sprites[ev["side"]]
	if ev["key"] == "hit":
		var tw: Tween = create_tween()
		for a: float in [0.2, 1.0, 0.2, 1.0]:
			tw.tween_property(sprite, "modulate:a", a, 0.07)
	elif ev["key"] == "down":
		create_tween().tween_property(sprite, "modulate:a", 0.0, 0.4)


## Spanish text of an engine event.
static func event_text(ev: Dictionary, battlers: Array[Battler]) -> String:
	var side: int = ev["side"]
	var args: Dictionary = ev.duplicate()
	args["name"] = battlers[side].display_name
	args["foe"] = battlers[1 - side].display_name
	if ev.has("stat"):
		args["stat"] = DataLoader.battle_text["stats"][ev["stat"]]
	if ev.has("types"):
		args["types"] = UiUtil.type_names(battlers[side].species)
	return str(DataLoader.battle_text["text"][ev["key"]]).format(args)


func _refresh_info(side: int, hp: int) -> void:
	var b: Battler = _engine.battlers[side]
	var known: bool = side == BattleEngine.Side.PLAYER
	var type_text: String = UiUtil.type_names(b.species) if known or _known.has("type") else "¿tipo?"
	_names[side].text = "%s  nv.%d  ·  %s" % [b.display_name, b.level, type_text]
	_hp_labels[side].text = "Vida: %d / %d" % [hp, b.max_hp] if known or _known.has("hp") else "Vida: ¿? (ICMP la revela)"
	create_tween().tween_property(_hp_bars[side], "value", hp, 0.25)


func _after_events() -> void:
	_hint.visible = false
	if _engine.result != BattleEngine.Result.ONGOING:
		_leave.visible = false
		var gained: Array[Dictionary] = _settle()
		if not gained.is_empty():
			_play(gained)
			return
		if _continue_team_battle():
			return
		var key: String = {BattleEngine.Result.WIN: "win", BattleEngine.Result.LOSE: "lose", BattleEngine.Result.DRAW: "draw"}[_engine.result]
		_message.text = str(DataLoader.battle_text["text"][key + (_suffix() if key != "draw" else "")])
		_end_box.visible = true
		return
	if not _engine.forced_move(0).is_empty() or _engine.battlers[0].usable_moves().is_empty():
		_choose(BattleEngine.PASS)  # second turn of TCP, or nothing left to use
		return
	_message.text = "¿Qué movimiento usa %s?" % _engine.battlers[0].display_name
	_show_moves()


func _show_moves() -> void:
	for c: Node in _moves_box.get_children():
		_moves_box.remove_child(c)
		c.queue_free()
	var i: int = 0
	for s: Dictionary in _engine.battlers[0].moves:
		i += 1
		var m: Dictionary = DataLoader.get_move(s["id"])
		var b: Button = UiUtil.make_button("%d. %s   %d/%d" % [i, m["name"], int(s["uses"]), int(s["max_uses"])], 18)
		b.custom_minimum_size = Vector2(312, 44)
		b.disabled = int(s["uses"]) <= 0
		b.pressed.connect(_choose.bind(str(s["id"])))
		b.mouse_entered.connect(_show_card.bind(m))
		b.focus_entered.connect(_show_card.bind(m))
		_moves_box.add_child(b)
	_moves_box.visible = true
	for b: Button in _moves_box.get_children():
		if not b.disabled:
			b.grab_focus()
			break


func _show_card(m: Dictionary) -> void:
	_card.text = card_text(m)


## Move card: layer, port, numbers, what it really does and what is only a game rule.
static func card_text(m: Dictionary) -> String:
	var t: Dictionary = DataLoader.get_type(m["type"])
	var lines: PackedStringArray = ["%s  ·  Capa %d (%s)  ·  %s" % [m["name"], int(t["layer"]), t["name_es"], ROLE_NAMES[m["role"]]]]
	var nums: PackedStringArray = []
	if int(m["power"]) > 0:
		nums.append("Potencia %d" % int(m["power"]))
	nums.append("Nunca falla" if m["accuracy"] == null else "Precisión %d %%" % int(m["accuracy"]))
	if m.get("port") != null:
		nums.append("Puerto %s" % ", ".join((m["port"] if m["port"] is Array else [m["port"]]).map(func(p: Variant) -> String: return str(int(p)))))
	lines.append("  ·  ".join(nums))
	lines.append("\nQué es: " + str(m["real_function"]))
	lines.append("\nRecuerda: " + str(m["teaches"]))
	if m.has("is_metaphor"):
		lines.append("\nRegla del juego: " + str(m["is_metaphor"]))
	return "\n".join(lines)


func _choose(move_id: String) -> void:
	if move_id != BattleEngine.PASS:
		_show_card(DataLoader.get_move(move_id))
	var foe_move: String = BattleAI.choose(_engine, BattleEngine.Side.FOE, float(DataLoader.get_balance("combat.ai_best_move_chance")), _rng)
	_play(_engine.take_turn(move_id, foe_move))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _hint.visible:
		var go: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
		# clicks on the leave button (top right) must still reach it
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			go = not (_leave.visible and _leave.get_global_rect().has_point(event.position))
		if go:
			get_viewport().set_input_as_handled()
			_next_event()
	elif _moves_box.visible and event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_1
		if n >= 0 and n < _moves_box.get_child_count() and not (_moves_box.get_child(n) as Button).disabled:
			get_viewport().set_input_as_handled()
			_choose(str(_engine.battlers[0].moves[n]["id"]))
