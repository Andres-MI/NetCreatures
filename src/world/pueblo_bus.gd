class_name PuebloBus
extends Node2D
## Pueblo Bus: one long street, houses on both sides, tall grass at both ends.
## Builds its tile layers from a compact layout at load time. Pure presentation + movement;
## encounter rolls, dialogues and screens are handled by Main through the signals below.

signal step_in_zone(zone_id: String)
signal door_entered(door_id: String, opens_to: String)
signal interacted(target: Node)
signal step_finished(cell: Vector2i)

const W: int = 64
const H: int = 16
const STREET_X0: int = 6
const STREET_X1: int = 57
const TOP_HOUSES: Array[int] = [8, 15, 22, 29, 36, 43, 50]
const BOTTOM_HOUSES: Array[int] = [10, 17, 24, 31, 38, 45]
const PLAYER_HOUSE_INDEX: int = 1
const SPAWN_CELL: Vector2i = Vector2i(17, 7)
const NPC_SCENE: PackedScene = preload("res://scenes/world/npc.tscn")
const ZONE_SCENE: PackedScene = preload("res://scenes/world/encounter_zone.tscn")

@onready var ground: TileMapLayer = $Ground
@onready var objects: TileMapLayer = $Objects
@onready var grass: TileMapLayer = $Grass
@onready var doors_root: Node2D = $Doors
@onready var npcs_root: Node2D = $Npcs
@onready var zones_root: Node2D = $EncounterZones
@onready var player: Player = $Player

var _tiles: Dictionary = {}
var _doors: Dictionary = {}   # Vector2i -> Door
var _npcs: Dictionary = {}    # Vector2i -> Npc
var _zones: Array[EncounterZone] = []
var professor: Npc


func _ready() -> void:
	var built: Dictionary = TownTileset.build()
	var ts: TileSet = built["tileset"]
	_tiles = built["tiles"]
	for layer: TileMapLayer in [ground, objects, grass]:
		layer.tile_set = ts
	_build_ground()
	_build_houses()
	_build_borders()
	_build_zones()
	_build_npcs()
	player.blocked_check = is_blocked
	player.interact_lookup = _lookup
	player.step_finished.connect(_on_player_step)
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = W * 48
	cam.limit_bottom = H * 48
	player.place_at(SPAWN_CELL)


func player_door_front() -> Vector2i:
	return Vector2i(TOP_HOUSES[PLAYER_HOUSE_INDEX] + 2, 6)


func spawn_player(c: Vector2i, facing: Vector2i = Vector2i.DOWN) -> void:
	player.place_at(c)
	player.face(facing)


func set_frozen(frozen: bool) -> void:
	player.frozen = frozen


