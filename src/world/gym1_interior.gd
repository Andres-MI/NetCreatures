class_name Gym1Interior
extends WorldMap
## Gimnasio Física: classroom with three computers and the rack; the machine room is behind a door
## that only opens when the network works.

const W: int = 27
const H: int = 15
const ENTRY: Vector2i = Vector2i(5, 13)
const WALL_X: int = 17                       # wall between the classroom and the machine room
const MACHINE_DOOR: Vector2i = Vector2i(17, 9)
const FLOOR: Vector2i = Vector2i(11, 9)
const MACHINE_FLOOR: Vector2i = Vector2i(18, 7)
const WALL_TOP: Vector2i = Vector2i(17, 7)   # core_indoor_walls: one column, 6 rows
const VOID: Vector2i = Vector2i(11, 13)
const PC: Vector2i = Vector2i(1, 5)          # core_set_pieces: computer on a desk, 2x2
const RACK: Vector2i = Vector2i(0, 9)        # 2x2 black cabinet
const MACHINE: Vector2i = Vector2i(10, 7)    # 3x3 pipes


func _init() -> void:
	map_size = Vector2i(W, H)
	spawn_cell = ENTRY


func _build() -> void:
	for y: int in range(H):
		for x: int in range(W):
			var machine: bool = x > WALL_X
			_put(ground, Vector2i(x, y), TownTileset.FLOORS, MACHINE_FLOOR + Vector2i(x % 2, y % 2) if machine else FLOOR)
	# back wall
	for x: int in range(W):
		for y: int in range(3):
			_put(objects, Vector2i(x, y), TownTileset.WALLS, WALL_TOP + Vector2i(0, y + 3))
	# wall between rooms, with one gap for the door
	for y: int in range(3, H):
		if y != MACHINE_DOOR.y:
			_put(objects, Vector2i(WALL_X, y), TownTileset.WALLS, WALL_TOP + Vector2i(0, 0))
	for i: int in 3:
		var at := Vector2i(2 + i * 4, 4)
		_block(objects, at, TownTileset.PIECES, PC, Vector2i(2, 2))
		for dx: int in 2:
			_add_prop(at + Vector2i(dx, 1), "gym_puzzle")
	_block(objects, Vector2i(14, 3), TownTileset.PIECES, RACK, Vector2i(2, 2))
	for dx: int in 2:
		_add_prop(Vector2i(14 + dx, 4), "gym_puzzle")
	_block(objects, Vector2i(19, 3), TownTileset.PIECES, MACHINE, Vector2i(3, 3))
	_block(objects, Vector2i(23, 3), TownTileset.PIECES, MACHINE, Vector2i(3, 3))
	for x: int in [ENTRY.x, ENTRY.x + 1]:
		_put(ground, Vector2i(x, H - 1), TownTileset.FLOORS, Vector2i(8, 15))
		_exits[Vector2i(x, H - 1)] = ["ciudad_estrella", CiudadEstrella.gym_door_front()]
	var tech: Npc = _add_npc(Vector2i(8, 9), "", "Técnico", "res://assets/art/characters/technician.png", "gym_technician")
	tech.face_towards(Vector2i.DOWN)
	var vera: Npc = _add_npc(Vector2i(22, 9), "", "Vera", "res://assets/art/characters/leader_vera.png", "gym_leader")
	vera.face_towards(Vector2i.LEFT)
	refresh_door()


## The machine room door follows the state of the network.
func refresh_door() -> void:
	if GameState.gym_network_fixed("gym1"):
		objects.erase_cell(MACHINE_DOOR)
		_props.erase(MACHINE_DOOR)
	elif not _props.has(MACHINE_DOOR):
		_put(objects, MACHINE_DOOR, TownTileset.WALLS, WALL_TOP)
		_add_prop(MACHINE_DOOR, "gym_locked")
