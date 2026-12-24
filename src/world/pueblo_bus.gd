class_name PuebloBus
extends WorldMap
## Pueblo Bus: one long street, houses on both sides, tall grass at both ends.
## Builds its tile layers from a compact layout at load time. Pure presentation + movement;
## encounter rolls, dialogues and screens are handled by Main through the signals below.

const W: int = 64
const H: int = 24
const STREET_X0: int = 8
const STREET_X1: int = 55
const STREET_Y0: int = 9
const STREET_Y1: int = 11
const TOP_HOUSES: Array[int] = [9, 16, 23, 30, 37, 44, 51]
const BOTTOM_HOUSES: Array[int] = [12, 19, 26, 33, 40, 47]
const TOP_DOOR_ROW: int = 8
const PLAYER_HOUSE_INDEX: int = 1
const SPAWN_CELL: Vector2i = Vector2i(20, 10)

## Tuxemon tile coordinates: [source, atlas coords].
const GRASS: Array = [TownTileset.CITY, Vector2i(0, 0)]
const GRASS_VARIANTS: Array[Vector2i] = [Vector2i(0, 0)]
const TALL_GRASS: Array[Vector2i] = [Vector2i(12, 5), Vector2i(12, 6)]
const DIRT: Array = [TownTileset.OUTDOOR, Vector2i(21, 3)]
const FENCE: Array[Vector2i] = [Vector2i(0, 19), Vector2i(1, 19)]
## Flowers (core_outdoor_nature): cream, blue, purple, orange-cream.
const FLOWERS: Array[Vector2i] = [Vector2i(60, 6), Vector2i(60, 3), Vector2i(60, 0), Vector2i(61, 7)]
var professor: Npc


func _init() -> void:
	map_size = Vector2i(W, H)
	spawn_cell = SPAWN_CELL


func _build() -> void:
	_build_ground()
	_build_houses()
	_build_borders()
	_build_exit()
	_build_zones()
	_build_npcs()


static func player_door_front() -> Vector2i:
	return Vector2i(TOP_HOUSES[PLAYER_HOUSE_INDEX] + 3, TOP_DOOR_ROW + 1)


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


## The street goes on to the east: the way to Ciudad Estrella, clear of trees and tall grass.
func _build_exit() -> void:
	for y: int in range(STREET_Y0, STREET_Y1 + 1):
		for x: int in range(STREET_X1 + 1, W):
			objects.erase_cell(Vector2i(x, y))
			_put(ground, Vector2i(x, y), DIRT[0], DIRT[1])
			grass.erase_cell(Vector2i(x, y))
		_exits[Vector2i(W - 1, y)] = ["ciudad_estrella", CiudadEstrella.WEST_ENTRY]


func _build_zones() -> void:
	_add_zone("west", Rect2i(2, 3, 6, 18), TALL_GRASS)
	_add_zone("east", Rect2i(56, 3, 6, STREET_Y0 - 3), TALL_GRASS)
	_add_zone("east", Rect2i(56, STREET_Y1 + 1, 6, 20 - STREET_Y1), TALL_GRASS)


func _build_npcs() -> void:
	professor = _add_npc(Vector2i(22, 10), "professor_intro", "Profesor", "res://assets/art/characters/professor.png")
	professor.face_towards(Vector2i.LEFT)
	var a: Npc = _add_npc(Vector2i(34, 11), "", "Vecina", "res://assets/art/characters/npc_a.png")
	a.face_towards(Vector2i.UP)
	var b: Npc = _add_npc(Vector2i(46, 10), "", "Vecino", "res://assets/art/characters/npc_b.png")
	b.face_towards(Vector2i.DOWN)
