class_name Npc
extends Node2D
## Static NPC. `dialogue_id` is looked up in DataLoader by whoever handles `interacted`.

@export var dialogue_id: String = ""
@export var npc_name: String = ""
## Handled by Main ("gym_leader", ...). Empty = just talk.
@export var action: String = ""
@export var sheet: String = "res://assets/art/characters/professor.png"

var cell: Vector2i = Vector2i.ZERO
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_sprite.sprite_frames = CharacterFrames.build(load(sheet) as Texture2D)
	_sprite.offset = Vector2(0, -16)
	_sprite.play("idle_down")


func place_at(c: Vector2i) -> void:
	cell = c
	position = Vector2(c.x * 16 + 8.0, (c.y + 1) * 16)


func face_towards(d: Vector2i) -> void:
	_sprite.play("idle_" + CharacterFrames.dir_name(d))
