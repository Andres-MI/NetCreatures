class_name DialogueBox
extends CanvasLayer
## Text box with line-by-line advance (Space / Enter / click). Emits `finished` after the last line.

signal finished

var _lines: Array = []
var _index: int = 0
var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _hint: Label


func _ready() -> void:
	layer = 20
	_panel = UiUtil.make_panel(Color(0.06, 0.08, 0.14, 0.95))
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 40
	_panel.offset_right = -40
	_panel.offset_top = -190
	_panel.offset_bottom = -24
	add_child(_panel)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	_speaker = UiUtil.make_label("", 20, Color(1.0, 0.85, 0.4))
	v.add_child(_speaker)
	_text = UiUtil.make_label("", 20)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_hint = UiUtil.make_label("Espacio / clic para continuar", 14, Color(0.7, 0.75, 0.85))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)
	visible = false


func is_open() -> bool:
	return visible


func show_lines(speaker: String, lines: Array) -> void:
	if lines.is_empty():
		finished.emit()
		return
	_lines = lines
	_index = 0
	_speaker.text = speaker
	_show_current()
	visible = true


func _show_current() -> void:
	_text.text = str(_lines[_index])
	_hint.text = "Espacio / clic para continuar (%d/%d)" % [_index + 1, _lines.size()]


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var advance: bool = false
	if event is InputEventKey:
		var k: InputEventKey = event
		advance = k.pressed and not k.echo and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_E)
	elif event is InputEventMouseButton:
		var m: InputEventMouseButton = event
		advance = m.pressed and m.button_index == MOUSE_BUTTON_LEFT
	if not advance:
		return
	get_viewport().set_input_as_handled()
	_index += 1
	if _index >= _lines.size():
		visible = false
		finished.emit()
	else:
		_show_current()
