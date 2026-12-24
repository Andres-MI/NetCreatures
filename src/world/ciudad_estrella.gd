class_name CiudadEstrella
extends WorldMap
## Ciudad Estrella: a central square (the switch) with one street to each side (the cables).

const W: int = 44
const H: int = 34
const CENTER: Vector2i = Vector2i(21, 17)
const WEST_ENTRY: Vector2i = Vector2i(1, 17)
const GYM_ORIGIN: Vector2i = Vector2i(18, 7)  # x of the building, bottom row
const GRASS: Vector2i = Vector2i(0, 0)
const DIRT: Vector2i = Vector2i(21, 3)
const PAVEMENT: Vector2i = Vector2i(18, 7)  # core_indoor_floors: stone slabs


func _init() -> void:
	map_size = Vector2i(W, H)
	spawn_cell = WEST_ENTRY


static func gym_door_front() -> Vector2i:
	return Vector2i(GYM_ORIGIN.x + 3, GYM_ORIGIN.y + 1)


func _build() -> void:
	for y: int in range(H):
		for x: int in range(W):
			_put(ground, Vector2i(x, y), TownTileset.CITY, GRASS)
	# four streets, three cells wide
	_street(Rect2i(0, CENTER.y - 1, W - 8, 3))
	_street(Rect2i(CENTER.x - 1, GYM_ORIGIN.y + 1, 3, 18))
	# round square in the middle
	for y: int in range(-4, 5):
		for x: int in range(-5, 6):
			if absi(x) + absi(y) <= 7:
				_put(ground, CENTER + Vector2i(x, y), TownTileset.FLOORS, PAVEMENT + Vector2i(posmod(x, 2), posmod(y, 2)))
	_build_borders()
	for y: int in range(CENTER.y - 1, CENTER.y + 2):
		for x: int in [0, 1]:
			objects.erase_cell(Vector2i(x, y))
		_exits[Vector2i(0, y)] = ["pueblo_bus", Vector2i(62, 10)]
	_house(GYM_ORIGIN.x, GYM_ORIGIN.y, 2, "gym1", "gym1_interior", true)
	_house(34, CENTER.y - 2, 0, "east_house", "", true)
	_house(7, CENTER.y - 2, 1, "west_house", "", true)
	_house(12, 28, 3, "south_west", "", false)
	_house(26, 28, 4, "south_east", "", false)
	var a: Npc = _add_npc(CENTER + Vector2i(-3, 2), "estrella_star", "Vecina", "res://assets/art/characters/npc_a.png")
	a.face_towards(Vector2i.DOWN)
	var b: Npc = _add_npc(CENTER + Vector2i(3, -3), "estrella_gym", "Vecino", "res://assets/art/characters/npc_b.png")
	b.face_towards(Vector2i.LEFT)


func _street(r: Rect2i) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			_put(ground, Vector2i(x, y), TownTileset.OUTDOOR, DIRT)
