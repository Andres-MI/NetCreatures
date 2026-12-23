class_name StatsScreen
extends CanvasLayer
## Per-topic successes/errors of the student (read from GameState.stats).

signal closed

var _rows: VBoxContainer


func _ready() -> void:
	layer = 25
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = UiUtil.make_panel()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -400
	panel.offset_right = 400
	panel.offset_top = -280
	panel.offset_bottom = 280
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UiUtil.make_label("Estadísticas", 26, Color(1.0, 0.85, 0.4)))
	_rows = VBoxContainer.new()
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var close: Button = UiUtil.make_button("Cerrar", 18)
	close.pressed.connect(func() -> void:
		visible = false
		closed.emit())
	v.add_child(close)
	visible = false
	GameState.stats_changed.connect(func(_t: Variant) -> void:
		if visible:
			_refresh())


func open() -> void:
	_refresh()
	visible = true


func _row(a: String, b: String, c: String, d: String, header: bool = false) -> void:
	var h := HBoxContainer.new()
	var col: Color = Color(0.7, 0.8, 1.0) if header else Color.WHITE
	var l: Label = UiUtil.make_label(a, 18, col)
	l.custom_minimum_size = Vector2(380, 0)
	h.add_child(l)
	for t: String in [b, c, d]:
		var x: Label = UiUtil.make_label(t, 18, col)
		x.custom_minimum_size = Vector2(110, 0)
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(x)
	_rows.add_child(h)


func _refresh() -> void:
	for c: Node in _rows.get_children():
		c.queue_free()
	_row("Tema", "Intentos", "Aciertos", "Errores", true)
	var stats: Dictionary = GameState.stats
	var ids: Array = DataLoader.topics.keys()
	for k: Variant in stats.keys():  # unknown topics are kept and shown
		if not ids.has(k):
			ids.append(k)
	var any: bool = false
	for id: Variant in ids:
		var s: Dictionary = stats.get(id, {})
		if s.is_empty():
			continue
		any = true
		var tname: String = str(DataLoader.topics.get(id, {}).get("name_es", id))
		_row(tname, str(int(s.get("attempts", 0))), str(int(s.get("correct", 0))), str(int(s.get("errors", 0))))
	if not any:
		_rows.add_child(UiUtil.make_label("Todavía no hay intentos registrados.", 16, Color(0.7, 0.75, 0.85)))
