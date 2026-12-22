class_name CharacterFrames
extends RefCounted
## Builds SpriteFrames from a placeholder character sheet:
## 3 columns (walk frames) x 4 rows (down, left, right, up); frame size = sheet size / (3, 4).

const DIRS: Array[String] = ["down", "left", "right", "up"]
const WALK_ORDER: Array[int] = [0, 1, 2, 1]


static func build(sheet: Texture2D) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for row: int in range(DIRS.size()):
		var walk: String = "walk_" + DIRS[row]
		sf.add_animation(walk)
		sf.set_animation_speed(walk, 8.0)
		for col: int in WALK_ORDER:
			sf.add_frame(walk, _frame(sheet, col, row))
		var idle: String = "idle_" + DIRS[row]
		sf.add_animation(idle)
		sf.set_animation_loop(idle, false)
		sf.add_frame(idle, _frame(sheet, 1, row))
	return sf


static func _frame(sheet: Texture2D, col: int, row: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = sheet
	var w: float = sheet.get_width() / 3.0
	var h: float = sheet.get_height() / 4.0
	at.region = Rect2(col * w, row * h, w, h)
	return at


static func dir_name(d: Vector2i) -> String:
	if d == Vector2i.LEFT:
		return "left"
	if d == Vector2i.RIGHT:
		return "right"
	if d == Vector2i.UP:
		return "up"
	return "down"
