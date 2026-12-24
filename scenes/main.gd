extends Node
## Main: switches between title, world and base screen and routes signals between systems
## (zone steps -> EncounterRoller -> capture dialog; NPC interaction -> dialogue box).

const TITLE_SCENE: PackedScene = preload("res://scenes/ui/title_screen.tscn")
const PUZZLE_SCENE: PackedScene = preload("res://scenes/ui/puzzle_screen.tscn")
const HOME_MAP: String = "pueblo_bus"
const MAPS: Dictionary = {
	"pueblo_bus": preload("res://scenes/world/pueblo_bus.tscn"),
	"ciudad_estrella": preload("res://scenes/world/ciudad_estrella.tscn"),
	"gym1_interior": preload("res://scenes/world/gym1_interior.tscn"),
}
## Maps that belong to a gym.
const GYM_OF_MAP: Dictionary = {"gym1_interior": "gym1"}
const BASE_SCENE: PackedScene = preload("res://scenes/ui/base_screen.tscn")
const DIALOGUE_SCENE: PackedScene = preload("res://scenes/ui/dialogue_box.tscn")
const CAPTURE_SCENE: PackedScene = preload("res://scenes/ui/capture_dialog.tscn")
const STATS_SCENE: PackedScene = preload("res://scenes/ui/stats_screen.tscn")
const SAVE_MENU_SCENE: PackedScene = preload("res://scenes/ui/save_menu.tscn")
const PRACTICE_SCENE: PackedScene = preload("res://scenes/ui/practice_menu.tscn")
const BATTLE_SCENE: PackedScene = preload("res://scenes/ui/battle_screen.tscn")
const ENCOUNTER_SCENE: PackedScene = preload("res://scenes/ui/encounter_menu.tscn")

var _rng := RandomNumberGenerator.new()
var _title: TitleScreen
var _world: WorldMap
var _puzzle: PuzzleScreen
var _base: BaseScreen
var _ui_layer: CanvasLayer
var _dialogue: DialogueBox
var _capture: CaptureDialog
var _stats: StatsScreen
var _save_menu: SaveMenu
var _practice: PracticeMenu
var _battle: BattleScreen
var _encounter: EncounterMenu
var _wild: Dictionary = {}  # {species, level, conditions} of the current encounter
var _in_game: bool = false


func _ready() -> void:
	_rng.randomize()
	get_tree().set_auto_accept_quit(false)
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)
	_dialogue = DIALOGUE_SCENE.instantiate()
	add_child(_dialogue)
	_capture = CAPTURE_SCENE.instantiate()
	_capture.closed.connect(_on_capture_closed)
	add_child(_capture)
	_stats = STATS_SCENE.instantiate()
	add_child(_stats)
	_save_menu = SAVE_MENU_SCENE.instantiate()
	_save_menu.imported.connect(_on_imported)
	add_child(_save_menu)
	_practice = PRACTICE_SCENE.instantiate()
	add_child(_practice)
	_battle = BATTLE_SCENE.instantiate()
	add_child(_battle)
	_practice.battle_requested.connect(_battle.open_practice)
	_battle.closed.connect(_on_battle_closed)
	_encounter = ENCOUNTER_SCENE.instantiate()
	_encounter.capture_requested.connect(func() -> void: _capture.open(_wild["species"], _wild["level"]))
	_encounter.fight_requested.connect(func(uid: String) -> void: _battle.open_wild(uid, _wild["species"], _wild["level"], _wild["conditions"]))
	_encounter.left.connect(func() -> void: _world.set_frozen(false))
	add_child(_encounter)
	_puzzle = PUZZLE_SCENE.instantiate()
	_puzzle.fault_fixed.connect(SaveManager.request_autosave)
	_puzzle.closed.connect(_on_puzzle_closed)
	add_child(_puzzle)
	_show_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _in_game:
			SaveManager.save_now()
		get_tree().quit()


# ---------- title ----------

func _show_title() -> void:
	_in_game = false
	if _world != null:
		_world.queue_free()
		_world = null
	_title = TITLE_SCENE.instantiate()
	_title.new_game_requested.connect(_on_new_game)
	_title.continue_requested.connect(_on_continue)
	_title.import_requested.connect(func() -> void: _save_menu.open_menu(1))
	add_child(_title)


