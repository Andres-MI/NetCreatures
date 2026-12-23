class_name PracticeMenu
extends CanvasLayer
## Practice battles on localhost: pick your creature and a rival from your own devices.
## Nothing that happens in the battle is saved.

signal battle_requested(player_uid: String, foe_uid: String)

var _lists: Array[VBoxContainer] = []
var _picked: Array[String] = ["", ""]
var _start: Button
var _hint: Label


func _ready() -> void:
	layer = 22
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = UiUtil.make_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -420
	panel.offset_right = 420
	panel.offset_top = -290
	panel.offset_bottom = 290
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UiUtil.make_label("Entrenar en localhost", 26, Color(1.0, 0.85, 0.4)))
	var info: Label = UiUtil.make_label("127.0.0.1 (localhost) es tu propio equipo: sirve para probar cosas sin salir a la red. Aquí combates contra tus propias criaturas y no se guarda nada.", 16)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 20)
	v.add_child(cols)
	for title: String in ["Tu criatura", "Rival"]:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(c)
		c.add_child(UiUtil.make_label(title, 20, Color(0.7, 0.8, 1.0)))
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		c.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		_lists.append(list)
	_hint = UiUtil.make_label("", 16, Color(0.95, 0.9, 0.7))
	v.add_child(_hint)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	v.add_child(bar)
	_start = UiUtil.make_button("Combatir", 18)
	_start.pressed.connect(func() -> void:
		visible = false
		battle_requested.emit(_picked[0], _picked[1]))
	bar.add_child(_start)
	var close: Button = UiUtil.make_button("Cerrar", 18)
	close.pressed.connect(func() -> void: visible = false)
	bar.add_child(close)
	visible = false


func open() -> void:
	var ready_uids: Array[String] = []
	for uid: String in GameState.team + GameState.storage:
		if str(GameState.get_creature(uid).get("status", "")) == "ready":
			ready_uids.append(uid)
	for side: int in 2:
		for c: Node in _lists[side].get_children():
			c.queue_free()
		var group := ButtonGroup.new()
		_picked[side] = "" if ready_uids.is_empty() else ready_uids[mini(side, ready_uids.size() - 1)]
		for uid: String in ready_uids:
			var cd: Dictionary = GameState.get_creature(uid)
			var b: Button = UiUtil.make_button("%s nv.%d (%s)" % [UiUtil.species_name(cd["species"]), int(cd["level"]), UiUtil.type_names(cd["species"])], 17)
			b.icon = UiUtil.species_texture(cd["species"], "icon")
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.toggle_mode = true
			b.button_group = group
			b.button_pressed = uid == _picked[side]
			b.pressed.connect(func() -> void: _picked[side] = uid)
			_lists[side].add_child(b)
	_start.disabled = ready_uids.is_empty()
	_hint.text = "Necesitas al menos una criatura conectada y sin bloquear." if ready_uids.is_empty() else ""
	visible = true
