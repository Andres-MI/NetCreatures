class_name IpInput
extends HBoxContainer
## Reusable IP text field + submit button. Emits `submitted(ip_text)`; knows nothing about rules.

signal submitted(ip_text: String)

var _edit: LineEdit
var _button: Button


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_edit = LineEdit.new()
	_edit.placeholder_text = "Ej.: a.b.c.d"
	_edit.custom_minimum_size = Vector2(240, 36)
	_edit.add_theme_font_size_override("font_size", 20)
	_edit.max_length = 40
	_edit.text_submitted.connect(func(t: String) -> void: submitted.emit(t))
	add_child(_edit)
	_button = UiUtil.make_button("Conectar", 18)
	_button.pressed.connect(func() -> void: submitted.emit(_edit.text))
	add_child(_button)


func set_button_text(text: String) -> void:
	_button.text = text


func set_enabled(enabled: bool) -> void:
	_edit.editable = enabled
	_button.disabled = not enabled


func clear() -> void:
	_edit.text = ""


func focus_field() -> void:
	_edit.grab_focus()
