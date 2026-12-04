class_name EncounterZone
extends Area2D
## Rectangular grass zone. Only reports "a step was taken inside"; the roll is done elsewhere.

signal step_in_zone(zone_id: String)

@export var zone_id: String = ""
@export var cells: Rect2i = Rect2i()  # in tile cells; also sets the collision shape


func _ready() -> void:
	position = Vector2(cells.position * 48)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(cells.size * 48)
	var cs: CollisionShape2D = $CollisionShape2D
	cs.shape = shape
	cs.position = shape.size / 2.0


func contains_cell(c: Vector2i) -> bool:
	return cells.has_point(c)


func notify_step(c: Vector2i) -> void:
	if contains_cell(c):
		step_in_zone.emit(zone_id)
