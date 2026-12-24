class_name WorldMap
extends Node2D
## Base of every walkable map: tile layers, doors, NPCs, encounter zones and exits.
## Subclasses set `map_size` and `spawn_cell` and fill the map in `_build()`. Pure presentation +
## movement; Main handles encounters, dialogues and screens through the signals below.

signal step_in_zone(zone_id: String)
signal door_entered(door_id: String, opens_to: String)
signal exit_reached(map_id: String, cell: Vector2i)
signal interacted(target: Node)
signal step_finished(cell: Vector2i)

const TILE_PX: int = 16
const SCALE: int = 3
const NPC_SCENE: PackedScene = preload("res://scenes/world/npc.tscn")
const ZONE_SCENE: PackedScene = preload("res://scenes/world/encounter_zone.tscn")
## Houses (core_buildings): origin, size in tiles. Door = bottom row, 4th column.
const HOUSES: Array[Dictionary] = [
	{"o": Vector2i(7, 19), "s": Vector2i(5, 6)},
	{"o": Vector2i(12, 19), "s": Vector2i(5, 6)},
	{"o": Vector2i(17, 19), "s": Vector2i(5, 6)},
	{"o": Vector2i(12, 26), "s": Vector2i(5, 8)},
	{"o": Vector2i(17, 26), "s": Vector2i(5, 8)},
]
## Trees (core_outdoor_nature), 2x3 blocks: two pines and two round trees.
const TREES: Array[Vector2i] = [Vector2i(44, 0), Vector2i(48, 0), Vector2i(46, 0), Vector2i(50, 0)]

@onready var ground: TileMapLayer = $Ground
@onready var objects: TileMapLayer = $Objects
@onready var grass: TileMapLayer = $Grass
@onready var doors_root: Node2D = $Doors
@onready var npcs_root: Node2D = $Npcs
@onready var zones_root: Node2D = $EncounterZones
@onready var player: Player = $Player

var map_size: Vector2i = Vector2i(27, 15)
var spawn_cell: Vector2i = Vector2i.ZERO
var _tileset: TileSet
var _doors: Dictionary = {}   # Vector2i -> Door
var _npcs: Dictionary = {}    # Vector2i -> Npc
var _props: Dictionary = {}   # Vector2i -> Prop
var _exits: Dictionary = {}   # Vector2i -> [map id, cell]
var _zones: Array[EncounterZone] = []


func _ready() -> void:
	_tileset = TownTileset.build()
	for layer: TileMapLayer in [ground, objects, grass]:
		layer.tile_set = _tileset
	_build()
	player.blocked_check = is_blocked
	player.interact_lookup = _lookup
	player.step_finished.connect(_on_player_step)
	player.interacted.connect(func(n: Node) -> void: interacted.emit(n))
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = map_size.x * TILE_PX * SCALE
	cam.limit_bottom = map_size.y * TILE_PX * SCALE
	player.place_at(spawn_cell)


## Overridden by each map.
func _build() -> void:
	pass


func spawn_player(c: Vector2i, facing: Vector2i = Vector2i.DOWN) -> void:
	player.place_at(c)
	player.face(facing)


func set_frozen(frozen: bool) -> void:
	player.frozen = frozen


func is_blocked(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= map_size.x or c.y >= map_size.y:
		return true
	if objects.get_cell_source_id(c) != -1:
		return true
	if _npcs.has(c) or _props.has(c):
		return true
	if _doors.has(c) and not (_doors[c] as Door).is_enterable():
		return true
	return false


func _lookup(c: Vector2i) -> Node:
	if _npcs.has(c):
		return _npcs[c]
	if _props.has(c):
		return _props[c]
	if _doors.has(c):
		return _doors[c]
	return null


func _on_player_step(c: Vector2i) -> void:
	step_finished.emit(c)
	if _doors.has(c) and (_doors[c] as Door).is_enterable():
		var d: Door = _doors[c]
		door_entered.emit(d.door_id, d.opens_to)
		return
	if _exits.has(c):
		exit_reached.emit(_exits[c][0], _exits[c][1])
		return
	for z: EncounterZone in _zones:
		if z.contains_cell(c):
			step_in_zone.emit(z.zone_id)


# ---------- construction ----------

func _put(layer: TileMapLayer, c: Vector2i, source: int, coords: Vector2i) -> void:
	TownTileset.ensure(_tileset, source, coords)
	layer.set_cell(c, source, coords)


func _block(layer: TileMapLayer, at: Vector2i, source: int, origin: Vector2i, size: Vector2i) -> void:
	## Places a whole multi-tile block of the sheet (origin = top-left tile coords).
	for dy: int in range(size.y):
		for dx: int in range(size.x):
			_put(layer, at + Vector2i(dx, dy), source, origin + Vector2i(dx, dy))


func _house(x0: int, bottom_row: int, kind: int, door_id: String, opens_to: String, has_door: bool) -> void:
	var h: Dictionary = HOUSES[kind]
	var size: Vector2i = h["s"]
	var top: int = bottom_row - size.y + 1
	_block(objects, Vector2i(x0, top), TownTileset.BUILDINGS, h["o"], size)
	if not has_door:
		return
	# door cell: walkable (no object tile); its tile is drawn on the visual Grass layer
	var door_cell := Vector2i(x0 + 3, bottom_row)
	objects.erase_cell(door_cell)
	var origin: Vector2i = h["o"]
	_put(grass, door_cell, TownTileset.BUILDINGS, origin + Vector2i(3, size.y - 1))
	var door := Door.new()
	door.door_id = door_id
	door.opens_to = opens_to
	doors_root.add_child(door)
	door.place_at(door_cell)
	_doors[door.cell] = door


func _build_borders() -> void:
	for bx: int in range(0, map_size.x, 2):
		var t: Vector2i = TREES[(bx / 2) % TREES.size()]
		_block(objects, Vector2i(bx, 0), TownTileset.NATURE, t, Vector2i(2, 3))
		_block(objects, Vector2i(bx, map_size.y - 3), TownTileset.NATURE, TREES[((bx / 2) + 1) % TREES.size()], Vector2i(2, 3))
	for by: int in range(3, map_size.y - 3, 3):
		var i: int = by / 3
		_block(objects, Vector2i(0, by), TownTileset.NATURE, TREES[i % TREES.size()], Vector2i(2, 3))
		_block(objects, Vector2i(map_size.x - 2, by), TownTileset.NATURE, TREES[(i + 2) % TREES.size()], Vector2i(2, 3))


func _add_npc(c: Vector2i, dialogue_id: String, npc_name: String, sheet: String, action: String = "") -> Npc:
	var n: Npc = NPC_SCENE.instantiate()
	n.dialogue_id = dialogue_id
	n.npc_name = npc_name
	n.sheet = sheet
	n.action = action
	npcs_root.add_child(n)
	n.place_at(c)
	_npcs[c] = n
	return n


## Something that is part of the scenery but reacts to the action key (rack, computer, locked door).
func _add_prop(c: Vector2i, action: String) -> Prop:
	var p := Prop.new()
	p.action = action
	npcs_root.add_child(p)
	_props[c] = p
	return p


func _add_zone(zone_id: String, r: Rect2i, tiles: Array[Vector2i]) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			_put(grass, Vector2i(x, y), TownTileset.CITY, tiles[(x + y) % 2])
	var z: EncounterZone = ZONE_SCENE.instantiate()
	z.zone_id = zone_id
	z.cells = r
	zones_root.add_child(z)
	_zones.append(z)
