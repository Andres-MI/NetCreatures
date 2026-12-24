class_name TitleScreen
extends Control
## Title: Nueva partida / Continuar / Importar.

signal new_game_requested(player_name: String)
signal continue_requested
signal import_requested

var _name_edit: LineEdit
var _continue: Button
var _confirm: ConfirmationDialog


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.1, 0.2)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.offset_left = -200
	v.offset_right = 200
	v.offset_top = -220
	v.offset_bottom = 220
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var title: Label = UiUtil.make_label("NetCreatures", 64, Color(1.0, 0.85, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub: Label = UiUtil.make_label("Captura criaturas y aprende redes", 20, Color(0.7, 0.8, 1.0))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Tu nombre"
	_name_edit.text = "Alumno"
	_name_edit.max_length = 16
	_name_edit.add_theme_font_size_override("font_size", 20)
	v.add_child(_name_edit)
	var new_btn: Button = UiUtil.make_button("Nueva partida", 22)
	new_btn.pressed.connect(_on_new)
	v.add_child(new_btn)
	_continue = UiUtil.make_button("Continuar", 22)
	_continue.disabled = not SaveManager.has_save()
	_continue.pressed.connect(func() -> void: continue_requested.emit())
	v.add_child(_continue)
	var imp: Button = UiUtil.make_button("Importar partida", 22)
	imp.pressed.connect(func() -> void: import_requested.emit())
	v.add_child(imp)
	var cred: Button = UiUtil.make_button("Créditos", 18)
	cred.pressed.connect(func() -> void: add_child(CreditsScreen.new()))
	v.add_child(cred)
	var footer: Label = UiUtil.make_label("Gráficos del proyecto Tuxemon (CC BY-SA 4.0). Autores en Créditos.", 14, Color(0.6, 0.65, 0.75))
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.offset_top = -30
	footer.offset_bottom = -6
	add_child(footer)
	_confirm = ConfirmationDialog.new()
	_confirm.dialog_text = "Ya hay una partida guardada. Si empiezas una nueva se reemplazará. ¿Continuar?"
	_confirm.ok_button_text = "Reemplazar"
	_confirm.cancel_button_text = "Cancelar"
	_confirm.confirmed.connect(_start_new)
	add_child(_confirm)
	if not DataLoader.errors.is_empty():
		_show_data_errors()


func _on_new() -> void:
	if SaveManager.has_save():
		_confirm.popup_centered()
	else:
		_start_new()


func _start_new() -> void:
	var n: String = _name_edit.text.strip_edges()
	new_game_requested.emit(n if not n.is_empty() else "Alumno")


func refresh_continue() -> void:
	_continue.disabled = not SaveManager.has_save()


func _show_data_errors() -> void:
	var l: Label = UiUtil.make_label("Errores en data/ (%d):\n%s" % [DataLoader.errors.size(), "\n".join(DataLoader.errors.slice(0, 6))], 14, Color(1.0, 0.5, 0.5))
	l.position = Vector2(20, 20)
	add_child(l)
