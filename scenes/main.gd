extends Control
## Placeholder entry scene for Phase 0.

func _ready() -> void:
	$Label.text = "NetCreatures — Fase 0 (%d errores de datos)" % DataLoader.errors.size()
