class_name EncounterMenu
extends CanvasLayer
## A wild creature appears: fight it with one of your team, connect it to your network, or leave.

signal fight_requested(player_uid: String)
signal capture_requested
signal left

var _sprite: TextureRect
var _title: Label
var _fighters: VBoxContainer
var _capture: Button


func _ready() -> void:
	layer = 15
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = UiUtil.make_panel()
	panel.position = Vector2(230, 130)
	panel.size = Vector2(820, 460)
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	panel.add_child(h)
	_sprite = TextureRect.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.custom_minimum_size = Vector2(256, 256)  # 64 px sprite x4
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_sprite)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	h.add_child(v)
	_title = UiUtil.make_label("", 22, Color(1.0, 0.85, 0.4))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_capture = UiUtil.make_button("Capturar: darle una IP", 18)
	_capture.pressed.connect(func() -> void:
		visible = false
		capture_requested.emit())
	v.add_child(_capture)
	v.add_child(UiUtil.make_label("Combatir con:", 18, Color(0.7, 0.8, 1.0)))
	_fighters = VBoxContainer.new()
	_fighters.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_fighters)
	var leave: Button = UiUtil.make_button("Marcharse", 18)
	leave.pressed.connect(func() -> void:
		visible = false
		left.emit())
	v.add_child(leave)
	visible = false


func open(species_id: String, level: int) -> void:
	_sprite.texture = UiUtil.species_texture(species_id, "front")
	_title.text = "¡%s salvaje de nivel %d!" % [UiUtil.species_name(species_id), level]
	for c: Node in _fighters.get_children():
		_fighters.remove_child(c)
		c.queue_free()
	var fighters: Array[String] = GameState.available_fighters()
	for uid: String in fighters:
		var c: Dictionary = GameState.creatures[uid]
		var b: Button = UiUtil.make_button("%s nv.%d   Vida %d/%d" % [UiUtil.species_name(c["species"]), int(c["level"]), int(c["hp"]), GameState.max_hp(uid)], 17)
		b.icon = UiUtil.species_texture(c["species"], "icon")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			visible = false
			fight_requested.emit(uid))
		_fighters.add_child(b)
	if fighters.is_empty():
		var none: Label = UiUtil.make_label("Ninguna criatura de tu equipo puede combatir. Entra en casa para curarlas o revisa si están bloqueadas." if not GameState.team.is_empty() else "Todavía no tienes ninguna criatura.", 16)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_fighters.add_child(none)
	visible = true
	_capture.grab_focus()