func _on_new_game(player_name: String) -> void:
	GameState.new_game(player_name)
	SaveManager.save_now()
	_start_world()


func _on_continue() -> void:
	if SaveManager.load_game():
		_start_world()


func _on_imported() -> void:
	if _title != null:
		_title.queue_free()
		_title = null
	_start_world()


# ---------- world ----------

func _start_world() -> void:
	if _title != null:
		_title.queue_free()
		_title = null
	if _base != null:
		_base.visible = false
	_load_map(GameState.player_zone, GameState.player_pos)
	_in_game = true
	if not bool(GameState.get_flag("intro_done", false)):
		await get_tree().create_timer(0.6).timeout
		if _world != null:
			_talk_to_professor()


## Changes the map. An unknown map or a blocked cell falls back to a safe place.
func _load_map(map_id: String, cell: Vector2i, facing: Vector2i = Vector2i.DOWN) -> void:
	if _world != null:
		_world.queue_free()
	if not MAPS.has(map_id):
		map_id = HOME_MAP
		cell = Vector2i.ZERO
	_world = MAPS[map_id].instantiate()
	add_child(_world)
	_world.step_finished.connect(_on_step)
	_world.step_in_zone.connect(_on_zone_step)
	_world.interacted.connect(_on_interacted)
	_world.door_entered.connect(_on_door_entered)
	_world.exit_reached.connect(func(to: String, at: Vector2i) -> void: _change_map.call_deferred(to, at))
	if cell == Vector2i.ZERO or _world.is_blocked(cell):
		cell = _world.spawn_cell
	_world.spawn_player(cell, facing)
	GameState.player_zone = map_id
	GameState.player_pos = cell


func _change_map(map_id: String, cell: Vector2i) -> void:
	_load_map(map_id, cell, _world.player.facing)
	SaveManager.request_autosave()


func _on_step(cell: Vector2i) -> void:
	GameState.player_pos = cell
	if not bool(GameState.get_flag("intro_done", false)) and _world is PuebloBus:
		var d: Vector2i = cell - (_world as PuebloBus).professor.cell
		if absi(d.x) + absi(d.y) <= 2 and not _dialogue.is_open():
			_talk_to_professor()


func _on_zone_step(zone_id: String) -> void:
	if _capture.visible or _encounter.visible or _battle.visible or _puzzle.visible or _dialogue.is_open() or not bool(GameState.get_flag("intro_done", false)):
		return
	var zone: Dictionary = DataLoader.get_zone(zone_id)
	var roll: Dictionary = EncounterRoller.roll(zone, _rng)
	if roll.is_empty():
		return
	_world.set_frozen(true)
	_wild = {"species": str(roll["species"]), "level": int(roll["level"]), "conditions": zone.get("environment", {}).get("conditions", [])}
	_encounter.open(_wild["species"], _wild["level"])


func _on_battle_closed(result: int) -> void:
	if _base_open():
		return  # practice battle, back to the base
	if result == BattleEngine.Result.LOSE:
		GameState.heal_all()
		_load_map(HOME_MAP, PuebloBus.player_door_front())
	_world.set_frozen(false)
	if result == BattleEngine.Result.WIN and GYM_OF_MAP.has(GameState.player_zone):
		_win_gym(GYM_OF_MAP[GameState.player_zone])
	SaveManager.request_autosave()


func _on_capture_closed(_outcome: String) -> void:
	_world.set_frozen(false)
	SaveManager.request_autosave()


func _on_interacted(target: Node) -> void:
	if target is Npc:
		var npc: Npc = target
		if not npc.action.is_empty():
			_on_gym_action(npc.action)
		elif npc.dialogue_id == "professor_intro":
			_talk_to_professor()
		elif not npc.dialogue_id.is_empty():
			_say(npc.npc_name, DataLoader.get_dialogue(npc.dialogue_id).get("lines", []))
		else:
			_say(npc.npc_name, ["¡Hola! Por aquí las criaturas se conectan por IP."])
	elif target is Prop:
		_on_gym_action((target as Prop).action)
	elif target is Door:
		_say("", [(target as Door).closed_message])


