class_name Player
extends CharacterBody2D
## Grid-based player (16 px cells (world node is scaled x3)). Moves cell by cell with a Tween.
## Knows nothing about rules: asks `blocked_check`/`interact_lookup` (set by the world).

signal step_finished(cell: Vector2i)
signal interacted(target: Node)

const CELL: int = 16
const SHEET: String = "res://assets/art/placeholder/characters/player.png"

@export var step_time: float = 0.16

var cell: Vector2i = Vector2i.ZERO
var facing: Vector2i = Vector2i.DOWN
var frozen: bool = false
var blocked_check: Callable = Callable()      # (Vector2i) -> bool
var interact_lookup: Callable = Callable()    # (Vector2i) -> Node or null

var _moving: bool = false
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_sprite.sprite_frames = CharacterFrames.build(load(SHEET) as Texture2D)
	_sprite.offset = Vector2(0, -12)
	_sprite.play("idle_down")


func place_at(c: Vector2i) -> void:
	cell = c
	position = Vector2(c.x * CELL + CELL / 2.0, (c.y + 1) * CELL)


func face(d: Vector2i) -> void:
	facing = d
	_sprite.play("idle_" + CharacterFrames.dir_name(d))


func _physics_process(_delta: float) -> void:
	if frozen or _moving:
		return
	var d: Vector2i = _read_direction()
	if d == Vector2i.ZERO:
		return
	if d != facing:
		face(d)
	var target: Vector2i = cell + d
	if blocked_check.is_valid() and bool(blocked_check.call(target)):
		return
	_step_to(target)


func _read_direction() -> Vector2i:
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		return Vector2i.LEFT
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		return Vector2i.RIGHT
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		return Vector2i.UP
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		return Vector2i.DOWN
	return Vector2i.ZERO


func _step_to(target: Vector2i) -> void:
	_moving = true
	cell = target
	_sprite.play("walk_" + CharacterFrames.dir_name(facing))
	var dest := Vector2(target.x * CELL + CELL / 2.0, (target.y + 1) * CELL)
	var tw: Tween = create_tween()
	tw.tween_property(self, "position", dest, step_time)
	await tw.finished
	_moving = false
	_sprite.play("idle_" + CharacterFrames.dir_name(facing))
	step_finished.emit(cell)


func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	var pressed: bool = false
	if event is InputEventKey:
		var k: InputEventKey = event
		pressed = k.pressed and not k.echo and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_E)
	elif event is InputEventMouseButton:
		var m: InputEventMouseButton = event
		pressed = m.pressed and m.button_index == MOUSE_BUTTON_LEFT
	if pressed and not _moving and interact_lookup.is_valid():
		var target: Node = interact_lookup.call(cell + facing) as Node
		if target != null:
			interacted.emit(target)
