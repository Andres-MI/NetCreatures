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
const H: int = 24
const TILE_PX: int = 16
const SCALE: int = 3
const STREET_X0: int = 8
const STREET_X1: int = 55
const STREET_Y0: int = 9
const STREET_Y1: int = 11
const TOP_HOUSES: Array[int] = [9, 16, 23, 30, 37, 44, 51]
const BOTTOM_HOUSES: Array[int] = [12, 19, 26, 33, 40, 47]
const TOP_DOOR_ROW: int = 8
const PLAYER_HOUSE_INDEX: int = 1
const SPAWN_CELL: Vector2i = Vector2i(20, 10)
const NPC_SCENE: PackedScene = preload("res://scenes/world/npc.tscn")
const ZONE_SCENE: PackedScene = preload("res://scenes/world/encounter_zone.tscn")

## Tuxemon tile coordinates: [source, atlas coords].
const GRASS: Array = [TownTileset.CITY, Vector2i(0, 0)]
const GRASS_VARIANTS: Array[Vector2i] = [Vector2i(0, 0)]
const TALL_GRASS: Array[Vector2i] = [Vector2i(12, 5), Vector2i(12, 6)]
const DIRT: Array = [TownTileset.OUTDOOR, Vector2i(21, 3)]
const FENCE: Array[Vector2i] = [Vector2i(0, 19), Vector2i(1, 19)]
## Flowers (core_outdoor_nature): cream, blue, purple, orange-cream.
const FLOWERS: Array[Vector2i] = [Vector2i(60, 6), Vector2i(60, 3), Vector2i(60, 0), Vector2i(61, 7)]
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

var _tileset: TileSet
var _doors: Dictionary = {}   # Vector2i -> Door
var _npcs: Dictionary = {}    # Vector2i -> Npc
var _zones: Array[EncounterZone] = []
var professor: Npc


func _ready() -> void:
	_tileset = TownTileset.build()
	for layer: TileMapLayer in [ground, objects, grass]:
		layer.tile_set = _tileset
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
	cam.limit_right = W * TILE_PX * SCALE
	cam.limit_bottom = H * TILE_PX * SCALE
	player.place_at(SPAWN_CELL)


func player_door_front() -> Vector2i:
	return Vector2i(TOP_HOUSES[PLAYER_HOUSE_INDEX] + 3, TOP_DOOR_ROW + 1)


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

func _put(layer: TileMapLayer, c: Vector2i, source: int, coords: Vector2i) -> void:
	TownTileset.ensure(_tileset, source, coords)
	layer.set_cell(c, source, coords)


func _block(layer: TileMapLayer, at: Vector2i, source: int, origin: Vector2i, size: Vector2i) -> void:
	## Places a whole multi-tile block of the sheet (origin = top-left tile coords).
	for dy: int in range(size.y):
		for dx: int in range(size.x):
			_put(layer, at + Vector2i(dx, dy), source, origin + Vector2i(dx, dy))


func _build_ground() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 11
	for y: int in range(H):
		for x: int in range(W):
			var coords: Vector2i = GRASS[1]
			if rnd.randf() < 0.3:
				coords = GRASS_VARIANTS[rnd.randi() % GRASS_VARIANTS.size()]
			_put(ground, Vector2i(x, y), TownTileset.CITY, coords)
	for y: int in range(STREET_Y0, STREET_Y1 + 1):
		for x: int in range(STREET_X0, STREET_X1 + 1):
			_put(ground, Vector2i(x, y), DIRT[0], DIRT[1])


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


func _build_houses() -> void:
	var kinds: Array[int] = [0, 2, 0, 2, 1, 0, 2]
	for i: int in range(TOP_HOUSES.size()):
		var is_player: bool = i == PLAYER_HOUSE_INDEX
		_house(TOP_HOUSES[i], TOP_DOOR_ROW, 1 if is_player else kinds[i],
			"home" if is_player else "top_%d" % i, "base" if is_player else "", true)
		# fence in the 2-tile gap between houses
		if i < TOP_HOUSES.size() - 1:
			for k: int in range(2):
				_put(objects, Vector2i(TOP_HOUSES[i] + 5 + k, TOP_DOOR_ROW), TownTileset.CITY, FENCE[k])
	# south side of the street: we see the roof first; entrances face south (no door for the player)
	var bottom_kinds: Array[int] = [3, 4, 0, 1, 2, 3]
	for i: int in range(BOTTOM_HOUSES.size()):
		_house(BOTTOM_HOUSES[i], 20, bottom_kinds[i], "bottom_%d" % i, "", false)
		if i < BOTTOM_HOUSES.size() - 1:
			for k: int in range(2):
				_put(objects, Vector2i(BOTTOM_HOUSES[i] + 5 + k, 20), TownTileset.CITY, FENCE[k])
	# flowers on free grass (visual only, on the Grass layer)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	for y: int in range(3, 21):
		for x: int in range(2, W - 2):
			var c := Vector2i(x, y)
			if objects.get_cell_source_id(c) != -1 or grass.get_cell_source_id(c) != -1:
				continue
			if y >= STREET_Y0 and y <= STREET_Y1 and x >= STREET_X0 and x <= STREET_X1:
				continue
			if rnd.randf() < 0.07:
				_put(grass, c, TownTileset.NATURE, FLOWERS[rnd.randi() % FLOWERS.size()])


func _build_borders() -> void:
	for bx: int in range(0, W, 2):
		var t: Vector2i = TREES[(bx / 2) % TREES.size()]
		_block(objects, Vector2i(bx, 0), TownTileset.NATURE, t, Vector2i(2, 3))
		_block(objects, Vector2i(bx, H - 3), TownTileset.NATURE, TREES[((bx / 2) + 1) % TREES.size()], Vector2i(2, 3))
	for by: int in range(3, H - 3, 3):
		var i: int = by / 3
		_block(objects, Vector2i(0, by), TownTileset.NATURE, TREES[i % TREES.size()], Vector2i(2, 3))
		_block(objects, Vector2i(W - 2, by), TownTileset.NATURE, TREES[(i + 2) % TREES.size()], Vector2i(2, 3))


func _build_zones() -> void:
	var defs: Array = [["west", Rect2i(2, 3, 6, 18)], ["east", Rect2i(56, 3, 6, 18)]]
	for d: Array in defs:
		var r: Rect2i = d[1]
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				_put(grass, Vector2i(x, y), TownTileset.CITY, TALL_GRASS[(x + y) % 2])
		var z: EncounterZone = ZONE_SCENE.instantiate()
		z.zone_id = d[0]
		z.cells = r
		zones_root.add_child(z)
		_zones.append(z)


func _build_npcs() -> void:
	professor = _add_npc(Vector2i(22, 10), "professor_intro", "Profesor", "res://assets/art/placeholder/characters/professor.png")
	professor.face_towards(Vector2i.LEFT)
	var a: Npc = _add_npc(Vector2i(34, 11), "", "Vecina", "res://assets/art/placeholder/characters/npc_a.png")
	a.face_towards(Vector2i.UP)
	var b: Npc = _add_npc(Vector2i(46, 10), "", "Vecino", "res://assets/art/placeholder/characters/npc_b.png")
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