func _say(speaker: String, lines: Array, on_done: Callable = Callable()) -> void:
	_world.set_frozen(true)
	_dialogue.show_lines(speaker, lines)
	await _dialogue.finished
	if _world != null and not _base_open():
		_world.set_frozen(false)
	if on_done.is_valid():
		on_done.call()


func _talk_to_professor() -> void:
	var dlg: Dictionary = DataLoader.get_dialogue("professor_intro")
	var first: bool = not bool(GameState.get_flag("intro_done", false))
	_say(str(dlg.get("speaker", "Profesor")), dlg.get("lines", []), func() -> void:
		if first:
			GameState.set_flag("intro_done", true))


# ---------- gym ----------

func _on_gym_action(action: String) -> void:
	var gym_id: String = GYM_OF_MAP.get(GameState.player_zone, "")
	if gym_id.is_empty():
		return
	var gym: Dictionary = DataLoader.gyms[gym_id]
	var fixed: bool = GameState.gym_network_fixed(gym_id)
	match action:
		"gym_puzzle":
			if fixed:
				_say("", ["Los LED de enlace de todos los equipos están encendidos. La red funciona."])
			else:
				_world.set_frozen(true)
				_puzzle.open(gym_id)
		"gym_technician":
			_say(gym["technician"]["name"], gym["technician"]["fixed" if fixed else "broken"])
		"gym_locked":
			_say("", ["La puerta de la sala de máquinas se abre desde el servidor, y ahora mismo nadie llega a él."])
		"gym_leader":
			_talk_to_leader(gym)


func _talk_to_leader(gym: Dictionary) -> void:
	var leader: Dictionary = gym["leader"]
	if GameState.badges.has(gym["badge"]):
		_say(leader["name"], leader["after"])
	elif GameState.available_fighters().is_empty():
		_say(leader["name"], ["Vuelve cuando tengas en tu equipo una criatura en condiciones de combatir."])
	else:
		_say(leader["name"], leader["intro"], func() -> void:
			_world.set_frozen(true)
			_battle.open_gym(gym))


func _on_puzzle_closed() -> void:
	_world.set_frozen(false)
	if _world is Gym1Interior:
		(_world as Gym1Interior).refresh_door()
	var gym: Dictionary = DataLoader.gyms[GYM_OF_MAP[GameState.player_zone]]
	if GameState.gym_network_fixed(gym["id"]):
		_say(gym["technician"]["name"], gym["technician"]["fixed"])


func _win_gym(gym_id: String) -> void:
	var gym: Dictionary = DataLoader.gyms[gym_id]
	GameState.award_badge(gym_id)
	SaveManager.request_autosave()
	_say(gym["leader"]["name"], (gym["leader"]["win"] as Array) + ["Has conseguido la %s." % DataLoader.badges[gym["badge"]]["name_es"]])


# ---------- base ----------

func _base_open() -> bool:
	return _base != null and _base.visible


func _on_door_entered(_door_id: String, opens_to: String) -> void:
	if opens_to == "gym1_interior":
		_change_map.call_deferred(opens_to, Gym1Interior.ENTRY)
		return
	if opens_to != "base":
		return
	_world.set_frozen(true)
	GameState.player_pos = PuebloBus.player_door_front()
	GameState.heal_all()
	SaveManager.request_autosave()
	if _base == null:
		_base = BASE_SCENE.instantiate()
		_base.exit_requested.connect(_leave_base)
		_base.practice_requested.connect(func() -> void: _practice.open())
		_base.stats_requested.connect(func() -> void: _stats.open())
		_base.save_menu_requested.connect(func() -> void: _save_menu.open_menu(0))
		_ui_layer.add_child(_base)
	_base.visible = true
	_world.visible = false


func _leave_base() -> void:
	_base.visible = false
	_world.visible = true
	_world.spawn_player(PuebloBus.player_door_front(), Vector2i.DOWN)
	_world.set_frozen(false)
	SaveManager.request_autosave()
