class_name Door
extends Area2D
## Door on a house wall. `opens_to` = "base" for the player's house; others are closed.

@export var door_id: String = ""
@export var opens_to: String = ""
@export var closed_message: String = "Está cerrada."

var cell: Vector2i = Vector2i.ZERO


func place_at(c: Vector2i) -> void:
	cell = c
	position = Vector2(c.x * 48, c.y * 48)


func is_enterable() -> bool:
	return not opens_to.is_empty()