func is_blocked(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return true
	if objects.get_cell_source_id(c) != -1:
		return true
	if _npcs.has(c):
		return true
	if _doors.has(c) and not (_doors[c] as Door).is_enterable():
		return true
	return false


func _lookup(c: Vector2i) -> Node:
	if _npcs.has(c):
		return _npcs[c]
	if _doors.has(c):
		return _doors[c]
	return null


func _on_player_step(c: Vector2i) -> void:
	step_finished.emit(c)
	if _doors.has(c) and (_doors[c] as Door).is_enterable():
		var d: Door = _doors[c]
		door_entered.emit(d.door_id, d.opens_to)
		return
	for z: EncounterZone in _zones:
		if z.contains_cell(c):
			step_in_zone.emit(z.zone_id)


# ---------- construction ----------

func _put(layer: TileMapLayer, x: int, y: int, tname: String) -> void:
	var spec: Array = _tiles[tname]
	layer.set_cell(Vector2i(x, y), spec[0], spec[1])


func _build_ground() -> void:
	for y: int in range(H):
		for x: int in range(W):
			_put(ground, x, y, "grass")
	for x: int in range(STREET_X0, STREET_X1 + 1):
		_put(ground, x, 6, "sidewalk")
		_put(ground, x, 7, "street")
		_put(ground, x, 8, "street")
		_put(ground, x, 9, "sidewalk")


func _house(x0: int, wall_rows: Array[int], roof_rows: Array[int], door_row: int, roof: String, facade: String, door_id: String, opens_to: String) -> void:
	## 5-tile-wide house: own roof (2 rows) + CreativaStudio facade tiles (unmodified).
	for dx: int in range(5):
		for i: int in range(roof_rows.size()):
			_put(objects, x0 + dx, roof_rows[i], "roof_%s_%d_%d" % [roof, dx, i])
		for r: int in wall_rows:
			# window tiles at both ends of the upper row; plain wall elsewhere
			var col: int = 1
			if r == wall_rows[0] and dx == 0:
				col = 0
			elif r == wall_rows[0] and dx == 4:
				col = 2
			_put(ground, x0 + dx, r, "facade_%s_%d" % [facade, col])
			_put(objects, x0 + dx, r, "facade_%s_%d" % [facade, col])
	if door_row < 0:
		return  # back side of the house: no door
	# door cell: walkable (no object tile); facade stays on Ground, door drawn on the visual Grass layer
	objects.erase_cell(Vector2i(x0 + 2, door_row))
	_put(grass, x0 + 2, door_row, "door")
	var door := Door.new()
	door.door_id = door_id
	door.opens_to = opens_to
	doors_root.add_child(door)
	door.place_at(Vector2i(x0 + 2, door_row))
	_doors[door.cell] = door


func _build_houses() -> void:
	var roofs: Array[String] = ["blue", "yellow", "green"]
	var facades: Array[String] = ["yellow", "green", "sky", "pink"]
	for i: int in range(TOP_HOUSES.size()):
		var x0: int = TOP_HOUSES[i]
		var is_player: bool = i == PLAYER_HOUSE_INDEX
		_house(x0, [4, 5], [2, 3], 5, "red" if is_player else roofs[i % 3], "peach" if is_player else facades[i % 4],
			"home" if is_player else "top_%d" % i, "base" if is_player else "")
	for i: int in range(BOTTOM_HOUSES.size()):
		# south side of the street: we see the roof first and the back wall (no door)
		_house(BOTTOM_HOUSES[i], [12, 13], [10, 11], -1, roofs[(i + 1) % 3], facades[(i + 2) % 4], "bottom_%d" % i, "")
	var home_x: int = TOP_HOUSES[PLAYER_HOUSE_INDEX]
	_put(objects, home_x + 5, 6, "mailbox")
	# street lamps in the gaps between top houses
	for lx: int in [13, 27, 41, 48]:
		_put(objects, lx, 5, "lamp_top")
		_put(objects, lx, 6, "lamp_bottom")


func _build_borders() -> void:
	for x: int in range(W):
		var alt: bool = x % 2 == 0
		_put(objects, x, 0, "tree_top" if alt else "tree2_top")
		_put(objects, x, 1, "tree_trunk" if alt else "tree2_trunk")
		_put(objects, x, 14, "tree_top" if alt else "tree2_top")
		_put(objects, x, 15, "tree_trunk" if alt else "tree2_trunk")
	for y: int in range(2, 14):
		_put(objects, 0, y, "bush")
		_put(objects, W - 1, y, "bush")


func _build_zones() -> void:
	var defs: Array = [["west", Rect2i(1, 2, 5, 12)], ["east", Rect2i(58, 2, 5, 12)]]
	for d: Array in defs:
		var r: Rect2i = d[1]
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				_put(grass, x, y, "grass_tall")
		var z: EncounterZone = ZONE_SCENE.instantiate()
		z.zone_id = d[0]
		z.cells = r
		zones_root.add_child(z)
		_zones.append(z)


func _build_npcs() -> void:
	professor = _add_npc(Vector2i(19, 7), "professor_intro", "Profesor", "res://assets/art/placeholder/characters/professor.png")
	professor.face_towards(Vector2i.LEFT)
	var a: Npc = _add_npc(Vector2i(34, 8), "", "Vecina", "res://assets/art/placeholder/characters/npc_a.png")
	a.face_towards(Vector2i.UP)
	var b: Npc = _add_npc(Vector2i(46, 7), "", "Vecino", "res://assets/art/placeholder/characters/npc_b.png")
	b.face_towards(Vector2i.DOWN)


func _add_npc(c: Vector2i, dialogue_id: String, npc_name: String, sheet: String) -> Npc:
	var n: Npc = NPC_SCENE.instantiate()
	n.dialogue_id = dialogue_id
	n.npc_name = npc_name
	n.sheet = sheet
	npcs_root.add_child(n)
	n.place_at(c)
	_npcs[c] = n
	return n
